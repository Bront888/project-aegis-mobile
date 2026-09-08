import 'package:flutter/material.dart';

import '../../../auth/domain/entities/authenticated_user.dart';

class PatientProfilePage extends StatelessWidget {
  const PatientProfilePage({required this.user, super.key});

  final AuthenticatedUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          children: [
            Center(
              child: CircleAvatar(
                radius: 42,
                backgroundColor: colorScheme.primary.withValues(alpha: 0.10),
                child: Icon(
                  Icons.person_outline,
                  size: 42,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              user.fullName,
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Patient account',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            _ProfileSection(
              title: 'Personal details',
              children: [
                _ProfileRow(
                  icon: Icons.person_outline,
                  label: 'Full name',
                  value: user.fullName,
                ),
                _ProfileRow(
                  icon: Icons.email_outlined,
                  label: 'Email address',
                  value: user.email,
                ),
                _ProfileRow(
                  icon: Icons.phone_outlined,
                  label: 'Phone number',
                  value: user.phoneNumber,
                ),
              ],
            ),
            const SizedBox(height: 20),
            _ProfileSection(
              title: 'Account',
              children: [
                _ProfileRow(
                  icon: Icons.badge_outlined,
                  label: 'Account ID',
                  value: user.id.toString(),
                ),
                _ProfileRow(
                  icon: Icons.verified_user_outlined,
                  label: 'Role',
                  value: 'Patient',
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Profile editing will be enabled when the patient profile API is available.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 21, color: colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
