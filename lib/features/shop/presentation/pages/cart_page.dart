import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../controllers/cart_controller.dart';
import '../shop_dependencies.dart';
import '../widgets/delivering_in_banner.dart';
import '../widgets/shop_widgets.dart';
import 'checkout_page.dart';

class CartPage extends StatelessWidget {
  const CartPage({required this.cart, required this.dependencies, super.key});

  final CartController cart;
  final ShopDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Your cart')),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) {
          if (cart.isEmpty) {
            return EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Your cart is empty',
              message: 'Search for a medicine to get started.',
              actionLabel: 'Find medicine',
              onAction: () => Navigator.of(context).pop(),
            );
          }

          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  0,
                ),
                child: DeliveringInBanner(),
              ),
              if (cart.pharmacyName != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_pharmacy_outlined, size: 18),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'From ${cart.pharmacyName}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: cart.lines.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: AppSpacing.xl),
                  itemBuilder: (context, index) {
                    final line = cart.lines[index];
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${formatNaira(line.unitPriceKobo)} each',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (line.requiresPrescription) ...[
                                const SizedBox(height: 6),
                                const RxBadge(),
                              ],
                            ],
                          ),
                        ),
                        QuantityStepper(
                          quantity: line.quantity,
                          max: line.maxQuantity,
                          onChanged: (q) =>
                              cart.setQuantity(line.medicineId, q),
                        ),
                      ],
                    );
                  },
                ),
              ),
              _CartFooter(cart: cart, dependencies: dependencies),
            ],
          );
        },
      ),
    );
  }
}

class _CartFooter extends StatelessWidget {
  const _CartFooter({required this.cart, required this.dependencies});

  final CartController cart;
  final ShopDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Medicines', style: theme.textTheme.bodyMedium),
                ),
                Text(
                  formatNaira(cart.estimatedSubtotalKobo),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Service and delivery fees are added at checkout.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final gate = dependencies.onGuestCheckout;
                  if (gate != null) {
                    gate(context);
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          CheckoutPage(cart: cart, dependencies: dependencies),
                    ),
                  );
                },
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Checkout'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
