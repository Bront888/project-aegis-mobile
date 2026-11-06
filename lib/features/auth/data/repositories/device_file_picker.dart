import 'dart:io' show File, Platform;
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart' show ImagePicker, ImageSource;

import '../../domain/entities/upload_problem.dart';
import '../../domain/repositories/file_picker_port.dart';
import 'api_document_upload_repository.dart';

/// Asks the person where to take the file from. Null means they cancelled.
typedef ChoosePickSource =
    Future<PickSource?> Function({required bool imagesOnly});

/// One file a system picker returned, not yet read.
class PlatformPick {
  const PlatformPick({
    required this.name,
    required this.length,
    required this.read,
    this.cleanUp,
  });

  final String name;

  /// The size in bytes without reading the file, or null if unknown.
  final Future<int?> Function() length;
  final Future<Uint8List> Function() read;

  /// Removes any temporary copy the picker made. Never the person's own file.
  final Future<void> Function()? cleanUp;
}

/// The raw platform calls, behind a seam so the rules can be tested without
/// a device.
abstract class PlatformPickers {
  Future<PlatformPick?> photo({required bool camera});
  Future<PlatformPick?> pdf();
}

/// [FilePickerPort] on the device: camera and photos through `image_picker`,
/// PDFs through `file_picker`.
///
/// The chosen file is held in memory only. Its size is checked before it is
/// read, the picker's temporary copy is deleted once read, and nothing about
/// the file (name, path, contents) is logged.
class DeviceFilePicker implements FilePickerPort {
  DeviceFilePicker({required this.chooseSource, PlatformPickers? pickers})
    : _pickers = pickers ?? const SystemPickers();

  final ChoosePickSource chooseSource;
  final PlatformPickers _pickers;

  static const maxBytes = ApiDocumentUploadRepository.maxBytes;

  @override
  Future<PickedFile?> pick({required bool imagesOnly}) async {
    final source = await chooseSource(imagesOnly: imagesOnly);
    if (source == null) return null;
    if (imagesOnly && source == PickSource.pdf) {
      throw const UploadException(UploadProblem.wrongType);
    }

    final PlatformPick? file;
    try {
      file = switch (source) {
        PickSource.camera => await _pickers.photo(camera: true),
        PickSource.gallery => await _pickers.photo(camera: false),
        PickSource.pdf => await _pickers.pdf(),
      };
    } on PlatformException catch (error) {
      throw UploadException(problemFor(error));
    }
    if (file == null) return null;

    try {
      final size = await file.length();
      if (size != null && size > maxBytes) {
        throw const UploadException(UploadProblem.tooLarge);
      }
      if (size == 0) throw const UploadException(UploadProblem.empty);

      final bytes = await file.read();
      if (bytes.isEmpty) throw const UploadException(UploadProblem.empty);
      if (bytes.length > maxBytes) {
        throw const UploadException(UploadProblem.tooLarge);
      }
      final type = ApiDocumentUploadRepository.detectType(bytes);
      if (type == null || (imagesOnly && type.mime == 'application/pdf')) {
        throw const UploadException(UploadProblem.wrongType);
      }
      return PickedFile(name: file.name, bytes: bytes);
    } on UploadException {
      rethrow;
    } catch (_) {
      throw const UploadException(UploadProblem.other);
    } finally {
      try {
        await file.cleanUp?.call();
      } catch (_) {
        // A leftover temp file is cleared by the OS; never fail the pick.
      }
    }
  }

  static UploadProblem problemFor(PlatformException error) {
    final code = error.code.toLowerCase();
    if (code.contains('denied') || code.contains('permission')) {
      return UploadProblem.permissionDenied;
    }
    return UploadProblem.other;
  }
}

/// The real pickers.
class SystemPickers implements PlatformPickers {
  const SystemPickers();

  /// Large enough to read a licence or ID; small enough not to load a
  /// 50-megapixel photo whole.
  static const maxDimension = 2000.0;
  static const photoQuality = 85;

  /// On Android and iOS both pickers hand back a copy in the app's temporary
  /// folder. On desktop the path is the person's own file: never delete it.
  static bool get _ownsCopies =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<PlatformPick?> photo({required bool camera}) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: maxDimension,
      maxHeight: maxDimension,
      imageQuality: photoQuality,
      // No full photo-library access and no location metadata needed.
      requestFullMetadata: false,
    );
    if (file == null) return null;
    final path = file.path;
    return PlatformPick(
      name: file.name,
      length: file.length,
      read: file.readAsBytes,
      cleanUp: () async {
        if (!_ownsCopies || path.isEmpty) return;
        final copy = File(path);
        if (await copy.exists()) await copy.delete();
      },
    );
  }

  @override
  Future<PlatformPick?> pdf() async {
    final file = await fp.FilePicker.pickFile(
      type: fp.FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    if (file == null) return null;
    return PlatformPick(
      name: file.name,
      length: () async => file.lengthSync() ?? await file.length(),
      read: file.readAsBytes,
      cleanUp: () async {
        if (_ownsCopies) await fp.FilePicker.clearTemporaryFiles();
      },
    );
  }
}
