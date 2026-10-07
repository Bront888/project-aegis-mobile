import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/courier_deliveries_repository_impl.dart';
import '../../domain/entities/courier_delivery.dart';
import '../../domain/repositories/courier_deliveries_repository.dart';

class CourierDeliveryDetailsPage extends StatefulWidget {
  const CourierDeliveryDetailsPage({
    required this.orderId,
    this.repository,
    this.canAccept = false,
    this.canStart = false,
    this.canComplete = false,
    super.key,
  });

  final int orderId;
  final CourierDeliveriesRepository? repository;
  final bool canAccept;
  final bool canStart;
  final bool canComplete;

  @override
  State<CourierDeliveryDetailsPage> createState() =>
      _CourierDeliveryDetailsPageState();
}

class _CourierDeliveryDetailsPageState
    extends State<CourierDeliveryDetailsPage> {
  late final CourierDeliveriesRepository _repository;
  late final Future<CourierDelivery> _deliveryFuture;
  bool _accepting = false;
  bool _starting = false;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? CourierDeliveriesRepositoryImpl(ApiClient());
    _deliveryFuture = _repository.getDelivery(widget.orderId);
  }

  Future<void> _acceptDelivery() async {
    setState(() => _accepting = true);
    try {
      await _repository.acceptDelivery(widget.orderId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _accepting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('We couldn’t accept this delivery.')),
      );
    }
  }

  Future<void> _startDelivery() async {
    setState(() => _starting = true);
    try {
      await _repository.startDelivery(widget.orderId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _starting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('We couldn’t start this delivery.')),
      );
    }
  }

  Future<void> _completeDelivery() async {
    setState(() => _completing = true);
    try {
      await _repository.completeDelivery(widget.orderId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _completing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('We couldn’t complete this delivery.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CourierDelivery>(
      future: _deliveryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Scaffold(
            appBar: AppBar(title: const Text('Delivery details')),
            body: const Center(
              child: Text('We couldn’t load this delivery.'),
            ),
          );
        }

        final delivery = snapshot.data!;
        final theme = Theme.of(context);
        final colors = theme.colorScheme;
        final active = delivery.status == 'out_for_delivery';
        final assigned = delivery.assignedToCurrentCourier;
        final statusLabel = switch (delivery.status) {
          'ready_for_delivery' => 'Ready for pickup',
          'out_for_delivery' => 'Out for delivery',
          'delivered' => 'Delivered',
          _ => delivery.status.replaceAll('_', ' '),
        };

        return Scaffold(
          appBar: AppBar(title: const Text('Delivery details')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            colors.primary.withValues(alpha: 0.10),
                        child: Icon(
                          active
                              ? Icons.local_shipping_outlined
                              : Icons.inventory_2_outlined,
                          color: colors.primary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        delivery.medicineName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Order #${delivery.id}',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _DetailRow(label: 'Status', value: statusLabel),
              _DetailRow(
                label: 'Quantity',
                value: delivery.quantity.toString(),
              ),
              _DetailRow(
                label: 'Prescription',
                value: delivery.prescriptionRequired
                    ? 'Required'
                    : 'Not required',
              ),
              const SizedBox(height: 24),
              Text(
                'Delivery status',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                active
                    ? 'This delivery is currently assigned to you.'
                    : assigned && delivery.status == 'ready_for_delivery'
                        ? 'This delivery is assigned to you and ready to start.'
                        : delivery.status == 'ready_for_delivery'
                            ? 'This order is ready for courier pickup.'
                            : 'The current delivery status is $statusLabel.',
              ),
              if (widget.canAccept &&
                  !assigned &&
                  delivery.status == 'ready_for_delivery') ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _accepting ? null : _acceptDelivery,
                  icon: _accepting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _accepting ? 'Accepting delivery...' : 'Accept delivery',
                  ),
                ),
              ],
              if (widget.canStart &&
                  assigned &&
                  delivery.status == 'ready_for_delivery') ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _starting ? null : _startDelivery,
                  icon: _starting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.local_shipping_outlined),
                  label: Text(
                    _starting ? 'Starting delivery...' : 'Start delivery',
                  ),
                ),
              ],
              if (widget.canComplete &&
                  assigned &&
                  delivery.status == 'out_for_delivery') ...[
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _completing ? null : _completeDelivery,
                  icon: _completing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    _completing
                        ? 'Completing delivery...'
                        : 'Complete delivery',
                  ),
                ),
              ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
