import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../auth/presentation/pages/login_role_page.dart';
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

  /// "Get started" leads to the role choice (Figma 05), then to sign in or
  /// create an account for that role. Session-expired also lands there.
  void _getStarted() => _openSignIn();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Figma "02 Welcome" (approved 16 Nov, revised: one Get started button).
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OsbrontHeroHeader(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 44),
                    bottomRadius: 32,
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          const SizedBox(height: 40),
                          OsbrontEntrance(
                            child: Container(
                              width: 112,
                              height: 112,
                              padding: const EdgeInsets.all(14),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Image.asset(
                                'assets/branding/osbront_mark.png',
                                fit: BoxFit.contain,
                                semanticLabel: 'OSBRONT logo',
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          OsbrontEntrance(
                            delay: const Duration(milliseconds: 100),
                            child: Text(
                              'OSBRONT',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 3,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 6),
                          OsbrontEntrance(
                            delay: const Duration(milliseconds: 160),
                            child: Text(
                              'Every life within reach',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        32,
                        24,
                        28 + MediaQuery.paddingOf(context).bottom,
                      ),
                      child: OsbrontEntrance(
                        delay: const Duration(milliseconds: 220),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Your healthcare, within reach',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: AppTheme.deepNavy,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Find medicines, compare pharmacies and get them '
                              'delivered fast.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                            const Spacer(),
                            const SizedBox(height: 32),
                            SizedBox(
                              height: 52,
                              child: FilledButton(
                                onPressed: _getStarted,
                                child: const Text('Get started'),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextButton(
                              onPressed: _continueAsGuest,
                              child: const Text('Continue as guest'),
                            ),
                          ],
                        ),
                      ),
                    ),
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
