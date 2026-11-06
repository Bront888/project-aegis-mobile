import 'package:flutter/material.dart';

import '../../../core/config/app_flags.dart';
import '../../theme/app_theme.dart';

/// A small "Staging" label, shown only on staging builds so nobody mistakes
/// a test build for the real one.
class StagingBadge extends StatelessWidget {
  const StagingBadge({this.visible = AppFlags.staging, super.key});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return Semantics(
      label: 'Staging build',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.warning.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.warning),
        ),
        child: Text(
          'Staging',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: AppTheme.deepNavy,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
