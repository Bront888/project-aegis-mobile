import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';

/// "We are delivering in Otukpo" on the catalogue, cart and checkout. The
/// launch area is fixed text until the app reads the served towns from the
/// server; change it here when the first area changes.
class DeliveringInBanner extends StatelessWidget {
  const DeliveringInBanner({super.key});

  static const launchArea = 'Otukpo';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.local_shipping_outlined,
            size: 18,
            color: AppTheme.osbrontBlue,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'We are delivering in $launchArea',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.deepNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
