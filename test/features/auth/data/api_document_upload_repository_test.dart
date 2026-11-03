import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/api_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/upload_problem.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/file_picker_port.dart';

class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, [this.body = '{"reference":"docs/abc.pdf"}']);

  final int status;
  final String body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Picker implements FilePickerPort {
  _Picker(this.file, {this.error});

  final PickedFile? file;
  final Object? error;
  bool? lastImagesOnly;

  @override
  Future<PickedFile?> pick({required bool imagesOnly}) async {
    lastImagesOnly = imagesOnly;
    if (error != null) throw error!;
    return file;
  }
}

Uint8List _pdf([int extra = 10]) =>
    Uint8List.fromList([0x25, 0x50, 0x44, 0x46, ...List.filled(extra, 1)]);

Uint8List _png() => Uint8List.fromList(
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 1, 2, 3],
    );

Uint8List _jpeg() => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2]);

ApiDocumentUploadRepository _repo(_Adapter adapter, _Picker picker) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter;
  return ApiDocumentUploadRepository(ApiClient(client: dio), picker);
}

Future<void> _expectProblem(Future<Object?> call, UploadProblem problem) async {
  await expectLater(
    call,
    throwsA(
      isA<UploadException>().having((e) => e.problem, 'problem', problem),
    ),
  );
}

void main() {
  group('type detection', () {
    test('is decided by the bytes, not the name', () {
      expect(ApiDocumentUploadRepository.detectType(_pdf())?.mime, 'application/pdf');
      expect(ApiDocumentUploadRepository.detectType(_png())?.mime, 'image/png');
      expect(ApiDocumentUploadRepository.detectType(_jpeg())?.mime, 'image/jpeg');
      expect(
        ApiDocumentUploadRepository.detectType(Uint8List.fromList([1, 2, 3, 4])),
        isNull,
      );
      expect(ApiDocumentUploadRepository.detectType(Uint8List(0)), isNull);
    });
  });

  group('validation', () {
    test('empty, too large and wrong type are refused', () {
      expect(
        () => ApiDocumentUploadRepository.validate(Uint8List(0), purpose: 'document'),
        throwsA(isA<UploadException>()),
      );
      final big = Uint8List(ApiDocumentUploadRepository.maxBytes + 1)
        ..setRange(0, 4, [0x25, 0x50, 0x44, 0x46]);
      expect(
        () => ApiDocumentUploadRepository.validate(big, purpose: 'document'),
        throwsA(
          isA<UploadException>()
              .having((e) => e.problem, 'problem', UploadProblem.tooLarge),
        ),
      );
      expect(
        () => ApiDocumentUploadRepository.validate(
          Uint8List.fromList([1, 2, 3]),
          purpose: 'document',
        ),
        throwsA(
          isA<UploadException>()
              .having((e) => e.problem, 'problem', UploadProblem.wrongType),
        ),
      );
    });

    test('exactly 5 MB is allowed', () {
      final exact = Uint8List(ApiDocumentUploadRepository.maxBytes)
        ..setRange(0, 4, [0x25, 0x50, 0x44, 0x46]);
      expect(
        ApiDocumentUploadRepository.validate(exact, purpose: 'document').extension,
        'pdf',
      );
    });

    test('a profile picture cannot be a PDF', () {
      expect(
        () => ApiDocumentUploadRepository.validate(_pdf(), purpose: 'profile_picture'),
        throwsA(
          isA<UploadException>()
              .having((e) => e.problem, 'problem', UploadProblem.wrongType),
        ),
      );
    });
  });

  group('purpose mapping', () {
    test('profile_photo becomes profile_picture, everything else document', () {
      expect(ApiDocumentUploadRepository.purposeFor('profile_photo'), 'profile_picture');
      expect(ApiDocumentUploadRepository.purposeFor('government_id'), 'document');
      expect(ApiDocumentUploadRepository.purposeFor('prescription'), 'document');
    });
  });

  group('upload', () {
    test('sends multipart with the purpose and returns the reference', () async {
      final adapter = _Adapter(201);
      final picker = _Picker(PickedFile(name: 'My ID card.exe', bytes: _pdf()));
      final result = await _repo(adapter, picker).pickAndUpload(kind: 'government_id');

      expect(result?.reference, 'docs/abc.pdf');
      // The device's file name is not passed on, and the extension is the
      // real one.
      expect(result?.fileName.endsWith('.pdf'), isTrue);
      expect(result?.fileName.contains('exe'), isFalse);

      final request = adapter.requests.single;
      expect(request.path, '/uploads');
      expect(request.method, 'POST');
      final form = request.data as FormData;
      expect(form.fields.single.key, 'purpose');
      expect(form.fields.single.value, 'document');
      expect(form.files.single.key, 'file');
      expect(picker.lastImagesOnly, isFalse);
    });

    test('a profile photo asks the picker for images only', () async {
      final picker = _Picker(PickedFile(name: 'me.jpg', bytes: _jpeg()));
      final adapter = _Adapter(201, '{"reference":"avatars/1.jpg"}');
      final result = await _repo(adapter, picker).pickAndUpload(kind: 'profile_photo');

      expect(result?.reference, 'avatars/1.jpg');
      expect(picker.lastImagesOnly, isTrue);
      final form = adapter.requests.single.data as FormData;
      expect(form.fields.single.key, 'purpose');
      expect(form.fields.single.value, 'profile_picture');
    });

    test('cancelling uploads nothing', () async {
      final adapter = _Adapter(201);
      final result = await _repo(adapter, _Picker(null)).pickAndUpload(kind: 'x');
      expect(result, isNull);
      expect(adapter.requests, isEmpty);
    });

    test('a refused file never reaches the network', () async {
      final adapter = _Adapter(201);
      final picker = _Picker(PickedFile(name: 'a.txt', bytes: Uint8List.fromList([1, 2])));
      await _expectProblem(
        _repo(adapter, picker).pickAndUpload(kind: 'x'),
        UploadProblem.wrongType,
      );
      expect(adapter.requests, isEmpty);
    });

    test('a broken picker is reported as unavailable', () async {
      await _expectProblem(
        _repo(_Adapter(201), _Picker(null, error: StateError('no plugin')))
            .pickAndUpload(kind: 'x'),
        UploadProblem.pickerUnavailable,
      );
    });

    test('server answers map to plain problems', () async {
      Future<void> check(int status, UploadProblem problem) => _expectProblem(
            _repo(_Adapter(status), _Picker(PickedFile(name: 'a', bytes: _pdf())))
                .pickAndUpload(kind: 'x'),
            problem,
          );
      await check(413, UploadProblem.tooLarge);
      await check(415, UploadProblem.wrongType);
      await check(422, UploadProblem.empty);
      await check(429, UploadProblem.rateLimited);
      await check(500, UploadProblem.other);
    });

    test('a success without a reference is an error, not a silent pass', () async {
      await _expectProblem(
        _repo(_Adapter(201, '{}'), _Picker(PickedFile(name: 'a', bytes: _pdf())))
            .pickAndUpload(kind: 'x'),
        UploadProblem.other,
      );
    });
  });
}
