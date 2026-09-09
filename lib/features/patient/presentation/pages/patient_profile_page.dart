import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../auth/domain/entities/authenticated_user.dart';

class PatientProfilePage extends StatelessWidget {
  const PatientProfilePage({
    required this.user,
    this.onLogout,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback? onLogout;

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
          TextButton(onPressed: () {}, child: const Text('Edit')),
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
                child: Icon(
                  Icons.person_outline,
                  size: 32,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Patient',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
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
                  'Health overview',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(child: _Metric(title: 'Orders', value: '—')),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: _Metric(title: 'Reminders', value: '—'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: const [
                _ProfileAction(
                  icon: Icons.receipt_long_outlined,
                  title: 'My orders',
                ),
                _ProfileAction(
                  icon: Icons.science_outlined,
                  title: 'My lab tests',
                ),
                _ProfileAction(
                  icon: Icons.medical_services_outlined,
                  title: 'My consultation',
                ),
                _ProfileAction(
                  icon: Icons.payments_outlined,
                  title: 'Payment history',
                ),
                _ProfileAction(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                ),
              ],
            ),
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
          OsbrontNavItem(
            icon: Icons.local_pharmacy_outlined,
            label: 'Pharmacy',
          ),
          OsbrontNavItem(
            icon: Icons.calendar_month_outlined,
            label: 'Appointments',
          ),
          OsbrontNavItem(icon: Icons.assignment_outlined, label: 'Lab Reports'),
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
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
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
