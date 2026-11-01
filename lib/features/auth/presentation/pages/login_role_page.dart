import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/entities/authenticated_user.dart';
import 'login_page.dart';

class LoginRolePage extends StatelessWidget {
  const LoginRolePage({super.key, this.onAuthenticated});

  final VoidCallback? onAuthenticated;

  void _openLogin(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoginPage(
          role: role,
          onAuthenticated: onAuthenticated,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 40, 28, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'OSBRONT',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: AppTheme.osbrontBlue,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Every Life Within Reach.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 64),
                  Text(
                    'Sign in as',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose the account type you use with OSBRONT.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  _RoleButton(
                    label: 'Patient',
                    icon: Icons.person_outline,
                    onPressed: () => _openLogin(context, UserRole.patient),
                  ),
                  const SizedBox(height: 12),
                  _RoleButton(
                    label: 'Pharmacist',
                    icon: Icons.local_pharmacy_outlined,
                    onPressed: () => _openLogin(context, UserRole.pharmacist),
                  ),
                  const SizedBox(height: 12),
                  _RoleButton(
                    label: 'Courier',
                    icon: Icons.delivery_dining_outlined,
                    onPressed: () => _openLogin(context, UserRole.courier),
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

class _RoleButton extends StatelessWidget {
  const _RoleButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 58,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          side: BorderSide(color: colorScheme.outline),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.osbrontBlue),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward, color: AppTheme.osbrontBlue),
          ],
        ),
      ),
    );
  }
}
