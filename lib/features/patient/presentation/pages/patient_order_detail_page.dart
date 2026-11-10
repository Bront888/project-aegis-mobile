import '../../../../app/presentation/widgets/emergency_badge.dart';
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_orders_repository_impl.dart';
import '../../data/repositories/patient_prescriptions_repository_impl.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/entities/patient_prescription.dart';
import '../../domain/repositories/patient_orders_repository.dart';
import '../../domain/repositories/patient_prescriptions_repository.dart';
import '../../../../app/presentation/widgets/order_timeline.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../core/config/app_flags.dart';
import '../../../../core/live/live_poller.dart';
import '../../../shop/presentation/widgets/shop_widgets.dart' show DeliveryCodeCard;
import '../../../tracking/data/tracking_repositories.dart';
import '../../../tracking/domain/tracking_ports.dart';
import '../../../tracking/presentation/widgets/rider_tracking_card.dart';

class PatientOrderDetailPage extends StatefulWidget {
  const PatientOrderDetailPage({
    super.key,
    required this.orderId,
    this.repository,
    this.prescriptionRepository,
    this.trackingRepository,
    this.showTracking = AppFlags.liveTracking,
  });

  final int orderId;
  final PatientOrdersRepository? repository;
  final PatientPrescriptionsRepository? prescriptionRepository;

  /// Live rider tracking (contract update #9, B). Off until the backend has it.
  final TrackingRepository? trackingRepository;
  final bool showTracking;

  @override
  State<PatientOrderDetailPage> createState() => _PatientOrderDetailPageState();
}

class _PatientOrderDetailPageState extends State<PatientOrderDetailPage> {
  late final PatientOrdersRepository _repository;
  late final PatientPrescriptionsRepository _prescriptionRepository;
  late final LivePoller<PatientOrder> _poller;
  late final TrackingRepository _tracking;

  @override
  void initState() {
    super.initState();
    final apiClient = ApiClient();
    _repository = widget.repository ?? PatientOrdersRepositoryImpl(apiClient);
    _prescriptionRepository = widget.prescriptionRepository ??
        PatientPrescriptionsRepositoryImpl(apiClient);
    _tracking = widget.trackingRepository ?? TrackingRepositoryImpl(apiClient);
    // The order updates itself while the screen is open, so the patient sees
    // "On the way" without having to come back and refresh.
    _poller = LivePoller<PatientOrder>(
      fetch: () => _repository.getOrder(widget.orderId),
    )..addListener(_onPolled);
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  /// Delivered and declined orders will not change again: stop asking.
  void _onPolled() {
    final status = _poller.data?.status;
    if (status == 'delivered' || status == 'rejected') _poller.stop();
  }

  Future<void> _retry() => _poller.retry();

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
      case 'delivery_failed':
        return 'Delivery failed';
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
      case 'delivery_failed':
        return 'We could not deliver this order. The pharmacy will be in touch.';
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
      case 'delivery_failed':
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
      body: ListenableBuilder(
        listenable: _poller,
        builder: (context, _) {
          if (_poller.isInitialLoading) {
            return const SkeletonWithWakeHint(child: SkeletonDetail());
          }

          if (_poller.hasBlockingError) {
            return _OrderDetailMessage(
              title: 'We couldn’t load this order',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _retry,
            );
          }

          final order = _poller.data;
          if (order == null) {
            return const _OrderDetailMessage(
              title: 'Order unavailable',
              message: 'This order could not be found.',
            );
          }

          final theme = Theme.of(context);
          final statusColor = _statusColor(context, order.status);

          return RefreshIndicator(
            onRefresh: _poller.refresh,
            child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            children: [
              if (_poller.isStale) const StaleBanner(),
              if (order.isEmergency) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: EmergencyBadge(),
                ),
                const SizedBox(height: 10),
                const EmergencyNotice(),
                const SizedBox(height: 16),
              ],
              Text(
                order.medicineName,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                order.deliveryTown == null
                    ? 'Order #${order.id}'
                    : 'Order #${order.id} · ${order.deliveryTown}',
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
                      if (OrderTimeline.currentStep(order.status) != null) ...[
                        const SizedBox(height: 16),
                        OrderTimeline(status: order.status),
                      ],
                      if (widget.showTracking &&
                          order.status == 'out_for_delivery') ...[
                        const SizedBox(height: 16),
                        RiderTrackingCard(
                          orderId: order.id,
                          repository: _tracking,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (order.deliveryCode != null &&
                  const {'processing', 'ready_for_delivery', 'out_for_delivery'}
                      .contains(order.status)) ...[
                const SizedBox(height: 12),
                DeliveryCodeCard(code: order.deliveryCode!),
                const SizedBox(height: 6),
                Text(
                  'Give this code to the rider only when your medicine is in your hands.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (order.status == 'delivery_failed') ...[
                const SizedBox(height: 12),
                Text(
                  deliveryFailedText(order.deliveryFailedReason),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (order.prescriptionRequired) ...[
                const SizedBox(height: 12),
                _PrescriptionCard(
                  orderId: order.id,
                  repository: _prescriptionRepository,
                ),
              ],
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
            ),
          );
        },
      ),
    );
  }
}

class _PrescriptionCard extends StatefulWidget {
  const _PrescriptionCard({
    required this.orderId,
    required this.repository,
  });

  final int orderId;
  final PatientPrescriptionsRepository repository;

  @override
  State<_PrescriptionCard> createState() => _PrescriptionCardState();
}

class _PrescriptionCardState extends State<_PrescriptionCard> {
  late Future<PatientPrescription?> _prescriptionFuture;
  final _referenceController = TextEditingController();
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _prescriptionFuture = widget.repository.getForOrder(widget.orderId);
  }

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reference = _referenceController.text.trim();
    if (reference.isEmpty) {
      setState(() => _submitError = 'Add a prescription reference first.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final prescription = await widget.repository.submit(
        orderId: widget.orderId,
        documentReference: reference,
      );
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _prescriptionFuture = Future.value(prescription);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _submitError = 'We couldn’t submit the prescription. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FutureBuilder<PatientPrescription?>(
          future: _prescriptionFuture,
          builder: (context, snapshot) {
            final prescription = snapshot.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prescription required',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const SkeletonShimmer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonLine(widthFactor: 0.4),
                        SizedBox(height: 8),
                        SkeletonLine(widthFactor: 0.7),
                      ],
                    ),
                  )
                else if (snapshot.hasError)
                  const Text('We couldn’t load prescription status.')
                else if (prescription != null) ...[
                  Text('Status: ${prescription.status}'),
                  const SizedBox(height: 4),
                  Text('Reference: ${prescription.documentReference}'),
                  if (prescription.reviewNotes != null) ...[
                    const SizedBox(height: 4),
                    Text(prescription.reviewNotes!),
                  ],
                ] else ...[
                  const Text(
                    'Submit a prescription reference before the pharmacy can process this order.',
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _referenceController,
                    decoration: const InputDecoration(
                      labelText: 'Prescription reference',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: Text(
                      _isSubmitting ? 'Submitting…' : 'Submit prescription',
                    ),
                  ),
                  if (_submitError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _submitError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ],
              ],
            );
          },
        ),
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

/// Plain-words reason shown to the patient after a failed delivery.
String deliveryFailedText(String? reason) {
  final why = switch (reason) {
    'no_answer' => 'the rider could not reach you by phone',
    'not_home' => 'nobody was at the address',
    'refused' => 'the delivery was refused',
    'wrong_address' => 'the address could not be found',
    _ => 'the rider could not complete it',
  };
  return 'We could not deliver this order: $why. OSBRONT will contact you about delivering again.';
}
