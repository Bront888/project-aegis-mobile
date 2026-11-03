import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
import '../../../auth/presentation/pages/signup_page.dart';
import 'guest_home_page.dart';

class GuestEntryPage extends StatefulWidget {
  const GuestEntryPage({
    super.key,
    this.onAuthenticated,
    this.sessionExpired = false,
  });

  final VoidCallback? onAuthenticated;

  /// True when the person was signed out because their session expired. The
  /// page then explains why and opens sign-in straight away.
  final bool sessionExpired;

  @override
  State<GuestEntryPage> createState() => _GuestEntryPageState();
}

class _GuestEntryPageState extends State<GuestEntryPage> {
  @override
  void initState() {
    super.initState();
    if (widget.sessionExpired) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your session expired. Please sign in again.'),
          ),
        );
        _openSignIn();
      });
    }
  }

  void _openPatientSignup() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SignupPage(
          role: UserRole.patient,
          onAuthenticated: widget.onAuthenticated,
        ),
      ),
    );
  }

  void _openSignIn() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LoginRolePage(onAuthenticated: widget.onAuthenticated),
      ),
    );
  }

  void _continueAsGuest() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const GuestHomePage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OsbrontHeroHeader(
              padding: const EdgeInsets.fromLTRB(28, 16, 28, 32),
              bottomRadius: 40,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    OsbrontEntrance(
                      child: Container(
                        width: 88,
                        height: 88,
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Image.asset(
                          'assets/branding/osbront_main_logo.png',
                          fit: BoxFit.contain,
                          semanticLabel: 'OSBRONT logo',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    OsbrontEntrance(
                      delay: const Duration(milliseconds: 100),
                      child: Text(
                        'OSBRONT',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OsbrontEntrance(
                      delay: const Duration(milliseconds: 180),
                      child: Text(
                        'Every Life Within Reach.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
                  child: OsbrontEntrance(
                    delay: const Duration(milliseconds: 240),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Your healthcare, within reach.',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Find medicines, explore pharmacies, and get started with OSBRONT. Create an account to make an order.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            height: 1.55,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _continueAsGuest,
                          child: const Text('Continue as Guest'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton(
                          onPressed: _openSignIn,
                          child: const Text('Sign in'),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: _openPatientSignup,
                          child: const Text('Create an account'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
