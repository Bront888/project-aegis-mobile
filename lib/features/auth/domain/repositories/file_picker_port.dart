import 'dart:typed_data';

/// A file the person chose, held in memory only.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// Where the person chose to take a file from.
enum PickSource { camera, gallery, pdf }

/// Opens the system file or photo chooser. The platform adapter (built on
/// `image_picker` / `file_picker`) implements this; keeping it behind a port
/// means upload rules can be tested without a device.
abstract class FilePickerPort {
  /// [imagesOnly] limits the choice to photos (profile pictures).
  /// Returns null when the person cancels.
  Future<PickedFile?> pick({required bool imagesOnly});
}
