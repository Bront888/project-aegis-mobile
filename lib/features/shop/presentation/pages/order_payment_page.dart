import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/presentation/widgets/status_chip.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../../../../core/live/live_poller.dart';
import '../../domain/entities/shop_entities.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../shop_dependencies.dart';
import '../widgets/shop_widgets.dart';

/// After checkout: the fee breakdown, the wait for a prescription check, and
/// the Pay button, which appears only when the server says payment is allowed.
class OrderPaymentPage extends StatefulWidget {
  const OrderPaymentPage({
    required this.orderId,
    required this.dependencies,
    this.initialOrder,
    super.key,
  });

  final int orderId;
  final ShopDependencies dependencies;
  final CheckoutOrder? initialOrder;

  @override
  State<OrderPaymentPage> createState() => _OrderPaymentPageState();
}

class _OrderPaymentPageState extends State<OrderPaymentPage> {
  late final LivePoller<CheckoutOrder> _poller = LivePoller<CheckoutOrder>(
    fetch: () => widget.dependencies.checkout.getOrder(widget.orderId),
    interval: const Duration(seconds: 10),
  );

  /// One key per payment attempt, so a retry of the same attempt is not
  /// charged twice.
  String? _attemptKey;
  bool _paying = false;
  bool _cancelling = false;
  String? _payFailure;

  /// Only an order that has not been paid can be cancelled from the app.
  static bool _canCancel(CheckoutOrder order) => order.status == 'pending';

  Future<void> _cancel(CheckoutOrder order) async {
    if (_cancelling || _paying) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
          'Nothing has been charged. You can order again at any time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _cancelling = true;
      _payFailure = null;
    });
    try {
      await widget.dependencies.checkout.cancel(order.id);
      _attemptKey = null;
      await _poller.refresh();
    } on CheckoutRejected catch (error) {
      if (mounted) setState(() => _payFailure = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _payFailure =
              'The order could not be cancelled. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _poller.start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  Future<void> _pay(CheckoutOrder order) async {
    if (_paying) return;
    setState(() {
      _paying = true;
      _payFailure = null;
    });
    final key = _attemptKey ??= _newKey(order.id);
    try {
      final session = await widget.dependencies.checkout.startPayment(
        order.id,
        idempotencyKey: key,
      );
      if (!PaymentSession.isTrusted(session.authorizationUrl)) {
        // Never open an address the server did not point at Paystack.
        if (mounted) {
          setState(
            () => _payFailure =
                'We could not verify the payment page. Please try again.',
          );
        }
        return;
      }
      final opened = await widget.dependencies.payment.open(session);
      if (!mounted) return;
      if (!opened) {
        setState(
          () => _payFailure =
              'We could not open the payment page. Your order is saved. Tap Pay to try again.',
        );
      } else {
        // The person pays on Paystack; polling picks up the new status.
        _attemptKey = null;
        await _poller.refresh();
      }
    } on CheckoutRejected catch (error) {
      if (mounted) setState(() => _payFailure = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _payFailure = 'Payment could not be started. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  static String _newKey(int orderId) {
    final random = Random.secure();
    final tail = List<int>.generate(
      8,
      (_) => random.nextInt(16),
    ).map((n) => n.toRadixString(16)).join();
    return 'order-$orderId-$tail';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId}')),
      body: ListenableBuilder(
        listenable: _poller,
        builder: (context, _) {
          final order = _poller.data ?? widget.initialOrder;
          if (order == null) {
            if (_poller.hasBlockingError) {
              return ErrorState(onRetry: _poller.retry);
            }
            return const SkeletonWithWakeHint(child: SkeletonDetail());
          }
          return RefreshIndicator(
            onRefresh: _poller.refresh,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (_poller.isStale) const StaleBanner(),
                _ReviewState(order: order),
                const SizedBox(height: AppSpacing.lg),
                if (order.status == 'rejected' && !order.isRejected) ...[
                  const _Notice(
                    message: 'This order was cancelled. Nothing was charged.',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (order.deliveryCode != null &&
                    order.deliveryCode!.isNotEmpty) ...[
                  DeliveryCodeCard(code: order.deliveryCode!),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _OrderSummary(order: order),
                if (_payFailure != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _Notice(message: _payFailure!, error: true),
                ],
                const SizedBox(height: AppSpacing.xl),
                if (order.paymentAllowed)
                  FilledButton.icon(
                    onPressed: _paying ? null : () => _pay(order),
                    icon: _paying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.lock_rounded),
                    label: Text(_paying ? 'Opening payment…' : 'Pay now'),
                  ),
                if (_canCancel(order)) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _cancelling || _paying
                        ? null
                        : () => _cancel(order),
                    child: Text(_cancelling ? 'Cancelling…' : 'Cancel order'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ReviewState extends StatelessWidget {
  const _ReviewState({required this.order});

  final CheckoutOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (
      IconData icon,
      String title,
      String body,
      Color color,
    ) = switch (order.prescriptionReview) {
      PrescriptionReview.pending => (
        Icons.hourglass_top_rounded,
        'Waiting for the pharmacist to check your prescription',
        'This usually takes a few minutes. You pay only after it is approved, and we will keep this screen up to date.',
        AppTheme.warning,
      ),
      PrescriptionReview.approved => (
        Icons.verified_rounded,
        'Prescription approved',
        'You can pay now. Your medicine is prepared as soon as the payment goes through.',
        AppTheme.success,
      ),
      PrescriptionReview.rejected => (
        Icons.cancel_rounded,
        'The pharmacist could not approve this prescription',
        'Nothing was charged and the order was cancelled. Talk to your pharmacist or doctor, then order again.',
        AppTheme.error,
      ),
      PrescriptionReview.notRequired => (
        Icons.shopping_bag_rounded,
        'Order placed',
        'Pay to have your medicine prepared and sent out.',
        AppTheme.osbrontBlue,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    OrderStatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.order});

  final CheckoutOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What you are paying for',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final line in order.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  child: Text('${line.quantity} × ${line.medicineName}'),
                ),
                Text(formatNaira(line.lineTotalKobo)),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        FeeBreakdown(
          subtotalKobo: order.subtotalKobo,
          serviceFeeKobo: order.serviceFeeKobo,
          deliveryFeeKobo: order.deliveryFeeKobo,
          totalKobo: order.totalKobo,
        ),
        if (order.deliveryAddress.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Delivering to',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            [
              order.deliveryAddress,
              if (order.deliveryTown != null) order.deliveryTown!,
            ].join(', '),
            style: theme.textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, this.error = false});

  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: error ? colors.errorContainer : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: error ? colors.onErrorContainer : colors.onSurface,
        ),
      ),
    );
  }
}
