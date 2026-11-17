import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_hero_header.dart';
import '../../../../app/theme/app_theme.dart';
import '../../domain/entities/authenticated_user.dart';
import 'role_intro_page.dart';

/// "Continue as": the person picks Patient, Pharmacist or Courier, then sees
/// that role's intro screen with Log in and Create account. Figma "05 Role
/// selection" (approved 16 Nov, heading changed to "Continue as").
class LoginRolePage extends StatelessWidget {
  const LoginRolePage({super.key, this.onAuthenticated});

  final VoidCallback? onAuthenticated;

  void _open(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RoleIntroPage(role: role, onAuthenticated: onAuthenticated),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OsbrontHeroHeader(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              bottomRadius: 32,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Navigator.of(context).canPop()
                          ? const BackButton(color: Colors.white)
                          : const SizedBox(height: 48),
                    ),
                    Container(
                      width: 104,
                      height: 104,
                      padding: const EdgeInsets.all(13),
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
                    const SizedBox(height: 12),
                    Text(
                      'OSBRONT',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                32,
                24,
                32 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Continue as',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: AppTheme.deepNavy,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose how you will use OSBRONT.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _RoleCard(
                    label: 'Patient',
                    detail: 'Order medicines and track deliveries',
                    icon: Icons.person_outline_rounded,
                    onTap: () => _open(context, UserRole.patient),
                  ),
                  const SizedBox(height: 12),
                  _RoleCard(
                    label: 'Pharmacist',
                    detail: 'Manage orders, stock and payouts',
                    icon: Icons.local_pharmacy_outlined,
                    onTap: () => _open(context, UserRole.pharmacist),
                  ),
                  const SizedBox(height: 12),
                  _RoleCard(
                    label: 'Courier',
                    detail: 'Deliver orders and earn',
                    icon: Icons.two_wheeler_outlined,
                    onTap: () => _open(context, UserRole.courier),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.detail,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String detail;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppTheme.osbrontBlue),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppTheme.deepNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
