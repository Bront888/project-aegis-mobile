import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/pharmacist_orders_repository_impl.dart';
import '../../domain/entities/pharmacist_order.dart';
import '../../../prescription/domain/repositories/prescription_repository.dart';
import 'pharmacist_order_detail_page.dart';
import '../../domain/repositories/pharmacist_orders_repository.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

class PharmacistOrdersPage extends StatefulWidget {
  const PharmacistOrdersPage({
    this.repository,
    this.prescriptionRepository,
    super.key,
  });

  final PharmacistOrdersRepository? repository;
  final PrescriptionRepository? prescriptionRepository;

  @override
  State<PharmacistOrdersPage> createState() => _PharmacistOrdersPageState();
}

class _PharmacistOrdersPageState extends State<PharmacistOrdersPage> {
  late final PharmacistOrdersRepository _repository;
  late Future<List<PharmacistOrder>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? PharmacistOrdersRepositoryImpl(ApiClient());
    _ordersFuture = _repository.getOrders();
  }

  void _reload() {
    setState(() => _ordersFuture = _repository.getOrders());
  }

  String _statusLabel(String status) => switch (status) {
    'pending' => 'Pending',
    'processing' => 'Processing',
    'ready_for_delivery' => 'Ready',
    'out_for_delivery' => 'Out for delivery',
    'delivered' => 'Delivered',
    'rejected' => 'Rejected',
    _ => status.replaceAll('_', ' '),
  };

  Color _statusColor(BuildContext context, String status) {
    final colors = Theme.of(context).colorScheme;
    return switch (status) {
      'pending' => colors.primary,
      'processing' => colors.secondary,
      'ready_for_delivery' => colors.tertiary,
      'delivered' => colors.primary,
      'rejected' => colors.error,
      _ => colors.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Orders'),
        actions: [
          IconButton(
            onPressed: _reload,
            tooltip: 'Refresh orders',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<PharmacistOrder>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList();
          }

          if (snapshot.hasError) {
            return _OrdersMessage(
              title: 'We couldn’t load your orders',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _reload,
            );
          }

          final orders = snapshot.data ?? const <PharmacistOrder>[];
          if (orders.isEmpty) {
            return const _OrdersMessage(
              title: 'No orders yet',
              message: 'Orders from your pharmacy will appear here.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = orders[index];
                final statusColor = _statusColor(context, order.status);

                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PharmacistOrderDetailPage(
                              orderId: order.id,
                              repository: _repository,
                              prescriptionRepository:
                                  widget.prescriptionRepository,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.primaryContainer,
                            child: Icon(
                              Icons.medication_outlined,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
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
                                Row(
                                  children: [
                                    Text(
                                      _statusLabel(order.status),
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                            color: statusColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    if (order.prescriptionRequired) ...[
                                      const SizedBox(width: 12),
                                      Icon(
                                        Icons.description_outlined,
                                        size: 17,
                                        color: colors.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Prescription',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: colors.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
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

class _OrdersMessage extends StatelessWidget {
  const _OrdersMessage({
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
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
