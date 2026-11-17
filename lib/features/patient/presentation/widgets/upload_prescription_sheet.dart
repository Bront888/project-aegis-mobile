import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';

/// Explains how a prescription reaches a pharmacist. There is no stand-alone
/// upload: a prescription belongs to an order, so the patient picks the
/// medicines first and attaches the photo at checkout, where a pharmacist
/// checks it before anything is charged.
Future<void> showUploadPrescriptionSheet(
  BuildContext context, {
  required VoidCallback onFindMedicine,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Upload your prescription',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Add the medicines on your prescription to your cart. At checkout you attach a clear photo or PDF, and a pharmacist checks it before you pay.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    onFindMedicine();
                  },
                  child: const Text('Find medicine'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
