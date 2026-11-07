import 'package:flutter/material.dart';

/// The notice every emergency order must carry (contract update #9, D).
const String emergencyNoticeText =
    'OSBRONT is not an emergency service. In a medical emergency call 112.';

/// A small red "Emergency" pill for order cards and headers.
class EmergencyBadge extends StatelessWidget {
  const EmergencyBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'Emergency order',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt_rounded, size: 14, color: theme.colorScheme.onError),
            const SizedBox(width: 4),
            Text(
              'Emergency',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onError,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Not an emergency service, call 112", shown on every emergency order.
class EmergencyNotice extends StatelessWidget {
  const EmergencyNotice({this.onDark = false, super.key});

  /// True on the blue hero header, where the text must be light.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = onDark ? Colors.white : theme.colorScheme.error;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            emergencyNoticeText,
            style: theme.textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
