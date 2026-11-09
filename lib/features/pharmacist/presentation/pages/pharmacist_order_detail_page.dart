import '../../../../app/presentation/widgets/emergency_badge.dart';
import 'package:flutter/material.dart';

import '../../../../core/format/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_message.dart';
import '../../data/repositories/pharmacist_orders_repository_impl.dart';
import '../../domain/entities/pharmacist_order.dart';
import '../../domain/repositories/pharmacist_orders_repository.dart';
import '../../../prescription/data/repositories/prescription_repository_impl.dart';
import '../../../prescription/domain/entities/prescription.dart';
import '../../../prescription/domain/repositories/prescription_repository.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

class PharmacistOrderDetailPage extends StatefulWidget {
  const PharmacistOrderDetailPage({
    required this.orderId,
    this.repository,
    this.prescriptionRepository,
    super.key,
  });

  final int orderId;
  final PharmacistOrdersRepository? repository;
  final PrescriptionRepository? prescriptionRepository;

  @override
  State<PharmacistOrderDetailPage> createState() =>
      _PharmacistOrderDetailPageState();
}

class _PharmacistOrderDetailPageState
    extends State<PharmacistOrderDetailPage> {
  late final PharmacistOrdersRepository _repository =
      widget.repository ?? PharmacistOrdersRepositoryImpl(ApiClient());
  late final PrescriptionRepository _prescriptionRepository =
      widget.prescriptionRepository ?? PrescriptionRepositoryImpl(ApiClient());

  late Future<PharmacistOrder> _orderFuture =
      _repository.getOrder(widget.orderId);
  late Future<Prescription?> _prescriptionFuture =
      _prescriptionRepository.getForOrder(widget.orderId);

  bool _reviewing = false;
  bool _reviewingPrescription = false;
  bool _prescriptionApproved = false;

  @override
  void initState() {
    super.initState();
    _syncPrescriptionState(_prescriptionFuture);
  }

  void _syncPrescriptionState(Future<Prescription?> future) {
    future.then(
      (prescription) {
        if (!mounted) return;
        setState(() => _prescriptionApproved = prescription?.status == 'approved');
      },
      onError: (_) {},
    );
  }

  void _reload() {
    final prescriptionFuture = _prescriptionRepository.getForOrder(widget.orderId);
    setState(() {
      _orderFuture = _repository.getOrder(widget.orderId);
      _prescriptionFuture = prescriptionFuture;
      _prescriptionApproved = false;
    });
    _syncPrescriptionState(prescriptionFuture);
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
    } catch (error) {
      if (!mounted) return;

      setState(() => _reviewing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isPaymentRequired(error)
                ? 'The patient has not paid yet. You can process this order '
                    'once the payment goes through.'
                : 'The order could not be updated. Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _reviewPrescription(
    Prescription prescription,
    String status, {
    String? reviewNotes,
  }) async {
    setState(() => _reviewingPrescription = true);
    try {
      final updated = await _prescriptionRepository.review(
        prescription.id,
        status,
        reviewNotes: reviewNotes,
      );
      if (!mounted) return;
      setState(() {
        _reviewingPrescription = false;
        _prescriptionFuture = Future.value(updated);
        _prescriptionApproved = updated.status == 'approved';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(status == 'approved' ? 'Prescription approved.' : 'Prescription rejected.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _reviewingPrescription = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The prescription could not be updated. Please try again.')),
      );
    }
  }

  Future<void> _rejectPrescription(Prescription prescription) async {
    final controller = TextEditingController();
    final notes = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject prescription'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              Navigator.of(context).pop(value);
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (notes == null || !mounted) return;
    await _reviewPrescription(prescription, 'rejected', reviewNotes: notes);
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

  /// Where a catalog order stands on payment, for the pharmacist.
  String? _paymentNote(PharmacistOrder order) {
    if (!order.isCatalogOrder || order.status != 'pending') return null;

    if (order.prescriptionRequired && order.prescriptionReview == 'pending') {
      return 'Check the prescription first. The patient can only pay after '
          'you approve it.';
    }
    if (order.paymentAllowed == true) {
      return 'Waiting for the patient to pay. You can process the order as '
          'soon as the payment goes through.';
    }
    return null;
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
            return const SkeletonDetail();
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
                      if (order.isEmergency) ...[
                        const EmergencyBadge(),
                        const SizedBox(height: 10),
                        const EmergencyNotice(onDark: true),
                        const SizedBox(height: 12),
                      ],
                      Text(
                        order.medicineName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        order.deliveryTown == null
                            ? 'Order #${order.id}'
                            : 'Order #${order.id} · Delivery town: ${order.deliveryTown}',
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
                if (order.isCatalogOrder) ...[
                  const SizedBox(height: 16),
                  _ItemsCard(order: order),
                ],
                if (_paymentNote(order) != null) ...[
                  const SizedBox(height: 16),
                  _PaymentNote(message: _paymentNote(order)!),
                ],
                if (order.prescriptionRequired) ...[
                  const SizedBox(height: 16),
                  FutureBuilder<Prescription?>(
                    future: _prescriptionFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const _PrescriptionCardLoading();
                      }
                      if (snapshot.hasError) {
                        return _DetailCard(
                          children: [
                            _DetailRow(
                              label: 'Prescription',
                              value: 'Could not load',
                              valueColor: colors.error,
                            ),
                          ],
                        );
                      }
                      final prescription = snapshot.data;
                      if (prescription == null) {
                        return _DetailCard(
                          children: [
                            _DetailRow(
                              label: 'Prescription',
                              value: 'Not submitted',
                              valueColor: colors.onSurfaceVariant,
                            ),
                          ],
                        );
                      }
                      final pending = prescription.status == 'pending_review';
                      return _PrescriptionReviewCard(
                        prescription: prescription,
                        reviewing: _reviewingPrescription,
                        onApprove: pending
                            ? () => _reviewPrescription(prescription, 'approved')
                            : null,
                        onReject: pending
                            ? () => _rejectPrescription(prescription)
                            : null,
                      );
                    },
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
                          onPressed: _reviewing || (order.prescriptionRequired && !_prescriptionApproved)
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


class _PrescriptionCardLoading extends StatelessWidget {
  const _PrescriptionCardLoading();

  @override
  Widget build(BuildContext context) {
    return const SkeletonShimmer(
      child: SkeletonBox(height: 92, radius: 16),
    );
  }
}

class _PrescriptionReviewCard extends StatelessWidget {
  const _PrescriptionReviewCard({
    required this.prescription,
    required this.reviewing,
    this.onApprove,
    this.onReject,
  });

  final Prescription prescription;
  final bool reviewing;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  String get _statusLabel => switch (prescription.status) {
        'pending_review' => 'Pending review',
        'approved' => 'Approved',
        'rejected' => 'Rejected',
        _ => prescription.status.replaceAll('_', ' '),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pending = prescription.status == 'pending_review';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.description_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Prescription',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  _statusLabel,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: prescription.status == 'rejected' ? colors.error : colors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _DetailRow(label: 'Document', value: prescription.documentReference),
            if (prescription.reviewNotes != null)
              _DetailRow(label: 'Review note', value: prescription.reviewNotes!),
            if (pending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: reviewing ? null : onReject,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: reviewing ? null : onApprove,
                      child: reviewing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Approve'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}


/// The medicines on a catalog order, with what the pharmacy earns from it.
/// Service and delivery fees are not the pharmacy's, so they are not shown.
class _ItemsCard extends StatelessWidget {
  const _ItemsCard({required this.order});

  final PharmacistOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Items',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            for (final line in order.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${line.quantity} × ${line.medicineName}'),
                    ),
                    Text(formatNaira(line.lineTotalKobo)),
                  ],
                ),
              ),
            if (order.subtotalKobo != null) ...[
              const Divider(height: 24),
              _TotalRow(label: 'Medicines', kobo: order.subtotalKobo!),
            ],
            if (order.pharmacyPayoutKobo != null)
              _TotalRow(
                label: 'Your share',
                kobo: order.pharmacyPayoutKobo!,
                bold: true,
              ),
          ],
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.kobo, this.bold = false});

  final String label;
  final int kobo;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: bold ? FontWeight.w800 : null,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(formatNaira(kobo), style: style),
        ],
      ),
    );
  }
}

class _PaymentNote extends StatelessWidget {
  const _PaymentNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
