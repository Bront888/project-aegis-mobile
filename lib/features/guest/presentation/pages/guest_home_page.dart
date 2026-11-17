import 'package:flutter/material.dart';

import '../../../../app/auth_gate.dart';
import '../../../../app/presentation/greeting.dart';
import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../../../shop/presentation/controllers/cart_controller.dart';
import '../../../shop/presentation/pages/cart_page.dart';
import '../../../shop/domain/entities/shop_entities.dart';
import '../../../shop/presentation/pages/catalog_page.dart';
import '../../../shop/presentation/pages/medicine_detail_page.dart';
import '../../../patient/presentation/widgets/home_cards.dart';
import '../../../patient/presentation/widgets/home_header.dart';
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

  void _openMedicine(CatalogMedicine medicine) => _push(
        MedicineDetailPage(
          medicine: medicine,
          cart: _cart,
          dependencies: _shop,
        ),
      );

  void _openAccount() => _push(
        LoginRolePage(onAuthenticated: () => _restartSignedIn(context)),
      );

  void _needsAccount() => _askToSignIn(context);

  void _selectNavigation(int index) {
    switch (index) {
      case 1 || 2:
        _needsAccount();
      case 3:
        _openAccount();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Figma "03b Guest home" (approved 16 Nov): the patient home with the
    // account-only parts locked.
    return Scaffold(
      backgroundColor: colors.surface,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: HomeHeader(
              cart: _cart,
              onCart: _openCart,
              onNotifications: _needsAccount,
              onSearch: _openSearch,
              greeting: '${timeOfDayGreeting(widget.clock())}, Guest',
              subline: 'Browse freely. Sign up to order.',
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 60),
                  child: NeedMedicineCard(
                    catalog: _shop.catalog,
                    towns: _shop.towns,
                    onOpenMedicine: _openMedicine,
                    onSeeMore: _openSearch,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 120),
                  child: LockedPharmaciesCard(onCreateAccount: _openAccount),
                ),
                const SizedBox(height: AppSpacing.md),
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 180),
                  child: QuickActionsCard(
                    actions: [
                      QuickAction(
                        icon: Icons.medication_outlined,
                        label: 'Find medicine',
                        onTap: _openSearch,
                      ),
                      QuickAction(
                        icon: Icons.receipt_long_outlined,
                        label: 'My orders',
                        onTap: _needsAccount,
                      ),
                      QuickAction(
                        icon: Icons.local_hospital_outlined,
                        label: 'Care & follow-up',
                        onTap: _needsAccount,
                      ),
                      QuickAction(
                        icon: Icons.upload_file_outlined,
                        label: 'Upload prescription',
                        onTap: _needsAccount,
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: 0,
        onSelected: _selectNavigation,
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
          OsbrontNavItem(icon: Icons.favorite_border_rounded, label: 'Care'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Sign in'),
        ],
      ),
    );
  }
}
