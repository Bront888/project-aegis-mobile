import 'package:flutter/material.dart';

import '../../../features/admin/presentation/pages/admin_verification_page.dart';
import '../../../core/network/api_client.dart';
import '../../../features/auth/domain/entities/authenticated_user.dart';
import '../../../features/courier/data/repositories/courier_stats_repository_impl.dart';
import '../../../features/courier/data/repositories/mock_courier_jobs_repository.dart';
import '../../../features/courier/data/repositories/unconnected_courier_jobs_repository.dart';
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
import '../../../features/pharmacist/data/repositories/mock_pharmacist_repositories.dart';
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

  @override
  void dispose() {
    _cart.dispose();
    super.dispose();
  }

  // Created on first use, so only pharmacists build them.
  late final PharmacistStatsRepository _pharmacistStats =
      widget.pharmacistStatsRepository ??
      PharmacistStatsRepositoryImpl(ApiClient());

  late final PharmacistInventoryRepository _pharmacistInventory =
      widget.pharmacistInventoryRepository ??
      MockPharmacistInventoryRepository();

  // Created on first use, so only couriers build them.
  late final CourierStatsRepository _courierStats =
      widget.courierStatsRepository ?? CourierStatsRepositoryImpl(ApiClient());

  /// Real builds show an honest "not connected yet" board until the job
  /// endpoints are in the API contract. Demo builds can opt in to sample jobs
  /// with `--dart-define=OSBRONT_MOCK_JOBS=true`.
  late final CourierJobsRepository _courierJobs = widget.courierJobsRepository ??
      (const bool.fromEnvironment('OSBRONT_MOCK_JOBS')
          ? MockCourierJobsRepository()
          : const UnconnectedCourierJobsRepository());

  void _openTab(int index) => setState(() => _currentIndex = index);

  List<OsbrontNavItem> get _items => switch (widget.user.role) {
        UserRole.patient => const [
            OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
            OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
            OsbrontNavItem(icon: Icons.favorite_border_rounded, label: 'Care'),
            OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
          ],
        UserRole.pharmacist => const [
            OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
            OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
            OsbrontNavItem(icon: Icons.inventory_2_outlined, label: 'Inventory'),
            OsbrontNavItem(icon: Icons.insights_rounded, label: 'Insights'),
            OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
          ],
        UserRole.courier => const [
            OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
            OsbrontNavItem(icon: Icons.local_shipping_outlined, label: 'Deliveries'),
            OsbrontNavItem(icon: Icons.account_balance_wallet_outlined, label: 'Earnings'),
            OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
          ],
        UserRole.admin => const [
            OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
            OsbrontNavItem(icon: Icons.people_outline, label: 'Users'),
            OsbrontNavItem(icon: Icons.local_pharmacy_outlined, label: 'Pharmacies'),
            OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
          ],
      };

  List<Widget> get _pages => switch (widget.user.role) {
        UserRole.patient => [
            PatientHomePage(
              user: widget.user,
              onLogout: widget.onLogout,
              shopDependencies: _shop,
              cart: _cart,
            ),
            PatientOrdersPage(repository: widget.patientOrdersRepository),
            PatientCarePage(repository: widget.patientCareRepository),
            PatientProfilePage(user: widget.user, onLogout: widget.onLogout),
          ],
        UserRole.pharmacist => [
            PharmacistHomePage(
              user: widget.user,
              onLogout: widget.onLogout,
              ordersRepository: widget.pharmacistOrdersRepository,
            ),
            PharmacistOrdersPage(repository: widget.pharmacistOrdersRepository),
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
            ),
          ],
        UserRole.courier => [
            CourierHomePage(
              user: widget.user,
              statsRepository: _courierStats,
              onOpenTab: _openTab,
            ),
            CourierJobsPage(repository: _courierJobs),
            CourierEarningsPage(repository: _courierStats),
            RoleProfilePage(user: widget.user, onLogout: widget.onLogout),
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
            RoleProfilePage(user: widget.user, onLogout: widget.onLogout),
          ],
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: AuthenticatedShellScope(
          child: IndexedStack(index: _currentIndex, children: _pages),
        ),
        bottomNavigationBar: OsbrontBottomNav(
          items: _items,
          currentIndex: _currentIndex,
          onSelected: _openTab,
        ),
      );
}