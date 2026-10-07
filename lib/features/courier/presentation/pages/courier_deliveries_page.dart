import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/courier_deliveries_repository_impl.dart';
import '../../domain/entities/courier_delivery.dart';
import '../../domain/repositories/courier_deliveries_repository.dart';
import 'courier_delivery_details_page.dart';
import 'courier_delivery_history_page.dart';

class CourierDeliveriesPage extends StatefulWidget {
  const CourierDeliveriesPage({this.repository, super.key});
  final CourierDeliveriesRepository? repository;

  @override
  State<CourierDeliveriesPage> createState() => _CourierDeliveriesPageState();
}

class _CourierDeliveriesPageState extends State<CourierDeliveriesPage> {
  late final CourierDeliveriesRepository _repository =
      widget.repository ?? CourierDeliveriesRepositoryImpl(ApiClient());
  late Future<List<CourierDelivery>> _deliveriesFuture =
      _repository.getDeliveries();

  void _refresh() => setState(() {
        _deliveriesFuture = _repository.getDeliveries();
      });

  Future<void> _openDetails(
    CourierDelivery delivery, {
    required bool canAccept,
    required bool canStart,
    required bool canComplete,
  }) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CourierDeliveryDetailsPage(
          orderId: delivery.id,
          repository: _repository,
          canAccept: canAccept,
          canStart: canStart,
          canComplete: canComplete,
        ),
      ),
    );
    if (updated == true && mounted) {
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery updated.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Deliveries'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => CourierDeliveryHistoryPage(
                  repository: _repository,
                ),
              ),
            ),
            tooltip: 'Delivery history',
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh deliveries',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<CourierDelivery>>(
        future: _deliveriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _QueueMessage(
              title: 'We couldn’t load deliveries',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _refresh,
            );
          }

          final deliveries = snapshot.data ?? const <CourierDelivery>[];
          final available = deliveries
              .where((d) => d.status == 'ready_for_delivery' && !d.assignedToCurrentCourier)
              .toList(growable: false);
          final active = deliveries
              .where((d) => d.assignedToCurrentCourier && (d.status == 'ready_for_delivery' || d.status == 'out_for_delivery'))
              .toList(growable: false);

          return RefreshIndicator(
            onRefresh: () async {
              _refresh();
              await _deliveriesFuture;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Text(
                  'Delivery queue',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Ready orders are available for pickup. Active deliveries stay assigned to you.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _QueueMetric(
                        label: 'Available',
                        value: available.length,
                        icon: Icons.inventory_2_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QueueMetric(
                        label: 'Active',
                        value: active.length,
                        icon: Icons.local_shipping_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                if (deliveries.isEmpty)
                  const _QueueMessage(
                    title: 'No deliveries available',
                    message:
                        'Ready-for-delivery orders will appear here when they are available.',
                  )
                else ...[
                  if (active.isNotEmpty) ...[
                    _QueueSectionTitle(
                      title: 'Your active delivery',
                      count: active.length,
                    ),
                    const SizedBox(height: 10),
                    ...active.map((d) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CourierDeliveryCard(
                            delivery: d,
                            onTap: () => _openDetails(
                              d,
                              canAccept: false,
                              canStart: true,
                              canComplete: true,
                            ),
                          ),
                        )),
                    const SizedBox(height: 14),
                  ],
                  if (available.isNotEmpty) ...[
                    _QueueSectionTitle(
                      title: 'Available for pickup',
                      count: available.length,
                    ),
                    const SizedBox(height: 10),
                    ...available.map((d) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CourierDeliveryCard(
                            delivery: d,
                            onTap: () => _openDetails(
                              d,
                              canAccept: true,
                              canStart: false,
                              canComplete: false,
                            ),
                          ),
                        )),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QueueMetric extends StatelessWidget {
  const _QueueMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              Text(label),
            ],
          ),
        ],
      ),
    );
  }
}

class _QueueSectionTitle extends StatelessWidget {
  const _QueueSectionTitle({required this.title, required this.count});
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        Text(
          '$count',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _CourierDeliveryCard extends StatelessWidget {
  const _CourierDeliveryCard({required this.delivery, required this.onTap});
  final CourierDelivery delivery;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = delivery.status == 'out_for_delivery';
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colors.primary.withValues(alpha: 0.10),
          child: Icon(
            active
                ? Icons.local_shipping_outlined
                : Icons.inventory_2_outlined,
            color: colors.primary,
          ),
        ),
        title: Text(
          delivery.medicineName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('Order #${delivery.id} • Qty ${delivery.quantity}'),
        ),
        trailing: Text(
          active ? 'Out for delivery' : 'Ready for pickup',
          textAlign: TextAlign.end,
          style: TextStyle(
            color: colors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _QueueMessage extends StatelessWidget {
  const _QueueMessage({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_shipping_outlined,
                size: 52, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
