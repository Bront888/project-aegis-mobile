import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/courier_deliveries_repository_impl.dart';
import '../../domain/entities/courier_delivery.dart';
import '../../domain/repositories/courier_deliveries_repository.dart';
import 'courier_delivery_details_page.dart';

class CourierDeliveryHistoryPage extends StatefulWidget {
  const CourierDeliveryHistoryPage({this.repository, super.key});

  final CourierDeliveriesRepository? repository;

  @override
  State<CourierDeliveryHistoryPage> createState() =>
      _CourierDeliveryHistoryPageState();
}

class _CourierDeliveryHistoryPageState
    extends State<CourierDeliveryHistoryPage> {
  late final CourierDeliveriesRepository _repository =
      widget.repository ?? CourierDeliveriesRepositoryImpl(ApiClient());
  late Future<List<CourierDelivery>> _historyFuture =
      _repository.getDeliveryHistory();

  void _refresh() {
    setState(() => _historyFuture = _repository.getDeliveryHistory());
  }

  Future<void> _openDetails(CourierDelivery delivery) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CourierDeliveryDetailsPage(
          orderId: delivery.id,
          repository: _repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Delivery history'),
        actions: [
          IconButton(
            onPressed: _refresh,
            tooltip: 'Refresh history',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<CourierDelivery>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _HistoryMessage(
              title: 'We couldn’t load your history',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _refresh,
            );
          }

          final deliveries = snapshot.data ?? const <CourierDelivery>[];
          if (deliveries.isEmpty) {
            return const _HistoryMessage(
              title: 'No completed deliveries',
              message:
                  'Completed deliveries will appear here after you finish a delivery.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _refresh();
              await _historyFuture;
            },
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              itemCount: deliveries.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Text(
                    '${deliveries.length} completed ${deliveries.length == 1 ? 'delivery' : 'deliveries'}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  );
                }
                final delivery = deliveries[index - 1];
                return Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    onTap: () => _openDetails(delivery),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary.withValues(
                        alpha: 0.10,
                      ),
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      delivery.medicineName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Order #${delivery.id} • Qty ${delivery.quantity}',
                      ),
                    ),
                    trailing: Text(
                      'Delivered',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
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
            Icon(
              Icons.history_rounded,
              size: 52,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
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
