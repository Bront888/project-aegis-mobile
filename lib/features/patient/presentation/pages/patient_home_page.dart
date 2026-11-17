import 'package:flutter/material.dart';

import '../../../../app/presentation/greeting.dart';
import '../../../../app/presentation/widgets/osbront_action_card.dart';
import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../../app/presentation/widgets/osbront_dialogs.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../../shop/presentation/controllers/cart_controller.dart';
import '../../../shop/presentation/pages/cart_page.dart';
import '../../../shop/presentation/pages/catalog_page.dart';
import '../../../shop/presentation/shop_dependencies.dart';
import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_orders_repository_impl.dart';
import '../../domain/repositories/patient_orders_repository.dart';
import '../widgets/active_order_card.dart';
import '../widgets/upload_prescription_sheet.dart';
import 'patient_order_detail_page.dart';
import 'patient_orders_page.dart';
import 'patient_care_page.dart';
import 'patient_profile_page.dart';

class PatientHomePage extends StatefulWidget {
  const PatientHomePage({
    required this.user,
    required this.onLogout,
    this.shopDependencies,
    this.cart,
    this.ordersRepository,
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

  @override
  State<PatientHomePage> createState() => _PatientHomePageState();
}

class _PatientHomePageState extends State<PatientHomePage> {
  int _currentIndex = 0;

  late final ShopDependencies _shop =
      widget.shopDependencies ?? ShopDependencies();
  late final CartController _cart = widget.cart ?? CartController();
  late final PatientOrdersRepository _orders =
      widget.ordersRepository ?? PatientOrdersRepositoryImpl(ApiClient());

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

  void _openOrders() => _push(const PatientOrdersPage());

  void _openOrder(int orderId) => _push(PatientOrderDetailPage(orderId: orderId));

  void _openCare() => _push(const PatientCarePage());

  void _openUploadPrescription() => showUploadPrescriptionSheet(
        context,
        onFindMedicine: _openSearch,
      );

  void _showAppointments() {
    showComingSoonSheet(
      context,
      feature: 'Appointments',
      icon: Icons.calendar_month_outlined,
    );
  }

  void _selectNavigation(int index) {
    switch (index) {
      case 0:
        setState(() => _currentIndex = 0);
      case 1:
        _openSearch();
      case 2:
        _showAppointments();
      case 3:
        showComingSoonSheet(
          context,
          feature: 'Lab reports',
          icon: Icons.assignment_outlined,
        );
      case 4:
        _openProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstName = widget.user.fullName.trim().split(' ').first;
    final picture = widget.user.profilePicture;
    final pictureUrl = (picture != null && picture.isNotEmpty) ? picture : null;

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
                        IconButton(
                          onPressed: _openCare,
                          tooltip: 'Care updates',
                          color: Colors.white,
                          icon: const Icon(Icons.notifications_none_rounded),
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
                            backgroundImage: pictureUrl == null
                                ? null
                                : NetworkImage(pictureUrl),
                            child: pictureUrl == null
                                ? Icon(Icons.person, color: colors.primary)
                                : null,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              '${timeOfDayGreeting(widget.clock())}, $firstName',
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
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: _openOrders,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: colors.primary,
                            ),
                            child: const Text('View orders'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _openProfile,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Colors.white70,
                                width: 1.5,
                              ),
                            ),
                            child: const Text('View profile'),
                          ),
                        ),
                      ],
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
                ActiveOrderCard(repository: _orders, onOpen: _openOrder),
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 60),
                  child: _HomeNotice(
                    text: 'Your healthcare, within reach.',
                    onTap: _openSearch,
                  ),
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
                          icon: Icons.receipt_long_outlined,
                          title: 'My orders',
                          onTap: _openOrders,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 180),
                  child: Row(
                    children: [
                      Expanded(
                        child: OsbrontActionCard(
                          icon: Icons.local_hospital_outlined,
                          title: 'Care & follow-up',
                          onTap: _openCare,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: OsbrontActionCard(
                          icon: Icons.upload_file_outlined,
                          title: 'Upload prescription',
                          onTap: _openUploadPrescription,
                        ),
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
        currentIndex: _currentIndex,
        onSelected: _selectNavigation,
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.local_pharmacy_outlined, label: 'Pharmacy'),
          OsbrontNavItem(icon: Icons.calendar_month_outlined, label: 'Appointments'),
          OsbrontNavItem(icon: Icons.assignment_outlined, label: 'Lab Reports'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeNotice extends StatelessWidget {
  const _HomeNotice({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Expanded(child: Text(text)),
              const Icon(Icons.arrow_forward_rounded, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
