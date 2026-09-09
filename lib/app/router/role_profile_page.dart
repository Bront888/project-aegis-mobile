import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import '../presentation/widgets/osbront_bottom_nav.dart';

class RoleProfilePage extends StatelessWidget {
  const RoleProfilePage({required this.user, required this.onLogout, super.key});

  final AuthenticatedUser user;
  final VoidCallback onLogout;

  String get roleLabel {
    switch (user.role) {
      case UserRole.patient:
        return 'Patient';
      case UserRole.pharmacist:
        return 'Pharmacist';
      case UserRole.courier:
        return 'Courier';
      case UserRole.admin:
        return 'Administrator';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Profile'),
        actions: [
          TextButton(onPressed: () {}, child: const Text('Edit profile')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: colors.primary.withValues(alpha: 0.10),
                child: Icon(Icons.person_outline, size: 32, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.fullName, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(roleLabel, style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.surface,
                  colors.primary.withValues(alpha: 0.13),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.role == UserRole.admin ? 'Platform overview' : 'Account overview',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _Metric(title: 'Account ID', value: user.id.toString())),
                    const SizedBox(width: 10),
                    Expanded(child: _Metric(title: 'Status', value: 'Active')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _ProfileListCard(
            children: [
              _ProfileAction(icon: Icons.person_outline, title: 'Account details'),
              _ProfileAction(icon: Icons.settings_outlined, title: 'Settings'),
              _ProfileAction(icon: Icons.help_outline_rounded, title: 'Support'),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: onLogout,
            child: const Text('Log out'),
          ),
        ],
      ),
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: 4,
        onSelected: (_) {},
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
          OsbrontNavItem(icon: Icons.inventory_2_outlined, label: 'Workspace'),
          OsbrontNavItem(icon: Icons.bar_chart_outlined, label: 'Reports'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: 5),
          Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ProfileListCard extends StatelessWidget {
  const _ProfileListCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(children: children),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}
