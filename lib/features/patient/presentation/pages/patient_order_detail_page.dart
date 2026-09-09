import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_orders_repository_impl.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/repositories/patient_orders_repository.dart';

class PatientOrderDetailPage extends StatefulWidget {
  const PatientOrderDetailPage({
    super.key,
    required this.orderId,
    this.repository,
  });

  final int orderId;
  final PatientOrdersRepository? repository;

  @override
  State<PatientOrderDetailPage> createState() => _PatientOrderDetailPageState();
}

class _PatientOrderDetailPageState extends State<PatientOrderDetailPage> {
  late final PatientOrdersRepository _repository;
  late Future<PatientOrder> _orderFuture;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PatientOrdersRepositoryImpl(ApiClient());
    _orderFuture = _repository.getOrder(widget.orderId);
  }

  void _retry() {
    setState(() {
      _orderFuture = _repository.getOrder(widget.orderId);
    });
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Awaiting review';
      case 'processing':
        return 'Being prepared';
      case 'ready_for_delivery':
        return 'Ready for delivery';
      case 'out_for_delivery':
        return 'Out for delivery';
      case 'delivered':
        return 'Delivered';
      case 'rejected':
        return 'Order declined';
      default:
        return status
            .split('_')
            .map((word) => word.isEmpty
                ? word
                : '${word[0].toUpperCase()}${word.substring(1)}')
            .join(' ');
    }
  }

  String _statusMessage(String status) {
    switch (status) {
      case 'pending':
        return 'The pharmacy is reviewing your order.';
      case 'processing':
        return 'The pharmacy is preparing your medicine.';
      case 'ready_for_delivery':
        return 'Your medicine is ready for a courier.';
      case 'out_for_delivery':
        return 'Your order is on its way.';
      case 'delivered':
        return 'This order was delivered.';
      case 'rejected':
        return 'This order was declined. Please contact the pharmacy if you need help.';
      default:
        return 'We’ll show the next update here.';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order details'),
        actions: [
          IconButton(
            onPressed: _retry,
            tooltip: 'Refresh order',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<PatientOrder>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _OrderDetailMessage(
              title: 'We couldn’t load this order',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _retry,
            );
          }

          final order = snapshot.data;
          if (order == null) {
            return const _OrderDetailMessage(
              title: 'Order unavailable',
              message: 'This order could not be found.',
            );
          }

          final theme = Theme.of(context);
          final statusColor = _statusColor(context, order.status);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              Text(
                order.medicineName,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Order #${order.id}',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current status',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _statusLabel(order.status),
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _statusMessage(order.status),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.medication_outlined),
                      title: const Text('Medicine'),
                      subtitle: Text(order.medicineName),
                    ),
                    ListTile(
                      leading: const Icon(Icons.numbers_outlined),
                      title: const Text('Quantity'),
                      subtitle: Text('${order.quantity}'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: const Text('Order ID'),
                      subtitle: Text('${order.id}'),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OrderDetailMessage extends StatelessWidget {
  const _OrderDetailMessage({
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
