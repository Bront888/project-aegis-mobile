import 'package:flutter/material.dart';

import '../../../core/live/live_poller.dart';
import '../../../features/admin/presentation/pages/admin_verification_page.dart';
import '../../../core/network/api_client.dart';
import '../../../features/auth/domain/entities/authenticated_user.dart';
import '../../../features/courier/data/repositories/courier_balance_repository_impl.dart';
import '../../../features/courier/data/repositories/courier_stats_repository_impl.dart';
import '../../../features/courier/data/repositories/mock_courier_jobs_repository.dart';
import '../../../features/courier/data/repositories/courier_jobs_repository_impl.dart';
import '../../../features/courier/domain/entities/courier_balance.dart';
import '../../../features/courier/domain/repositories/courier_jobs_repository.dart';
import '../../../features/courier/domain/repositories/courier_stats_repository.dart';
import '../../../features/courier/presentation/pages/courier_earnings_page.dart';
import '../../../features/courier/presentation/pages/courier_home_page.dart';
import '../../../features/courier/presentation/pages/courier_jobs_page.dart';
import '../../../features/patient/domain/repositories/patient_care_repository.dart';
import '../../../features/patient/domain/repositories/patient_orders_repository.dart';
import '../../../features/patient/presentation/pages/patient_care_page.dart';
import '../../../features/patient/presentation/pages/patient_home_page.dart';
import '../../../features/patient/presentation/pages/patient_orders_page.dart';
import '../../../features/patient/presentation/pages/patient_profile_page.dart';
import '../../../core/config/app_flags.dart';
import '../../../features/pharmacist/data/repositories/api_pharmacist_inventory_repository.dart';
import '../../../features/pharmacist/data/repositories/mock_pharmacist_repositories.dart';
import '../../../features/pharmacist/data/repositories/pharmacist_orders_repository_impl.dart';
import '../../../features/pharmacist/data/repositories/pharmacist_stats_repository_impl.dart';
import '../../../features/pharmacist/domain/repositories/payout_account_repository.dart';
import '../../../features/pharmacist/domain/repositories/pharmacist_inventory_repository.dart';
import '../../../features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import '../../../features/pharmacist/domain/repositories/pharmacist_stats_repository.dart';
import '../../../features/pharmacist/presentation/pages/pharmacist_insights_page.dart';
import '../../../features/pharmacist/presentation/pages/pharmacist_inventory_page.dart';
import '../../../features/pharmacist/presentation/pages/pharmacist_home_page.dart';
import '../../../features/pharmacist/presentation/pages/pharmacist_orders_page.dart';
import '../../../features/shop/presentation/controllers/cart_controller.dart';
import '../../../features/shop/presentation/shop_dependencies.dart';
import '../../router/role_home_page.dart';
import '../../router/role_profile_page.dart';
import '../widgets/osbront_bottom_nav.dart';
import 'authenticated_section_page.dart';

