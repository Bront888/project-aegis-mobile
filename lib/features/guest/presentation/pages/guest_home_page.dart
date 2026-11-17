import 'package:flutter/material.dart';

import '../../../../app/auth_gate.dart';
import '../../../../app/presentation/greeting.dart';
import '../../../../app/presentation/widgets/osbront_action_card.dart';
import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../../../shop/presentation/controllers/cart_controller.dart';
import '../../../shop/presentation/pages/cart_page.dart';
import '../../../shop/presentation/pages/catalog_page.dart';
import '../../../shop/presentation/shop_dependencies.dart';
import '../widgets/authentication_required_dialog.dart';

/// The home a guest sees: the patient home with nothing that belongs to an
/// account. A guest can search the public catalog and fill a cart (kept in
/// memory only). Checkout and uploading a prescription ask for an account
/// first. Orders, care updates and the profile are not shown at all, and no
/// request that needs a sign-in is made from here.
class GuestHomePage extends StatefulWidget {
  const GuestHomePage({
    this.shopBuilder,
    this.cart,
    this.clock = DateTime.now,
    super.key,
  });

  /// Builds the shop dependencies around the guest checkout gate, so the gate
  /// is always on. Tests use it to swap in fake repositories.
  final ShopDependencies Function(void Function(BuildContext) onGuestCheckout)?
      shopBuilder;
  final CartController? cart;

  /// Reads the time for the greeting. Tests pass a fixed one.
  final DateTime Function() clock;

  @override
  State<GuestHomePage> createState() => _GuestHomePageState();
}

class _GuestHomePageState extends State<GuestHomePage> {
  late final CartController _cart = widget.cart ?? CartController();
  late final ShopDependencies _shop = widget.shopBuilder != null
      ? widget.shopBuilder!(_askToSignIn)
      : ShopDependencies(onGuestCheckout: _askToSignIn);

  @override
  void dispose() {
    if (widget.cart == null) _cart.dispose();
    super.dispose();
  }

  /// Asks the guest to sign in or create an account, then starts the app
  /// again as that person. Called with the context of the screen that needs
  /// the account (the cart, for checkout).
  void _askToSignIn(BuildContext context) {
    AuthenticationRequiredDialog.show(
      context,
      onAuthenticated: () => _restartSignedIn(context),
    );
  }

  void _restartSignedIn(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => AuthGate()),
      (route) => false,
    );
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  void _openSearch() => _push(CatalogPage(dependencies: _shop, cart: _cart));

  void _openCart() => _push(CartPage(cart: _cart, dependencies: _shop));

  void _openAccount() => _push(
        LoginRolePage(onAuthenticated: () => _restartSignedIn(context)),
      );

  void _uploadPrescription() => _askToSignIn(context);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: OsbrontHeroHeader(
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const OsbrontBrandHeader(onDark: true),
                        const Spacer(),
                        ListenableBuilder(
                          listenable: _cart,
                          builder: (context, _) => IconButton(
                            onPressed: _openCart,
                            tooltip: 'Cart, ${_cart.itemCount} items',
                            color: Colors.white,
                            icon: Badge(
                              isLabelVisible: _cart.itemCount > 0,
                              label: Text('${_cart.itemCount}'),
                              child: const Icon(Icons.shopping_bag_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Material(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        onTap: _openSearch,
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          height: 48,
                          child: Row(
                            children: [
                              Icon(Icons.search, color: colors.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Search for medicines and pharmacies',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    OsbrontEntrance(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.person, color: colors.primary),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              '${timeOfDayGreeting(widget.clock())}, Guest',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _openAccount,
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: colors.primary,
                        ),
                        child: const Text('Create account or sign in'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 60),
                  child: _LockedPharmaciesCard(onTap: _openAccount),
                ),
                const SizedBox(height: 24),
                Text(
                  'What do you need?',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 120),
                  child: Row(
                    children: [
                      Expanded(
                        child: OsbrontActionCard(
                          icon: Icons.medication_outlined,
                          title: 'Find medicine',
                          onTap: _openSearch,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: OsbrontActionCard(
                          icon: Icons.upload_file_outlined,
                          title: 'Upload prescription',
                          onTap: _uploadPrescription,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'You can add medicines to your cart as a guest. We ask you to create an account when you check out, so your order and delivery stay connected to you.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stands where "Active pharmacies in your area" is for a patient. A guest
/// has no town on file, so nothing about pharmacies is loaded or shown.
class _LockedPharmaciesCard extends StatelessWidget {
  const _LockedPharmaciesCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(AppRadius.lg);

    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: colors.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active pharmacies in your area',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sign up to view pharmacies near you',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
