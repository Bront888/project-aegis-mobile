import '../../../../app/presentation/widgets/emergency_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/presentation/widgets/status_chip.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_client.dart';
import '../../../prescription/domain/repositories/prescription_repository.dart';
import '../../data/repositories/pharmacist_orders_repository_impl.dart';
import '../../domain/entities/pharmacist_order.dart';
import '../../domain/repositories/pharmacist_orders_repository.dart';
import 'pharmacist_order_detail_page.dart';

/// Which part of the queue an order sits in.
enum QueueGroup {
  /// The pharmacy has to act: review it, or prepare it.
  needsYou,

  /// With a courier or on its way. Nothing to do but watch.
  onItsWay,

  /// Finished.
  done;

  static QueueGroup of(String status) => switch (status) {
        'pending' || 'processing' => QueueGroup.needsYou,
        'delivered' || 'rejected' => QueueGroup.done,
        // ready_for_delivery, out_for_delivery, delivery_failed and anything
        // new the server invents: keep it visible, in the middle.
        _ => QueueGroup.onItsWay,
      };

  String get title => switch (this) {
        QueueGroup.needsYou => 'Needs you',
        QueueGroup.onItsWay => 'With the courier',
        QueueGroup.done => 'Finished',
      };
}

/// The pharmacy's orders, grouped by what needs doing. It refreshes itself and
/// gives a tap of haptic feedback when a new order arrives.
class PharmacistOrdersPage extends StatefulWidget {
  const PharmacistOrdersPage({
    this.repository,
    this.prescriptionRepository,
    this.interval = const Duration(seconds: 10),
    super.key,
  });

  final PharmacistOrdersRepository? repository;
  final PrescriptionRepository? prescriptionRepository;
  final Duration interval;

  /// Splits [orders] into the queue groups. The waiting-longest order comes
  /// first in "Needs you" (oldest id first); the other groups show the newest
  /// first.
  static Map<QueueGroup, List<PharmacistOrder>> group(
    List<PharmacistOrder> orders,
  ) {
    final groups = {for (final g in QueueGroup.values) g: <PharmacistOrder>[]};
    for (final order in orders) {
      groups[QueueGroup.of(order.status)]!.add(order);
    }
    // Emergency orders first, then the longest-waiting.
    groups[QueueGroup.needsYou]!.sort((a, b) {
      if (a.isEmergency != b.isEmergency) return a.isEmergency ? -1 : 1;
      return a.id.compareTo(b.id);
    });
    groups[QueueGroup.onItsWay]!.sort((a, b) => b.id.compareTo(a.id));
    groups[QueueGroup.done]!.sort((a, b) => b.id.compareTo(a.id));
    return groups;
  }

  /// How many orders are waiting on the pharmacy (the "Needs you" group).
  static int needsYouCount(Iterable<PharmacistOrder> orders) => orders
      .where((o) => QueueGroup.of(o.status) == QueueGroup.needsYou)
      .length;

  /// Ids of pending orders in [now] that were not pending in [before].
  static Set<int> newPending(
    Iterable<PharmacistOrder> before,
    Iterable<PharmacistOrder> now,
  ) {
    final known = {for (final o in before) o.id};
    return {
      for (final o in now)
        if (o.status == 'pending' && !known.contains(o.id)) o.id,
    };
  }

  @override
  State<PharmacistOrdersPage> createState() => _PharmacistOrdersPageState();
}

class _PharmacistOrdersPageState extends State<PharmacistOrdersPage> {
  late final PharmacistOrdersRepository _repository;
  late final LivePoller<List<PharmacistOrder>> _poller;
  List<PharmacistOrder>? _seen;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PharmacistOrdersRepositoryImpl(ApiClient());
    _poller = LivePoller<List<PharmacistOrder>>(
      fetch: _repository.getOrders,
      interval: widget.interval,
    )..addListener(_onPolled);
    // Start only after the field is assigned: start() notifies synchronously
    // and _onPolled reads _poller.
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  void _onPolled() {
    final now = _poller.data;
    if (now == null) return;
    final before = _seen;
    _seen = now;
    // The first load is not "new".
    if (before != null && PharmacistOrdersPage.newPending(before, now).isNotEmpty) {
      HapticFeedback.mediumImpact();
    }
  }

  void _open(PharmacistOrder order) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PharmacistOrderDetailPage(
          orderId: order.id,
          repository: _repository,
          prescriptionRepository: widget.prescriptionRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          IconButton(
            onPressed: _poller.refresh,
            tooltip: 'Refresh orders',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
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

          final orders = _poller.data ?? const <PharmacistOrder>[];
          if (orders.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No orders yet',
              message: 'Orders from your pharmacy will appear here.',
            );
          }

          final groups = PharmacistOrdersPage.group(orders);
          var position = 0;

          return RefreshIndicator(
            onRefresh: _poller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                if (_poller.isStale) const StaleBanner(),
                for (final group in QueueGroup.values)
                  if (groups[group]!.isNotEmpty) ...[
                    _GroupHeader(
                      group: group,
                      count: groups[group]!.length,
                    ),
                    for (final order in groups[group]!) ...[
                      OsbrontEntrance(
                        delay: Duration(milliseconds: 40 * (position++).clamp(0, 8)),
                        child: _OrderCard(order: order, onTap: () => _open(order)),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group, required this.count});

  final QueueGroup group;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final urgent = group == QueueGroup.needsYou;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        children: [
          if (urgent) ...[
            const LiveDot(color: AppTheme.warning),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(
            group.title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '$count',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final PharmacistOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Semantics(
      button: true,
      label: '${order.medicineName}, order ${order.id}, '
          '${OrderStatusChip.labelFor(order.status)}'
          '${order.isEmergency ? ', emergency' : ''}'
          '${order.prescriptionRequired ? ', prescription required' : ''}',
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
                  backgroundColor: colors.primaryContainer,
                  child: Icon(Icons.medication_outlined, color: colors.primary),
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
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OrderStatusChip(status: order.status),
                          if (order.prescriptionRequired)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.description_outlined,
                                  size: 17,
                                  color: colors.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Prescription',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