class AuthenticatedShell extends StatefulWidget {
  const AuthenticatedShell({
    required this.user,
    required this.onLogout,
    this.patientOrdersRepository,
    this.patientCareRepository,
    this.pharmacistOrdersRepository,
    this.pharmacistStatsRepository,
    this.pharmacistInventoryRepository,
    this.payoutAccountRepository,
    this.courierStatsRepository,
    this.courierJobsRepository,
    this.courierBalanceRepository,
    this.shopDependencies,
    this.adminVerificationPage,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final PatientOrdersRepository? patientOrdersRepository;
  final PatientCareRepository? patientCareRepository;
  final PharmacistOrdersRepository? pharmacistOrdersRepository;
  final PharmacistStatsRepository? pharmacistStatsRepository;
  final PharmacistInventoryRepository? pharmacistInventoryRepository;
  final PayoutAccountRepository? payoutAccountRepository;
  final CourierStatsRepository? courierStatsRepository;
  final CourierJobsRepository? courierJobsRepository;
  final CourierBalanceRepository? courierBalanceRepository;
  final ShopDependencies? shopDependencies;
  final Widget? adminVerificationPage;

  @override
  State<AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends State<AuthenticatedShell> {
  int _currentIndex = 0;

  /// One cart for the whole session, so it survives changing tabs.
  late final CartController _cart = CartController();
  late final ShopDependencies _shop =
      widget.shopDependencies ?? ShopDependencies();

  /// Shared by the pharmacist's pages and the "needs you" badge.
  late final PharmacistOrdersRepository _pharmacistOrders =
      widget.pharmacistOrdersRepository ??
      PharmacistOrdersRepositoryImpl(ApiClient());

  /// Orders waiting on a pharmacist, for the badge on the Orders tab. A failed
  /// check just shows no badge; it never shows a wrong number.
  LivePoller<int>? _needsYou;

  @override
  void initState() {
    super.initState();
    if (widget.user.role == UserRole.pharmacist) {
      _needsYou = LivePoller<int>(
        fetch: () async => PharmacistOrdersPage.needsYouCount(
          await _pharmacistOrders.getOrders(),
        ),
        interval: const Duration(seconds: 20),
      )..start();
    }
  }

  @override
  void dispose() {
    _needsYou?.dispose();
    _cart.dispose();
    super.dispose();
  }

  // Created on first use, so only pharmacists build them.
  late final PharmacistStatsRepository _pharmacistStats =
      widget.pharmacistStatsRepository ??
      PharmacistStatsRepositoryImpl(ApiClient());

  late final PharmacistInventoryRepository _pharmacistInventory =
      widget.pharmacistInventoryRepository ??
      (AppFlags.mocks
          ? MockPharmacistInventoryRepository()
          : ApiPharmacistInventoryRepository(ApiClient()));

  // Created on first use, so only couriers build them.
  late final CourierBalanceRepository _courierBalance =
      widget.courierBalanceRepository ??
      CourierBalanceRepositoryImpl(ApiClient());

  late final CourierStatsRepository _courierStats =
      widget.courierStatsRepository ?? CourierStatsRepositoryImpl(ApiClient());

  /// Real builds use the live job board. Demo builds can opt in to sample
  /// jobs with `--dart-define=OSBRONT_MOCK_JOBS=true`.
  late final CourierJobsRepository _courierJobs = widget.courierJobsRepository ??
      (const bool.fromEnvironment('OSBRONT_MOCK_JOBS')
          ? MockCourierJobsRepository()
          : CourierJobsRepositoryImpl(ApiClient()));

  void _openTab(int index) => setState(() => _currentIndex = index);

  List<OsbrontNavItem> get _items => switch (widget.user.role) {
        UserRole.patient => const [
            OsbrontNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
            OsbrontNavItem(icon: Icons.receipt_long_outlined, selectedIcon: Icons.receipt_long_rounded, label: 'Orders'),
            OsbrontNavItem(icon: Icons.favorite_border_rounded, selectedIcon: Icons.favorite_rounded, label: 'Care'),
            OsbrontNavItem(icon: Icons.person_outline, selectedIcon: Icons.person_rounded, label: 'Profile'),
          ],
        UserRole.pharmacist => [
            const OsbrontNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
            OsbrontNavItem(
              icon: Icons.receipt_long_outlined,
              selectedIcon: Icons.receipt_long_rounded,
              label: 'Orders',
              badge: _needsYou?.data,
            ),
            const OsbrontNavItem(icon: Icons.inventory_2_outlined, selectedIcon: Icons.inventory_2_rounded, label: 'Inventory'),
            const OsbrontNavItem(icon: Icons.insights_rounded, label: 'Insights'),
            const OsbrontNavItem(icon: Icons.person_outline, selectedIcon: Icons.person_rounded, label: 'Profile'),
          ],
        UserRole.courier => const [
            OsbrontNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
            OsbrontNavItem(icon: Icons.local_shipping_outlined, selectedIcon: Icons.local_shipping_rounded, label: 'Deliveries'),
            OsbrontNavItem(icon: Icons.account_balance_wallet_outlined, selectedIcon: Icons.account_balance_wallet_rounded, label: 'Earnings'),
            OsbrontNavItem(icon: Icons.person_outline, selectedIcon: Icons.person_rounded, label: 'Profile'),
          ],
        UserRole.admin => const [
            OsbrontNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
            OsbrontNavItem(icon: Icons.people_outline, selectedIcon: Icons.people_rounded, label: 'Users'),
            OsbrontNavItem(icon: Icons.local_pharmacy_outlined, selectedIcon: Icons.local_pharmacy_rounded, label: 'Pharmacies'),
            OsbrontNavItem(icon: Icons.person_outline, selectedIcon: Icons.person_rounded, label: 'Profile'),
          ],
      };

  List<Widget> get _pages => switch (widget.user.role) {
        UserRole.patient => [
            PatientHomePage(
              user: widget.user,
              onLogout: widget.onLogout,
              shopDependencies: _shop,
              cart: _cart,
              ordersRepository: widget.patientOrdersRepository,
              onOpenTab: _openTab,
            ),
            PatientOrdersPage(repository: widget.patientOrdersRepository),
            PatientCarePage(repository: widget.patientCareRepository),
            PatientProfilePage(
              user: widget.user,
              onLogout: widget.onLogout,
              onBack: () => _openTab(0),
            ),
          ],
        UserRole.pharmacist => [
            PharmacistHomePage(
              user: widget.user,
              onLogout: widget.onLogout,
              ordersRepository: _pharmacistOrders,
            ),
            PharmacistOrdersPage(repository: _pharmacistOrders),
            PharmacistInventoryPage(
              repository: _pharmacistInventory,
              showAppBar: false,
            ),
            PharmacistInsightsPage(
              repository: _pharmacistStats,
              showAppBar: false,
            ),
            RoleProfilePage(
              user: widget.user,
              onLogout: widget.onLogout,
              payoutAccountRepository: widget.payoutAccountRepository,
              onBack: () => _openTab(0),
            ),
          ],
        UserRole.courier => [
            CourierHomePage(
              user: widget.user,
              statsRepository: _courierStats,
              onOpenTab: _openTab,
            ),
            CourierJobsPage(repository: _courierJobs),
            CourierEarningsPage(
              repository: _courierStats,
              balanceRepository: _courierBalance,
            ),
            RoleProfilePage(
              user: widget.user,
              onLogout: widget.onLogout,
              onBack: () => _openTab(0),
            ),
          ],
        UserRole.admin => [
            RoleHomePage(
              user: widget.user,
              onLogout: widget.onLogout,
              title: 'Admin Console',
              route: '/admin',
              onOpenTab: _openTab,
            ),
            widget.adminVerificationPage ?? const AdminVerificationPage(),
            const AuthenticatedSectionPage(
              title: 'Pharmacies',
              subtitle: 'Pharmacy administration will appear here.',
              icon: Icons.local_pharmacy_outlined,
            ),
            RoleProfilePage(
              user: widget.user,
              onLogout: widget.onLogout,
              onBack: () => _openTab(0),
            ),
          ],
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AuthenticatedShellScope(
          child: IndexedStack(index: _currentIndex, children: _pages),
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: _needsYou ?? Listenable.merge(const <Listenable>[]),
          builder: (context, _) => OsbrontBottomNav(
            items: _items,
            currentIndex: _currentIndex,
            onSelected: _openTab,
          ),
        ),
      );
}
