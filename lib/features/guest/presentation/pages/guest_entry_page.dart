import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../../../auth/presentation/pages/signup_page.dart';
import 'guest_home_page.dart';

class GuestEntryPage extends StatelessWidget {
  const GuestEntryPage({super.key, this.onAuthenticated});

  final VoidCallback? onAuthenticated;

  void _openPatientSignup(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SignupPage(
          role: UserRole.patient,
          onAuthenticated: onAuthenticated,
        ),
      ),
    );
  }

  void _openSignIn(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoginRolePage(onAuthenticated: onAuthenticated),
      ),
    );
  }

  void _continueAsGuest(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const GuestHomePage()),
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
                  const SizedBox(height: 52),
                  Center(
                    child: Image.asset(
                      'assets/branding/osbront_main_logo.png',
                      width: 96,
                      height: 84,
                      fit: BoxFit.contain,
                      semanticLabel: 'OSBRONT logo',
                    ),
                  ),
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
                  const SizedBox(height: 28),
                  Text(
                    'Your healthcare, within reach.',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Find medicines, explore pharmacies, and get started with OSBRONT. Create an account to make an order.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.55,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  FilledButton(
                    onPressed: () => _continueAsGuest(context),
                    child: const Text('Continue as Guest'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => _openSignIn(context),
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _openPatientSignup(context),
                    child: const Text('Create an account'),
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
