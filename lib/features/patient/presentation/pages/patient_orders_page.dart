import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_orders_repository_impl.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/repositories/patient_orders_repository.dart';
import 'patient_order_detail_page.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

class PatientOrdersPage extends StatefulWidget {
  const PatientOrdersPage({super.key, this.repository});

  final PatientOrdersRepository? repository;

  @override
  State<PatientOrdersPage> createState() => _PatientOrdersPageState();
}

class _PatientOrdersPageState extends State<PatientOrdersPage> {
  late final PatientOrdersRepository _repository;
  late Future<List<PatientOrder>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PatientOrdersRepositoryImpl(ApiClient());
    _ordersFuture = _repository.getMyOrders();
  }

  void _reload() {
    setState(() {
      _ordersFuture = _repository.getMyOrders();
    });
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ready_for_delivery':
        return 'Ready for delivery';
      case 'out_for_delivery':
        return 'Out for delivery';
      default:
        return status
            .split('_')
            .map((word) => word.isEmpty
                ? word
                : '${word[0].toUpperCase()}${word.substring(1)}')
            .join(' ');
    }
  }

  Color _statusColor(BuildContext context, String status) {
    final colors = Theme.of(context).colorScheme;
    switch (status) {
      case 'delivered':
        return colors.primary;
      case 'rejected':
        return colors.error;
      case 'processing':
      case 'ready_for_delivery':
      case 'out_for_delivery':
        return colors.secondary;
      default:
        return colors.onSurfaceVariant;
    }
  }

  void _openOrder(PatientOrder order) {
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: SafeArea(
        child: FutureBuilder<List<PatientOrder>>(
          future: _ordersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList();
            }

            if (snapshot.hasError) {
              return _OrdersMessage(
                icon: Icons.cloud_off_outlined,
                title: 'We couldn’t load your orders',
                message: 'Check your connection and try again.',
                actionLabel: 'Try again',
                onAction: _reload,
              );
            }

            final orders = snapshot.data ?? const <PatientOrder>[];
            if (orders.isEmpty) {
              return _OrdersMessage(
                icon: Icons.receipt_long_outlined,
                title: 'No orders yet',
                message:
                    'Your medicine orders and their status will appear here.',
              );
            }

            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                itemCount: orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final order = orders[index];
                  final statusColor = _statusColor(context, order.status);

                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => _openOrder(order),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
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
                                  Text(
                                    _statusLabel(order.status),
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OrdersMessage extends StatelessWidget {
  const _OrdersMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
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
            Icon(icon, size: 56, color: theme.colorScheme.primary),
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
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
