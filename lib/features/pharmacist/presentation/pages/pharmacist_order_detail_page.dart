import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/pharmacist_orders_repository_impl.dart';
import '../../domain/entities/pharmacist_order.dart';
import '../../domain/repositories/pharmacist_orders_repository.dart';

class PharmacistOrderDetailPage extends StatefulWidget {
  const PharmacistOrderDetailPage({
    required this.orderId,
    this.repository,
    super.key,
  });

  final int orderId;
  final PharmacistOrdersRepository? repository;

  @override
  State<PharmacistOrderDetailPage> createState() =>
      _PharmacistOrderDetailPageState();
}

class _PharmacistOrderDetailPageState
    extends State<PharmacistOrderDetailPage> {
  late final PharmacistOrdersRepository _repository =
      widget.repository ?? PharmacistOrdersRepositoryImpl(ApiClient());

  late Future<PharmacistOrder> _orderFuture =
      _repository.getOrder(widget.orderId);

  bool _reviewing = false;

  void _reload() {
    setState(() {
      _orderFuture = _repository.getOrder(widget.orderId);
    });
  }

  Future<void> _reviewOrder(String status) async {
    setState(() => _reviewing = true);

    try {
      final updatedOrder = await _repository.reviewOrder(widget.orderId, status);
      if (!mounted) return;

      setState(() {
        _reviewing = false;
        _orderFuture = Future.value(updatedOrder);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'processing'
                ? 'Order moved to processing.'
                : 'Order rejected.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      setState(() => _reviewing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The order could not be updated. Please try again.'),
        ),
      );
    }
  }

  String _statusLabel(String status) => switch (status) {
        'pending' => 'Pending',
        'processing' => 'Processing',
        'ready_for_delivery' => 'Ready for delivery',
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
        title: const Text('Order details'),
        actions: [
          IconButton(
            onPressed: _reload,
            tooltip: 'Refresh order',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<PharmacistOrder>(
        future: _orderFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _DetailMessage(
              title: 'We couldn’t load this order',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _reload,
            );
          }

          final order = snapshot.data;
          if (order == null) {
            return const _DetailMessage(
              title: 'Order unavailable',
              message: 'This order could not be found.',
            );
          }

          final statusColor = _statusColor(context, order.status);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [colors.primary, colors.secondary],
                    ),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.medication_outlined,
                        color: colors.onPrimary,
                        size: 30,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        order.medicineName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Order #${order.id}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onPrimary.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Order information',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _DetailCard(
                  children: [
                    _DetailRow(label: 'Medicine', value: order.medicineName),
                    _DetailRow(
                      label: 'Quantity',
                      value: '${order.quantity}',
                    ),
                    _DetailRow(
                      label: 'Status',
                      value: _statusLabel(order.status),
                      valueColor: statusColor,
                    ),
                    _DetailRow(
                      label: 'Prescription',
                      value: order.prescriptionRequired
                          ? 'Required'
                          : 'Not required',
                    ),
                  ],
                ),
                if (order.prescriptionRequired) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.description_outlined,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'This order requires a prescription. Prescription review is handled separately.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (order.status == 'pending') ...[
                  const SizedBox(height: 24),
                  Text(
                    'Review order',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _reviewing
                              ? null
                              : () => _reviewOrder('rejected'),
                          child: _reviewing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: _reviewing || order.prescriptionRequired
                              ? null
                              : () => _reviewOrder('processing'),
                          child: const Text('Process order'),
                        ),
                      ),
                    ],
                  ),
                  if (order.prescriptionRequired) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Processing remains locked until an approved prescription is available.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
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

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Column(children: children),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ),
          const SizedBox(width: 20),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: valueColor,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailMessage extends StatelessWidget {
  const _DetailMessage({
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
