import 'package:flutter/material.dart';

import '../../../../app/presentation/greeting.dart';
import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../../shop/domain/entities/shop_entities.dart';
import '../../../shop/presentation/controllers/cart_controller.dart';
import '../../../shop/presentation/pages/cart_page.dart';
import '../../../shop/presentation/pages/catalog_page.dart';
import '../../../shop/presentation/pages/medicine_detail_page.dart';
import '../../../shop/presentation/shop_dependencies.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../data/repositories/patient_orders_repository_impl.dart';
import '../../data/repositories/patient_pharmacy_repository_impl.dart';
import '../../domain/repositories/patient_orders_repository.dart';
import '../../domain/repositories/patient_pharmacy_repository.dart';
import '../widgets/active_order_card.dart';
import '../widgets/home_cards.dart';
import '../widgets/home_header.dart';
import '../widgets/upload_prescription_sheet.dart';
import 'patient_care_page.dart';
import 'patient_order_detail_page.dart';
import 'patient_orders_page.dart';
import 'patient_profile_page.dart';
import 'pharmacies_page.dart';

class PatientHomePage extends StatefulWidget {
  const PatientHomePage({
    required this.user,
    required this.onLogout,
    this.shopDependencies,
    this.cart,
    this.ordersRepository,
    this.pharmacyRepository,
    this.onOpenTab,
    this.clock = DateTime.now,
    super.key,
  });

  /// Inside the authenticated shell: switches the bottom-nav tab, so "View
  /// profile" opens the same Profile tab as the nav bar.
  final ValueChanged<int>? onOpenTab;

  /// Reads the time for the greeting. Tests pass a fixed one.
  final DateTime Function() clock;
  static const int profileTab = 3;

  final AuthenticatedUser user;
  final VoidCallback onLogout;

  /// Catalog, checkout, uploads and payment. Mocks by default: the catalog
  /// endpoints are planned, not live.
  final ShopDependencies? shopDependencies;

  /// Shared so the cart survives moving between tabs.
  final CartController? cart;

  /// Reads the patient's orders for the in-progress card. Real by default.
  final PatientOrdersRepository? ordersRepository;

  /// Reads the pharmacies for the "Active pharmacies" card. Real by default.
  final PatientPharmacyRepository? pharmacyRepository;

  @override
  State<PatientHomePage> createState() => _PatientHomePageState();
}

class _PatientHomePageState extends State<PatientHomePage> {
  late final ShopDependencies _shop =
      widget.shopDependencies ?? ShopDependencies();
  late final CartController _cart = widget.cart ?? CartController();
  late final PatientOrdersRepository _orders =
      widget.ordersRepository ?? PatientOrdersRepositoryImpl(ApiClient());
  late final PatientPharmacyRepository _pharmacies =
      widget.pharmacyRepository ?? PatientPharmacyRepositoryImpl(ApiClient());

  @override
  void dispose() {
    // Only dispose a cart this page made.
    if (widget.cart == null) _cart.dispose();
    super.dispose();
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openProfile() {
    if (widget.onOpenTab != null) {
      widget.onOpenTab!(PatientHomePage.profileTab);
      return;
    }
    _push(
      PatientProfilePage(
        user: widget.user,
        onLogout: widget.onLogout,
      ),
    );
  }

  void _openSearch() => _push(CatalogPage(dependencies: _shop, cart: _cart));

  void _openCart() => _push(CartPage(cart: _cart, dependencies: _shop));

  void _openMedicine(CatalogMedicine medicine) => _push(
        MedicineDetailPage(
          medicine: medicine,
          cart: _cart,
          dependencies: _shop,
        ),
      );

  void _openPharmacies() =>
      _push(PharmaciesPage(repository: _pharmacies));

  void _openOrders() => _push(const PatientOrdersPage());

  void _openOrder(int orderId) => _push(PatientOrderDetailPage(orderId: orderId));

  void _openCare() => _push(const PatientCarePage());

  void _openUploadPrescription() => showUploadPrescriptionSheet(
        context,
        onFindMedicine: _openSearch,
      );

  void _selectNavigation(int index) {
    switch (index) {
      case 1:
        _openOrders();
      case 2:
        _openCare();
      case 3:
        _openProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final firstName = widget.user.fullName.trim().split(' ').first;
    final picture = widget.user.profilePicture;
    final pictureUrl = (picture != null && picture.isNotEmpty) ? picture : null;

    // Figma "03 Patient home" (approved 16 Nov): blue header, then four cards.
    return Scaffold(
      backgroundColor: colors.surface,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: HomeHeader(
              cart: _cart,
              onCart: _openCart,
              onNotifications: _openCare,
              onSearch: _openSearch,
              greeting: '${timeOfDayGreeting(widget.clock())}, $firstName',
              subline: 'What do you need today?',
              pictureUrl: pictureUrl,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Only shows while an order is in progress.
                ActiveOrderCard(repository: _orders, onOpen: _openOrder),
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
                  child: ActivePharmaciesCard(
                    repository: _pharmacies,
                    towns: _shop.towns,
                    onSeeAll: _openPharmacies,
                  ),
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
                        onTap: _openOrders,
                      ),
                      QuickAction(
                        icon: Icons.local_hospital_outlined,
                        label: 'Care & follow-up',
                        onTap: _openCare,
                      ),
                      QuickAction(
                        icon: Icons.upload_file_outlined,
                        label: 'Upload prescription',
                        onTap: _openUploadPrescription,
                      ),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
      // Outside the shell (tests, previews) the page draws its own bar; inside
      // the shell this is hidden and the shell's bar is used.
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: 0,
        onSelected: _selectNavigation,
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
          OsbrontNavItem(icon: Icons.favorite_border_rounded, label: 'Care'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ],
      ),
    );
  }
}
