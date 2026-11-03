import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Coloured pill for an order status such as `ready_for_delivery`.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({required this.status, super.key});

  final String status;

  static String labelFor(String status) => switch (status) {
        'pending' => 'Pending',
        'processing' => 'Processing',
        'ready_for_delivery' => 'Ready for delivery',
        'out_for_delivery' => 'Out for delivery',
        'delivered' => 'Delivered',
        'delivery_failed' => 'Delivery failed',
        'rejected' => 'Rejected',
        '' => 'Unknown',
        _ => _capitalise(status.replaceAll('_', ' ')),
      };

  static Color colorFor(String status) => switch (status) {
        'pending' => AppTheme.warning,
        'processing' => AppTheme.osbrontBlue,
        'ready_for_delivery' => const Color(0xFF0891B2),
        'out_for_delivery' => const Color(0xFF4F46E5),
        'delivered' => AppTheme.success,
        'delivery_failed' => const Color(0xFFB45309),
        'rejected' => AppTheme.error,
        _ => const Color(0xFF64748B),
      };

  static String _capitalise(String text) =>
      text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        labelFor(status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
