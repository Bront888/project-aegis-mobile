import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../features/auth/domain/entities/authenticated_user.dart';
import '../../theme/app_tokens.dart';

/// Asks the person to confirm before ending their session.
///
/// Returns true only when they choose to log out.
Future<bool> confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text(
        'You will need to sign in again to place or manage orders.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Confirms, then runs [onLogout]. Use this for every "Log out" button so the
/// behaviour stays identical across roles.
Future<void> requestLogout(
  BuildContext context,
  VoidCallback? onLogout,
) async {
  if (onLogout == null) return;
  final confirmed = await confirmLogout(context);
  if (confirmed) onLogout();
}

/// Generic modal sheet: an icon and title, a message, then optional [children].
Future<void> showOsbrontSheet(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? message,
  List<Widget> children = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final colors = theme.colorScheme;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: colors.primary),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
              if (children.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                ...children,
              ],
            ],
          ),
        ),
      );
    },
  );
}

/// Honest placeholder for a feature that is not available yet.
Future<void> showComingSoonSheet(
  BuildContext context, {
  required String feature,
  IconData icon = Icons.hourglass_empty_rounded,
  String? message,
}) {
  return showOsbrontSheet(
    context,
    icon: icon,
    title: feature,
    message: message ??
        '$feature is not available in the app yet. We will let you know '
            'when it is ready.',
  );
}

/// A label/value line used in detail sheets.
class OsbrontDetailRow extends StatelessWidget {
  const OsbrontDetailRow({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String roleLabelFor(UserRole role) => switch (role) {
      UserRole.patient => 'Patient',
      UserRole.pharmacist => 'Pharmacist',
      UserRole.courier => 'Courier',
      UserRole.admin => 'Administrator',
    };

/// Shows the signed-in person's account details.
Future<void> showAccountDetailsSheet(
  BuildContext context,
  AuthenticatedUser user,
) {
  return showOsbrontSheet(
    context,
    icon: Icons.person_outline,
    title: 'Account details',
    children: [
      OsbrontDetailRow(label: 'Name', value: user.fullName),
      OsbrontDetailRow(label: 'Email', value: user.email),
      OsbrontDetailRow(label: 'Phone', value: user.phoneNumber),
      OsbrontDetailRow(label: 'Role', value: roleLabelFor(user.role)),
      OsbrontDetailRow(label: 'Account ID', value: user.id.toString()),
    ],
  );
}

/// Explains how to get help and lets the person copy their account ID to
/// quote to support.
Future<void> showSupportSheet(
  BuildContext context,
  AuthenticatedUser user,
) {
  return showOsbrontSheet(
    context,
    icon: Icons.support_agent_outlined,
    title: 'Support',
    message: 'Need help with an order or your account? Quote your account ID '
        'when you contact OSBRONT support so we can find you quickly.',
    children: [
      OsbrontDetailRow(label: 'Account ID', value: user.id.toString()),
      const SizedBox(height: AppSpacing.sm),
      Builder(
        builder: (sheetContext) => OutlinedButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(sheetContext);
            final navigator = Navigator.of(sheetContext);
            await Clipboard.setData(ClipboardData(text: user.id.toString()));
            // Close the sheet first so the confirmation is not hidden by it.
            navigator.pop();
            messenger.showSnackBar(
              const SnackBar(content: Text('Account ID copied.')),
            );
          },
          icon: const Icon(Icons.copy_rounded),
          label: const Text('Copy account ID'),
        ),
      ),
    ],
  );
}

/// Settings entry point. Appearance currently follows the device.
Future<void> showSettingsSheet(BuildContext context) {
  return showOsbrontSheet(
    context,
    icon: Icons.settings_outlined,
    title: 'Settings',
    message: 'OSBRONT follows your device appearance, so light and dark mode '
        'switch automatically. More options are on the way.',
  );
}
