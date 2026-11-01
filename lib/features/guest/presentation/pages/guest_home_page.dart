import 'package:flutter/material.dart';

import '../../../../app/auth_gate.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../widgets/authentication_required_dialog.dart';

class GuestHomePage extends StatelessWidget {
  const GuestHomePage({super.key});

  void _openSignIn(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const LoginRolePage()));
  }

  void _startOrder(BuildContext context) {
    AuthenticationRequiredDialog.show(
      context,
      onAuthenticated: () {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => AuthGate()),
          (route) => false,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('OSBRONT'),
        actions: [
          TextButton(
            onPressed: () => _openSignIn(context),
            child: const Text('Sign in'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 36, 28, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.health_and_safety_outlined,
                        size: 34,
                        color: AppTheme.osbrontBlue,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Explore OSBRONT',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'You are browsing as a guest. Public medicine and pharmacy discovery will be available here without requiring an account.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.55,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  const _GuestFeature(
                    icon: Icons.search_outlined,
                    title: 'Search medicines',
                    description:
                        'Explore publicly available medicine information.',
                  ),
                  const SizedBox(height: 10),
                  const _GuestFeature(
                    icon: Icons.local_pharmacy_outlined,
                    title: 'Explore pharmacies',
                    description:
                        'Discover pharmacies available through OSBRONT.',
                  ),
                  const SizedBox(height: 10),
                  const _GuestFeature(
                    icon: Icons.info_outline,
                    title: 'Learn about OSBRONT',
                    description:
                        'Understand how OSBRONT connects healthcare within reach.',
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: () => _startOrder(context),
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('Order medicines'),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'When you are ready to order, we\'ll ask you to create an account so we can keep your order and delivery details connected.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuestFeature extends StatelessWidget {
  const _GuestFeature({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.osbrontBlue),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.4,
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
