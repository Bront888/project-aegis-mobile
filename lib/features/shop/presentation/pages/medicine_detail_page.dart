import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../../domain/entities/shop_entities.dart';
import '../controllers/cart_controller.dart';
import '../shop_dependencies.dart';
import '../widgets/shop_widgets.dart';
import 'cart_page.dart';

class MedicineDetailPage extends StatefulWidget {
  const MedicineDetailPage({
    required this.medicine,
    required this.cart,
    required this.dependencies,
    super.key,
  });

  final CatalogMedicine medicine;
  final CartController cart;
  final ShopDependencies dependencies;

  @override
  State<MedicineDetailPage> createState() => _MedicineDetailPageState();
}

class _MedicineDetailPageState extends State<MedicineDetailPage> {
  late Future<MedicineDetail> _future = _fetch();

  Future<MedicineDetail> _fetch() => widget.dependencies.catalog.detail(
    widget.medicine.id,
    town: widget.dependencies.towns.town?.displayName,
    townId: widget.dependencies.towns.town?.id,
  );

  void _retry() => setState(() {
    _future = _fetch();
  });

  Future<void> _add(MedicineOffer offer) async {
    final cart = widget.cart;
    final messenger = ScaffoldMessenger.of(context);

    if (cart.conflictsWith(offer.pharmacyId)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Start a new cart?'),
          content: Text(
            'Your cart has items from ${cart.pharmacyName}. '
            'An order can come from one pharmacy only.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep my cart'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Start new cart'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      cart.replaceWith(widget.medicine, offer);
    } else if (!cart.add(widget.medicine, offer)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No more of this medicine can be added.')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${widget.medicine.title} added'),
        // A snackbar with an action stays up until tapped unless told not to,
        // and it would sit over the Checkout button.
        persist: false,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'View cart',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  CartPage(cart: cart, dependencies: widget.dependencies),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final m = widget.medicine;

    return Scaffold(
      appBar: AppBar(title: Text(m.name)),
      body: FutureBuilder<MedicineDetail>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SkeletonWithWakeHint(child: SkeletonDetail());
          }
          if (snapshot.hasError) return ErrorState(onRetry: _retry);
          final offers = snapshot.requireData.offers;

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Text(
                m.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (m.requiresPrescription) const RxBadge(),
                  if (m.dosageForm != null) Chip(label: Text(m.dosageForm!)),
                  if (m.category != null) Chip(label: Text(m.category!)),
                ],
              ),
              if (m.description != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  m.description!,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
              if (m.requiresPrescription) ...[
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    'A pharmacist checks your prescription before you pay.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Available at',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              if (offers.isEmpty)
                const EmptyStateInline(
                  message: 'No pharmacy has this in stock right now.',
                )
              else
                for (final offer in offers)
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: ListTile(
                      title: Text(
                        offer.pharmacyName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        [
                          if (offer.city != null) offer.city!,
                          if (offer.stockQuantity <= 5)
                            'Only ${offer.stockQuantity} left',
                        ].join(' · '),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatNaira(offer.priceKobo),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          SizedBox(
                            height: 28,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 28),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: () => _add(offer),
                              child: const Text('Add'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class EmptyStateInline extends StatelessWidget {
  const EmptyStateInline({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}
