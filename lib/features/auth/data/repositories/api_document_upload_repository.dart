import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/upload_problem.dart';
import '../../domain/entities/uploaded_document.dart';
import '../../domain/repositories/document_upload_repository.dart';
import '../../domain/repositories/file_picker_port.dart';

/// Real uploads through `POST /uploads` (live, contract update #1).
///
/// The rules the server enforces are checked here first so a person is told
/// at once, not after a slow upload: PDF, JPEG or PNG, judged from the file's
/// own bytes (never its name), at most 5 MB, not empty. The server checks
/// again; this is a courtesy, not the control.
///
/// Nothing about the file (name, path, contents) is logged.
class ApiDocumentUploadRepository implements DocumentUploadRepository {
  ApiDocumentUploadRepository(this._apiClient, this._picker);

  final ApiClient _apiClient;
  final FilePickerPort _picker;

  static const maxBytes = 5 * 1024 * 1024;

  /// `profile_photo` becomes `profile_picture`; everything else is `document`.
  static String purposeFor(String kind) =>
      kind == 'profile_photo' ? 'profile_picture' : 'document';

  /// The real type of [bytes] from their first bytes, or null.
  static ({String mime, String extension})? detectType(Uint8List bytes) {
    bool starts(List<int> magic) =>
        bytes.length >= magic.length &&
        [for (var i = 0; i < magic.length; i++) bytes[i] == magic[i]]
            .every((same) => same);

    if (starts([0x25, 0x50, 0x44, 0x46])) {
      return (mime: 'application/pdf', extension: 'pdf');
    }
    if (starts([0xFF, 0xD8, 0xFF])) {
      return (mime: 'image/jpeg', extension: 'jpg');
    }
    if (starts([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])) {
      return (mime: 'image/png', extension: 'png');
    }
    return null;
  }

  /// Throws [UploadException] if [bytes] may not be uploaded for [purpose].
  static ({String mime, String extension}) validate(
    Uint8List bytes, {
    required String purpose,
  }) {
    if (bytes.isEmpty) throw const UploadException(UploadProblem.empty);
    if (bytes.length > maxBytes) {
      throw const UploadException(UploadProblem.tooLarge);
    }
    final type = detectType(bytes);
    if (type == null) throw const UploadException(UploadProblem.wrongType);
    // A profile picture must be a picture.
    if (purpose == 'profile_picture' && type.mime == 'application/pdf') {
      throw const UploadException(UploadProblem.wrongType);
    }
    return type;
  }

  @override
  Future<UploadedDocument?> pickAndUpload({required String kind}) async {
    final purpose = purposeFor(kind);

    final PickedFile? picked;
    try {
      picked = await _picker.pick(imagesOnly: purpose == 'profile_picture');
    } on UploadException {
      rethrow;
    } catch (_) {
      throw const UploadException(UploadProblem.pickerUnavailable);
    }
    if (picked == null) return null;

    final type = validate(picked.bytes, purpose: purpose);

    // The server gets a neutral name with the real extension, not whatever the
    // device called the file.
    final uploadName =
        '$kind-${DateTime.now().millisecondsSinceEpoch}.${type.extension}';

    try {
      final response = await _apiClient.dio.post<Object?>(
        '/uploads',
        data: FormData.fromMap({
          'purpose': purpose,
          'file': MultipartFile.fromBytes(
            picked.bytes,
            filename: uploadName,
            contentType: DioMediaType.parse(type.mime),
          ),
        }),
        options: Options(contentType: 'multipart/form-data'),
      );

      final data = response.data;
      final reference = data is Map ? data['reference'] : null;
      if (reference is! String || reference.isEmpty) {
        throw const UploadException(UploadProblem.other);
      }
      return UploadedDocument(reference: reference, fileName: uploadName);
    } on UploadException {
      rethrow;
    } on DioException catch (error) {
      throw UploadException(problemFor(error));
    }
  }

  static UploadProblem problemFor(DioException error) {
    switch (error.response?.statusCode) {
      case 413:
        return UploadProblem.tooLarge;
      case 415:
        return UploadProblem.wrongType;
      case 422:
        return UploadProblem.empty;
      case 429:
        return UploadProblem.rateLimited;
    }
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return UploadProblem.offline;
      default:
        return UploadProblem.other;
    }
  }
}
