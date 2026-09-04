import 'package:flutter/material.dart';

import '../features/auth/domain/entities/authenticated_user.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/signup_page.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const LoginRolePage(),
    );
  }
}

class LoginRolePage extends StatelessWidget {
  const LoginRolePage({super.key});

  void _openLogin(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LoginPage(role: role)),
    );
  }

  void _openSignup(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SignupPage(role: role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
                  Text('OSBRONT', style: theme.textTheme.headlineMedium?.copyWith(color: AppTheme.osbrontBlue, fontWeight: FontWeight.w800, letterSpacing: 2.4), textAlign: TextAlign.center),
                  const SizedBox(height: 10),
                  Text('Every Life Within Reach.', style: theme.textTheme.bodyLarge?.copyWith(color: isDark ? AppTheme.pureWhite : AppTheme.deepNavy, fontWeight: FontWeight.w500, letterSpacing: 0.2), textAlign: TextAlign.center),
                  const SizedBox(height: 56),
                  Text('Sign in as', style: theme.textTheme.titleLarge?.copyWith(color: isDark ? AppTheme.pureWhite : AppTheme.deepNavy, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  _RoleButton(label: 'Patient', icon: Icons.person_outline, onPressed: () => _openLogin(context, UserRole.patient)),
                  const SizedBox(height: 14),
                  _RoleButton(label: 'Pharmacist', icon: Icons.local_pharmacy_outlined, onPressed: () => _openLogin(context, UserRole.pharmacist)),
                  const SizedBox(height: 14),
                  _RoleButton(label: 'Courier', icon: Icons.delivery_dining_outlined, onPressed: () => _openLogin(context, UserRole.courier)),
                  const SizedBox(height: 36),
                  Text('New to OSBRONT?', style: theme.textTheme.titleMedium?.copyWith(color: isDark ? AppTheme.pureWhite : AppTheme.deepNavy, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                  const SizedBox(height: 14),
                  _SignupButton(label: 'Create Patient account', onPressed: () => _openSignup(context, UserRole.patient)),
                  const SizedBox(height: 10),
                  _SignupButton(label: 'Apply as Pharmacist', onPressed: () => _openSignup(context, UserRole.pharmacist)),
                  const SizedBox(height: 10),
                  _SignupButton(label: 'Apply as Courier', onPressed: () => _openSignup(context, UserRole.courier)),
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
  const _RoleButton({required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_forward, color: AppTheme.osbrontBlue),
        label: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, color: AppTheme.osbrontBlue), const SizedBox(width: 12), Text(label)]),
      ),
    );
  }
}

class _SignupButton extends StatelessWidget {
  const _SignupButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
