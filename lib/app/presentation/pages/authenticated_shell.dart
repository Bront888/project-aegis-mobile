import 'package:flutter/material.dart';

import '../../../features/admin/presentation/pages/admin_verification_page.dart';
import '../../../features/auth/domain/entities/authenticated_user.dart';
import '../../../features/courier/domain/repositories/courier_deliveries_repository.dart';
import '../../../features/courier/domain/repositories/courier_profile_repository.dart';
import '../../../features/courier/domain/repositories/courier_earnings_repository.dart';
import '../../../features/courier/presentation/pages/courier_earnings_page.dart';
import '../../../features/courier/presentation/pages/courier_deliveries_page.dart';
import '../../../features/courier/presentation/pages/courier_home_page.dart';
import '../../../features/courier/presentation/pages/courier_profile_page.dart';
import '../../../features/courier/presentation/pages/courier_support_page.dart';
import '../../../features/patient/domain/repositories/patient_care_repository.dart';
import '../../../features/patient/domain/repositories/patient_orders_repository.dart';
import '../../../features/patient/presentation/pages/patient_care_page.dart';
import '../../../features/patient/presentation/pages/patient_home_page.dart';
import '../../../features/patient/presentation/pages/patient_orders_page.dart';
import '../../../features/patient/presentation/pages/patient_profile_page.dart';
import '../../../features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import '../../../features/pharmacist/presentation/pages/pharmacist_home_page.dart';
import '../../../features/pharmacist/presentation/pages/pharmacist_orders_page.dart';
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
    this.courierDeliveriesRepository,
    this.courierProfileRepository,
    this.courierEarningsRepository,
    this.adminVerificationPage,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final PatientOrdersRepository? patientOrdersRepository;
  final PatientCareRepository? patientCareRepository;
  final PharmacistOrdersRepository? pharmacistOrdersRepository;
  final CourierDeliveriesRepository? courierDeliveriesRepository;
  final CourierProfileRepository? courierProfileRepository;
  final CourierEarningsRepository? courierEarningsRepository;
  final Widget? adminVerificationPage;

  @override
  State<AuthenticatedShell> createState() => _AuthenticatedShellState();
}

class _AuthenticatedShellState extends State<AuthenticatedShell> {
  int _currentIndex = 0;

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
            PatientHomePage(user: widget.user, onLogout: widget.onLogout),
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
            const AuthenticatedSectionPage(
              title: 'Inventory',
              subtitle: 'Inventory management is not connected yet.',
              icon: Icons.inventory_2_outlined,
            ),
            RoleProfilePage(user: widget.user, onLogout: widget.onLogout),
          ],
        UserRole.courier => [
            CourierHomePage(
              userName: widget.user.fullName,
              repository: widget.courierDeliveriesRepository,
              onOpenSupport: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const CourierSupportPage()),
              ),
            ),
            CourierDeliveriesPage(repository: widget.courierDeliveriesRepository),
            CourierEarningsPage(repository: widget.courierEarningsRepository),
            CourierProfilePage(
              onLogout: widget.onLogout,
              repository: widget.courierProfileRepository,
            ),
          ],
        UserRole.admin => [
            RoleHomePage(
              user: widget.user,
              onLogout: widget.onLogout,
              title: 'Admin Console',
              route: '/admin',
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
          onSelected: (index) => setState(() => _currentIndex = index),
        ),
      );
}