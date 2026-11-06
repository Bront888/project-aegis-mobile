import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/device_file_picker.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/upload_problem.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/file_picker_port.dart';

/// A picked file whose reads and clean-up are counted.
class _File {
  _File(this.bytes, {int? reportedLength})
    : reportedLength = reportedLength ?? bytes.length;

  final Uint8List bytes;
  final int reportedLength;
  int reads = 0;
  int cleanUps = 0;

  PlatformPick get pick => PlatformPick(
    name: 'IMG_0001.jpg',
    length: () async => reportedLength,
    read: () async {
      reads++;
      return bytes;
    },
    cleanUp: () async => cleanUps++,
  );
}

class _FakePickers implements PlatformPickers {
  _FakePickers({this.file, this.error});

  final _File? file;
  final Object? error;
  final calls = <String>[];

  @override
  Future<PlatformPick?> photo({required bool camera}) async {
    calls.add(camera ? 'camera' : 'gallery');
    if (error != null) throw error!;
    return file?.pick;
  }

  @override
  Future<PlatformPick?> pdf() async {
    calls.add('pdf');
    if (error != null) throw error!;
    return file?.pick;
  }
}

DeviceFilePicker _picker(_FakePickers pickers, PickSource? source) =>
    DeviceFilePicker(
      chooseSource: ({required imagesOnly}) async => source,
      pickers: pickers,
    );

Uint8List _jpeg([int size = 64]) =>
    Uint8List(size)..setAll(0, [0xFF, 0xD8, 0xFF, 0xE0]);

Uint8List _pdf() => Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 1, 2, 3]);

Matcher _problem(UploadProblem problem) => throwsA(
  isA<UploadException>().having((e) => e.problem, 'problem', problem),
);

void main() {
  test(
    'dismissing the source sheet returns null and opens no picker',
    () async {
      final pickers = _FakePickers(file: _File(_jpeg()));

      expect(await _picker(pickers, null).pick(imagesOnly: false), isNull);
      expect(pickers.calls, isEmpty);
    },
  );

  test('cancelling the system picker returns null', () async {
    final pickers = _FakePickers();

    expect(
      await _picker(pickers, PickSource.gallery).pick(imagesOnly: false),
      isNull,
    );
    expect(pickers.calls, ['gallery']);
  });

  test('a photo is read into memory and its temp copy cleaned up', () async {
    final file = _File(_jpeg());
    final pickers = _FakePickers(file: file);

    final picked = await _picker(
      pickers,
      PickSource.camera,
    ).pick(imagesOnly: true);

    expect(picked!.bytes, file.bytes);
    expect(pickers.calls, ['camera']);
    expect(file.cleanUps, 1);
  });

  test('a PDF goes through the document picker', () async {
    final file = _File(_pdf());
    final pickers = _FakePickers(file: file);

    final picked = await _picker(
      pickers,
      PickSource.pdf,
    ).pick(imagesOnly: false);

    expect(picked!.bytes, file.bytes);
    expect(pickers.calls, ['pdf']);
  });

  test('an oversized file is refused before it is read', () async {
    final file = _File(_jpeg(), reportedLength: DeviceFilePicker.maxBytes + 1);
    final pickers = _FakePickers(file: file);

    await expectLater(
      _picker(pickers, PickSource.gallery).pick(imagesOnly: false),
      _problem(UploadProblem.tooLarge),
    );
    expect(file.reads, 0, reason: 'bytes must not be loaded into memory');
    expect(file.cleanUps, 1);
  });

  test('a file larger than it claimed is still refused', () async {
    final file = _File(
      _jpeg(DeviceFilePicker.maxBytes + 1),
      reportedLength: 10,
    );

    await expectLater(
      _picker(
        _FakePickers(file: file),
        PickSource.gallery,
      ).pick(imagesOnly: false),
      _problem(UploadProblem.tooLarge),
    );
  });

  test('an empty file is refused', () async {
    final file = _File(Uint8List(0));

    await expectLater(
      _picker(_FakePickers(file: file), PickSource.pdf).pick(imagesOnly: false),
      _problem(UploadProblem.empty),
    );
    expect(file.reads, 0);
  });

  test('a file that is not a PDF, JPEG or PNG is refused', () async {
    final file = _File(Uint8List.fromList([1, 2, 3, 4, 5]));

    await expectLater(
      _picker(_FakePickers(file: file), PickSource.pdf).pick(imagesOnly: false),
      _problem(UploadProblem.wrongType),
    );
    expect(file.cleanUps, 1);
  });

  test('a PDF is refused where only a photo is allowed', () async {
    final pickers = _FakePickers(file: _File(_pdf()));

    await expectLater(
      _picker(pickers, PickSource.pdf).pick(imagesOnly: true),
      _problem(UploadProblem.wrongType),
    );
    expect(pickers.calls, isEmpty);

    await expectLater(
      _picker(pickers, PickSource.gallery).pick(imagesOnly: true),
      _problem(UploadProblem.wrongType),
    );
  });

  test(
    'a refused camera permission becomes a plain message, not a crash',
    () async {
      final pickers = _FakePickers(
        error: PlatformException(code: 'camera_access_denied'),
      );

      await expectLater(
        _picker(pickers, PickSource.camera).pick(imagesOnly: false),
        _problem(UploadProblem.permissionDenied),
      );
      expect(
        const UploadException(UploadProblem.permissionDenied).message,
        contains('settings'),
      );
    },
  );

  test('any other picker failure is a plain failure', () async {
    final pickers = _FakePickers(
      error: PlatformException(code: 'no_available_camera'),
    );

    await expectLater(
      _picker(pickers, PickSource.camera).pick(imagesOnly: false),
      _problem(UploadProblem.other),
    );
  });

  test('a failing clean-up never fails the pick', () async {
    final failing = DeviceFilePicker(
      chooseSource: ({required imagesOnly}) async => PickSource.gallery,
      pickers: _OneFile(
        PlatformPick(
          name: 'x.jpg',
          length: () async => 64,
          read: () async => _jpeg(),
          cleanUp: () async => throw const FileSystemExceptionStub(),
        ),
      ),
    );

    expect(await failing.pick(imagesOnly: true), isNotNull);
  });
}

class _OneFile implements PlatformPickers {
  _OneFile(this.file);

  final PlatformPick file;

  @override
  Future<PlatformPick?> photo({required bool camera}) async => file;

  @override
  Future<PlatformPick?> pdf() async => file;
}

class FileSystemExceptionStub implements Exception {
  const FileSystemExceptionStub();
}
