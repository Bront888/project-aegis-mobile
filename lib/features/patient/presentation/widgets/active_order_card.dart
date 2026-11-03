import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/order_timeline.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/presentation/widgets/status_chip.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/live/live_poller.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/repositories/patient_orders_repository.dart';

/// The patient's order that is still in progress, on the home screen, kept up
/// to date by itself. Tapping it opens the full tracking screen.
///
/// Nothing is shown when there is no order in progress, and nothing is shown
/// if the orders cannot be read: a failure is never presented as "no orders".
class ActiveOrderCard extends StatefulWidget {
  const ActiveOrderCard({
    required this.repository,
    required this.onOpen,
    this.interval = const Duration(seconds: 20),
    super.key,
  });

  final PatientOrdersRepository repository;
  final void Function(int orderId) onOpen;
  final Duration interval;

  /// The order worth showing: the newest one that has not finished. A failed
  /// delivery still needs the patient's attention, so it counts.
  static PatientOrder? pick(List<PatientOrder> orders) {
    PatientOrder? best;
    for (final order in orders) {
      if (order.status == 'delivered' || order.status == 'rejected') continue;
      if (best == null || order.id > best.id) best = order;
    }
    return best;
  }

  @override
  State<ActiveOrderCard> createState() => _ActiveOrderCardState();
}

class _ActiveOrderCardState extends State<ActiveOrderCard> {
  late final LivePoller<PatientOrder?> _poller = LivePoller<PatientOrder?>(
    fetch: () async => ActiveOrderCard.pick(await widget.repository.getMyOrders()),
    interval: widget.interval,
  );

  @override
  void initState() {
    super.initState();
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _poller,
      builder: (context, _) {
        if (_poller.isInitialLoading) {
          return const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.xl),
            child: SkeletonShimmer(child: SkeletonBox(height: 118)),
          );
        }

        final order = _poller.data;
        if (order == null) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          child: _Card(
            order: order,
            onTap: () {
              HapticFeedback.selectionClick();
              widget.onOpen(order.id);
            },
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.order, required this.onTap});

  final PatientOrder order;
  final VoidCallback onTap;

  static String _message(String status) => switch (status) {
        'pending' => 'The pharmacy is reviewing your order.',
        'processing' => 'The pharmacy is preparing your medicine.',
        'ready_for_delivery' => 'Ready, waiting for a courier.',
        'out_for_delivery' => 'Your order is on its way.',
        'delivery_failed' => 'We could not deliver this. Tap for details.',
        _ => 'Tap to see the latest.',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final failed = order.status == 'delivery_failed';
    final accent = failed ? AppTheme.error : colors.primary;
    final step = OrderTimeline.currentStep(order.status) ?? 0;
    final radius = BorderRadius.circular(AppRadius.lg);

    return Semantics(
      button: true,
      label: 'Order in progress: ${order.medicineName}. '
          '${OrderStatusChip.labelFor(order.status)}. Tap to track.',
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        elevation: 3,
        shadowColor: accent.withValues(alpha: 0.25),
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LiveDot(color: accent),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Order in progress',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    OrderStatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  order.medicineName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _message(order.status),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    for (var i = 0; i < OrderTimeline.steps.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: i <= step
                                ? accent
                                : colors.outlineVariant.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Text(
                      'Track order',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 18, color: accent),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
