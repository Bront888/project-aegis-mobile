import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../../../auth/presentation/widgets/document_upload_field.dart';
import '../../../coverage/domain/coverage.dart';
import '../../../coverage/presentation/pages/town_picker_page.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../controllers/cart_controller.dart';
import '../shop_dependencies.dart';
import '../widgets/delivering_in_banner.dart';
import 'order_payment_page.dart';

/// Address, prescription if needed, then place the order. The server prices
/// it: this screen never sends an amount.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({
    required this.cart,
    required this.dependencies,
    super.key,
  });

  final CartController cart;
  final ShopDependencies dependencies;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _prescription = TextEditingController();
  bool _placing = false;
  String? _failure;

  @override
  void dispose() {
    _address.dispose();
    _prescription.dispose();
    super.dispose();
  }

  /// After a refused town the cart no longer fits, so it is emptied and the
  /// person goes back to browse in the new town.
  Future<void> _changeTown() async {
    final before = widget.dependencies.towns.town;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TownPickerPage(
          repository: widget.dependencies.coverage,
          location: widget.dependencies.location,
          useIds: widget.dependencies.townIds,
          store: widget.dependencies.towns,
        ),
      ),
    );
    if (!mounted) return;
    if (before == null) {
      // First choice of town: the cart is untouched. The server checks that
      // this pharmacy serves the town when the order is placed.
      setState(() => _failure = null);
      return;
    }
    if (widget.dependencies.towns.town != before) {
      widget.cart.clear();
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _place() async {
    if (_placing) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final pharmacyId = widget.cart.pharmacyId;
    if (pharmacyId == null) return;

    // The server needs the delivery town. Find medicine no longer asks for
    // one, so this is where a person who skipped it chooses it.
    if (widget.dependencies.towns.town == null) {
      setState(() => _failure = 'Choose your delivery town first.');
      return;
    }

    setState(() {
      _placing = true;
      _failure = null;
    });
    try {
      final order = await widget.dependencies.checkout.checkout(
        pharmacyId: pharmacyId,
        deliveryAddress: _address.text.trim(),
        items: widget.cart.toCheckoutItems(),
        deliveryTown: widget.dependencies.towns.town?.displayName,
        deliveryTownId: widget.dependencies.towns.town?.id,
      );

      final reference = _prescription.text.trim();
      if (reference.isNotEmpty) {
        await widget.dependencies.prescriptions.submit(
          orderId: order.id,
          documentReference: reference,
        );
      }

      if (!mounted) return;
      widget.cart.clear();
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: widget.dependencies,
          ),
        ),
      );
    } on CheckoutRejected catch (error) {
      if (mounted) setState(() => _failure = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _failure = 'We could not place your order. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cart = widget.cart;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const DeliveringInBanner(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Delivery address',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (widget.dependencies.towns.town == null) ...[
              OutlinedButton.icon(
                onPressed: _changeTown,
                icon: const Icon(Icons.location_on_outlined),
                label: const Text('Choose delivery town'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (widget.dependencies.towns.town != null) ...[
              Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 18, color: theme.colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Town: ${widget.dependencies.towns.town!.displayName}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextFormField(
              controller: _address,
              maxLines: 3,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Street, landmark, area and city',
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.length < 10) {
                  return 'Give a full address so the rider can find you.';
                }
                return null;
              },
            ),
            if (cart.needsPrescription) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Your prescription',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'A pharmacist checks it before you pay. Nothing is charged until it is approved.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DocumentUploadField(
                controller: _prescription,
                label: 'Prescription',
                kind: 'prescription',
                repository: widget.dependencies.uploads,
                hint: 'A clear photo or PDF, up to 5 MB',
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Your order',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final line in cart.lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text('${line.quantity} × ${line.title}')),
                    Text(formatNaira(line.estimateKobo)),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: Text('Medicines', style: theme.textTheme.bodyMedium),
                ),
                Text(
                  formatNaira(cart.estimatedSubtotalKobo),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'The pharmacy confirms the final price, including the service and delivery fees, on the next screen.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_failure != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  _failure!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
              // The server's fixed refusal: this pharmacy does not serve the
              // chosen town. Offer a way out instead of a dead end.
              if (_failure == notHereYetText)
                TextButton(
                  onPressed: _changeTown,
                  child: const Text('Choose another town'),
                ),
            ],
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: _placing ? null : _place,
              icon: _placing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_placing ? 'Placing your order…' : 'Place order'),
            ),
          ],
        ),
      ),
    );
  }
}
