import 'package:flutter/material.dart';

import '../../../../app/app_navigator.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../domain/repositories/file_picker_port.dart';

/// Asks where to take a file from: camera, photos, or (for documents) a PDF.
/// Returns null when the sheet is dismissed.
Future<PickSource?> showPickSourceSheet(
  BuildContext context, {
  required bool imagesOnly,
}) {
  return showModalBottomSheet<PickSource>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      Widget option(PickSource source, IconData icon, String label) => ListTile(
        leading: Icon(icon),
        title: Text(label),
        onTap: () => Navigator.of(sheetContext).pop(source),
      );

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(
                PickSource.camera,
                Icons.photo_camera_outlined,
                'Take a photo',
              ),
              option(
                PickSource.gallery,
                Icons.photo_library_outlined,
                'Choose from photos',
              ),
              if (!imagesOnly)
                option(
                  PickSource.pdf,
                  Icons.picture_as_pdf_outlined,
                  'Choose a PDF',
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// [showPickSourceSheet] on the app's root navigator, for services built
/// without a [BuildContext].
Future<PickSource?> choosePickSourceFromApp({required bool imagesOnly}) {
  final context = appNavigatorKey.currentContext;
  if (context == null) {
    throw StateError('The app navigator is not ready.');
  }
  return showPickSourceSheet(context, imagesOnly: imagesOnly);
}
