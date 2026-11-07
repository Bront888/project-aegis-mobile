import '../../../../app/presentation/widgets/emergency_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/presentation/widgets/status_chip.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_orders_repository_impl.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/repositories/patient_orders_repository.dart';
import 'patient_order_detail_page.dart';

/// The patient's orders, newest first, split into what is still on its way and
/// what is finished. It refreshes itself, so a status change shows up without
/// the patient pulling to refresh.
class PatientOrdersPage extends StatefulWidget {
  const PatientOrdersPage({super.key, this.repository});

  final PatientOrdersRepository? repository;

  /// Delivered and declined orders are finished; everything else is still
  /// moving (including a failed delivery, which needs attention).
  static bool isFinished(PatientOrder order) =>
      order.status == 'delivered' || order.status == 'rejected';

  /// [orders] newest first.
  static List<PatientOrder> newestFirst(List<PatientOrder> orders) =>
      [...orders]..sort((a, b) => b.id.compareTo(a.id));

  @override
  State<PatientOrdersPage> createState() => _PatientOrdersPageState();
}

class _PatientOrdersPageState extends State<PatientOrdersPage> {
  late final PatientOrdersRepository _repository;
  late final LivePoller<List<PatientOrder>> _poller;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PatientOrdersRepositoryImpl(ApiClient());
    _poller = LivePoller<List<PatientOrder>>(
      fetch: _repository.getMyOrders,
      interval: const Duration(seconds: 20),
    )..start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  void _openOrder(PatientOrder order) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientOrderDetailPage(
          orderId: order.id,
          repository: _repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _poller,
          builder: (context, _) {
            if (_poller.isInitialLoading) {
              return const SkeletonWithWakeHint(child: SkeletonList());
            }

            if (_poller.hasBlockingError) {
              return ErrorState(
                title: 'We couldn’t load your orders',
                onRetry: _poller.retry,
              );
            }

            final orders =
                PatientOrdersPage.newestFirst(_poller.data ?? const []);
            if (orders.isEmpty) {
              return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message: 'Your medicine orders and their status will appear here.',
              );
            }

            final active = orders.where((o) => !PatientOrdersPage.isFinished(o));
            final past = orders.where(PatientOrdersPage.isFinished);

            var position = 0;
            Widget card(PatientOrder order) => OsbrontEntrance(
                  delay: Duration(milliseconds: 40 * (position++).clamp(0, 8)),
                  child: _OrderCard(order: order, onTap: () => _openOrder(order)),
                );

            return RefreshIndicator(
              onRefresh: _poller.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                children: [
                  if (_poller.isStale) const StaleBanner(),
                  if (active.isNotEmpty) ...[
                    const _SectionLabel('In progress', live: true),
                    for (final order in active) ...[
                      card(order),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                  if (past.isNotEmpty) ...[
                    if (active.isNotEmpty) const SizedBox(height: AppSpacing.md),
                    const _SectionLabel('Past orders'),
                    for (final order in past) ...[
                      card(order),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.live = false});

  final String text;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          if (live) ...[
            const LiveDot(),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(
            text,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final PatientOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: '${order.medicineName}, order ${order.id}, '
          '${OrderStatusChip.labelFor(order.status)}',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    Icons.medication_outlined,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (order.isEmergency) ...[
                        const EmergencyBadge(),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        order.medicineName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Quantity: ${order.quantity} • Order #${order.id}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OrderStatusChip(status: order.status),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
