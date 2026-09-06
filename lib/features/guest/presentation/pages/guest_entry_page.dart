import 'package:flutter/material.dart';

import '../../../auth/domain/entities/authenticated_user.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../../../auth/presentation/pages/signup_page.dart';
import '../../../../app/theme/app_theme.dart';
import 'guest_home_page.dart';

class GuestEntryPage extends StatelessWidget {
  const GuestEntryPage({super.key});

  void _openPatientSignup(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SignupPage(role: UserRole.patient),
      ),
    );
  }

  void _openSignIn(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginRolePage()),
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
    final foreground = theme.colorScheme.onSurface;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 48, 28, 40),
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
                  const SizedBox(height: 10),
                  Text(
                    'Every Life Within Reach.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 72),
                  Text(
                    'Your healthcare, within reach.',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Find medicines, explore pharmacies, and get started with OSBRONT. You can create an account when you\'re ready to place an order.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),
                  FilledButton(
                    onPressed: () => _continueAsGuest(context),
                    child: const Text('Continue as Guest'),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: () => _openSignIn(context),
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 14),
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
