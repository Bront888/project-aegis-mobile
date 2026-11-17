import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/entities/authenticated_user.dart';
import 'login_page.dart';
import 'signup_page.dart';

/// Photo intro for one role, then Log in or Create account. Figma "06 Role
/// intro" (approved 16 Nov). Photos are pre-cropped to the 390:560 photo area
/// and shown with BoxFit.cover, so nothing is stretched.
class RoleIntroPage extends StatelessWidget {
  const RoleIntroPage({required this.role, this.onAuthenticated, super.key});

  final UserRole role;
  final VoidCallback? onAuthenticated;

  static const _content = {
    UserRole.patient: (
      'assets/images/onboarding/role_patient.jpg',
      'For patients',
      'Medicine, delivered to your door',
      'Order from trusted pharmacies near you and track every step.',
    ),
    UserRole.pharmacist: (
      'assets/images/onboarding/role_pharmacist.jpg',
      'For pharmacists',
      'Bring your pharmacy online',
      'Receive orders, review prescriptions and get paid.',
    ),
    UserRole.courier: (
      'assets/images/onboarding/role_courier.jpg',
      'For couriers',
      'Deliver medicine, earn every month',
      'Pick up jobs in your town and see your earning before you accept.',
    ),
  };

  void _logIn(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              LoginPage(role: role, onAuthenticated: onAuthenticated),
        ),
      );

  void _createAccount(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              SignupPage(role: role, onAuthenticated: onAuthenticated),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (image, tag, title, subtitle) =
        _content[role] ?? _content[UserRole.patient]!;
    final photoHeight = MediaQuery.sizeOf(context).height * 0.66;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: photoHeight,
            child: Image.asset(
              image,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true,
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Material(
                  color: AppTheme.deepNavy.withValues(alpha: 0.35),
                  shape: const CircleBorder(),
                  child: const BackButton(color: Colors.white),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              // Space below the buttons is added to the navigation bar's
              // height, so Create account never touches the bar.
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.viewPaddingOf(context).bottom + 28,
              ),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        tag,
                        style: const TextStyle(
                          color: AppTheme.osbrontBlue,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppTheme.deepNavy,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: () => _logIn(context),
                        child: const Text('Log in'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => _createAccount(context),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppTheme.osbrontBlue,
                            width: 1.5,
                          ),
                        ),
                        child: const Text('Create account'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
