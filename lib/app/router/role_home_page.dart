import 'package:flutter/material.dart';

import '../presentation/widgets/osbront_bottom_nav.dart';
import '../presentation/widgets/osbront_brand_header.dart';
import '../../features/auth/domain/entities/authenticated_user.dart';
import '../../features/patient/presentation/pages/patient_orders_page.dart';
import '../../features/patient/presentation/pages/patient_profile_page.dart';

class RoleHomePage extends StatefulWidget {
  const RoleHomePage({
    required this.user,
    required this.onLogout,
    required this.title,
    required this.route,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final String title;
  final String route;

  @override
  State<RoleHomePage> createState() => _RoleHomePageState();
}

class _RoleHomePageState extends State<RoleHomePage> {
  int _currentIndex = 0;

  String get _roleName {
    switch (widget.user.role) {
      case UserRole.pharmacist:
        return 'Pharmacist';
      case UserRole.courier:
        return 'Courier';
      case UserRole.admin:
        return 'Admin';
      case UserRole.patient:
        return 'Patient';
    }
  }

  List<OsbrontNavItem> get _navItems {
    switch (widget.user.role) {
      case UserRole.pharmacist:
        return const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
          OsbrontNavItem(icon: Icons.inventory_2_outlined, label: 'Inventory'),
          OsbrontNavItem(icon: Icons.bar_chart_outlined, label: 'Reports'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ];
      case UserRole.courier:
        return const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.local_shipping_outlined, label: 'Deliveries'),
          OsbrontNavItem(icon: Icons.account_balance_wallet_outlined, label: 'Earnings'),
          OsbrontNavItem(icon: Icons.support_agent_outlined, label: 'Support'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ];
      case UserRole.admin:
        return const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.people_outline, label: 'Users'),
          OsbrontNavItem(icon: Icons.local_pharmacy_outlined, label: 'Pharmacies'),
          OsbrontNavItem(icon: Icons.bar_chart_outlined, label: 'Reports'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ];
      case UserRole.patient:
        return const [];
    }
  }

  void _selectNavigation(int index) {
    if (index == _navItems.length - 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PatientProfilePage(user: widget.user),
        ),
      );
      return;
    }
    setState(() => _currentIndex = index);
  }

  List<_ActionData> get _actions {
    switch (widget.user.role) {
      case UserRole.pharmacist:
        return const [
          _ActionData(Icons.inventory_2_outlined, 'Manage orders'),
          _ActionData(Icons.medication_outlined, 'Update inventory'),
          _ActionData(Icons.people_outline, 'View customers'),
          _ActionData(Icons.storefront_outlined, 'Pharmacy profile'),
        ];
      case UserRole.courier:
        return const [
          _ActionData(Icons.local_shipping_outlined, 'My deliveries'),
          _ActionData(Icons.qr_code_scanner_outlined, 'Scan package'),
          _ActionData(Icons.account_balance_wallet_outlined, 'Earnings'),
          _ActionData(Icons.support_agent_outlined, 'Support'),
        ];
      case UserRole.admin:
        return const [
          _ActionData(Icons.people_outline, 'Manage users'),
          _ActionData(Icons.local_pharmacy_outlined, 'Manage pharmacies'),
          _ActionData(Icons.inventory_2_outlined, 'View orders'),
          _ActionData(Icons.bar_chart_outlined, 'Platform reports'),
        ];
      case UserRole.patient:
        return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstName = widget.user.fullName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.surface,
                      colors.primary.withValues(alpha: 0.16),
                      colors.primary.withValues(alpha: 0.82),
                    ],
                    stops: const [0, 0.38, 1],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const OsbrontBrandHeader(),
                        const Spacer(),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.notifications_none_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: colors.surface,
                          child: Icon(Icons.person, color: colors.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Welcome $firstName',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _roleName,
                      style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () {},
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white, width: 1.5),
                            ),
                            child: Text(
                              widget.user.role == UserRole.courier
                                  ? 'View deliveries'
                                  : widget.user.role == UserRole.admin
                                      ? 'View reports'
                                      : 'View orders',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PatientProfilePage(user: widget.user),
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.surface,
                              foregroundColor: colors.primary,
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
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        const Expanded(child: Text('Your OSBRONT workspace')),
                        Icon(Icons.arrow_forward_rounded, size: 20, color: colors.primary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Quick Actions',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _ActionCard(data: _actions[0])),
                      const SizedBox(width: 12),
                      Expanded(child: _ActionCard(data: _actions[1])),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _ActionCard(data: _actions[2])),
                      const SizedBox(width: 12),
                      Expanded(child: _ActionCard(data: _actions[3])),
                    ],
                  ),
                  const SizedBox(height: 24),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: Text(widget.route),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: _currentIndex,
        onSelected: _selectNavigation,
        items: _navItems,
      ),
    );
  }
}

class _ActionData {
  const _ActionData(this.icon, this.title);

  final IconData icon;
  final String title;
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.data});

  final _ActionData data;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 132,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(data.icon, color: colors.primary, size: 28),
            ),
            const SizedBox(height: 12),
            Text(data.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
