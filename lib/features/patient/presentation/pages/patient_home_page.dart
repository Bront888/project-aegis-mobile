import 'package:flutter/material.dart';

import '../../../auth/domain/entities/authenticated_user.dart';
import 'medicine_search_page.dart';
import 'patient_care_page.dart';
import 'patient_orders_page.dart';
import 'patient_profile_page.dart';

class PatientHomePage extends StatelessWidget {
  const PatientHomePage({required this.user, required this.onLogout, super.key});

  final AuthenticatedUser user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OSBRONT'),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PatientProfilePage(user: user),
                ),
              );
            },
            tooltip: 'My profile',
            icon: const Icon(Icons.person_outline),
          ),
          IconButton(
            onPressed: onLogout,
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good to see you, ${user.fullName.split(' ').first}.',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Healthcare, within reach.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 32),
              _PatientActionCard(
                icon: Icons.medication_outlined,
                title: 'Find medicine',
                subtitle: 'Search for medicines and start an order.',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MedicineSearchPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _PatientActionCard(
                icon: Icons.receipt_long_outlined,
                title: 'My orders',
                subtitle: 'View your orders and their current status.',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PatientOrdersPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              _PatientActionCard(
                icon: Icons.health_and_safety_outlined,
                title: 'Care & follow-up',
                subtitle: 'Keep track of your healthcare journey.',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PatientCarePage(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PatientActionCard extends StatelessWidget {
  const _PatientActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              children: [
                Icon(icon, size: 28),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(subtitle),
                    ],
                  ),
                ),
                if (onTap != null) const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
