import 'package:flutter/material.dart';

import '../../../auth/domain/entities/authenticated_user.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../../../auth/presentation/pages/signup_page.dart';

/// Explains why authentication is required before an account-bound action.
class AuthenticationRequiredDialog extends StatelessWidget {
  const AuthenticationRequiredDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const AuthenticationRequiredDialog(),
    );
  }

  void _openSignIn(BuildContext context) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const LoginRolePage()),
    );
  }

  void _openCreateAccount(BuildContext context) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SignupPage(role: UserRole.patient),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create an account to continue'),
      content: const Text(
        'Your account helps us keep your order, prescription, payment, and delivery information connected securely.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Continue browsing'),
        ),
        OutlinedButton(
          onPressed: () => _openSignIn(context),
          child: const Text('Sign in'),
        ),
        FilledButton(
          onPressed: () => _openCreateAccount(context),
          child: const Text('Create account'),
        ),
      ],
    );
  }
}
