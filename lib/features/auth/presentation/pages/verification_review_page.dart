import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_dialogs.dart';
import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/stat_tile.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/verification_status.dart';

/// Shown to a pharmacist or courier whose application has not been approved.
/// It checks by itself (the gate polls), so the person is let in as soon as an
/// admin approves, without having to know to come back.
class VerificationReviewPage extends StatelessWidget {
  const VerificationReviewPage({
    required this.user,
    required this.status,
    required this.onCheckAgain,
    required this.onLogout,
    this.checking = false,
    super.key,
  });

  final AuthenticatedUser user;
  final VerificationStatus status;
  final Future<void> Function() onCheckAgain;
  final VoidCallback onLogout;
  final bool checking;

  bool get _rejected => status.state == VerificationState.rejected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firstName = user.fullName.trim().split(' ').first;
    final roleWord = user.role == UserRole.courier ? 'courier' : 'pharmacist';
    final accent = _rejected ? AppTheme.error : AppTheme.osbrontBlue;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: onCheckAgain,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              const SizedBox(height: AppSpacing.xl),
              OsbrontEntrance(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    gradient: _rejected ? null : AppGradients.hero,
                    color: _rejected
                        ? AppTheme.error.withValues(alpha: 0.08)
                        : null,
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    border: _rejected
                        ? Border.all(color: AppTheme.error.withValues(alpha: 0.3))
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _rejected
                            ? Icons.report_gmailerrorred_rounded
                            : Icons.hourglass_top_rounded,
                        size: 36,
                        color: _rejected ? AppTheme.error : Colors.white,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        _rejected
                            ? 'We could not approve your application'
                            : 'Thanks, $firstName. We are reviewing your application.',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: _rejected ? null : Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        _rejected
                            ? 'Your $roleWord account stays closed until this is sorted out.'
                            : 'A member of the OSBRONT team checks every $roleWord '
                                'before they start. You will be let in here as soon '
                                'as you are approved.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.45,
                          color: _rejected
                              ? theme.colorScheme.onSurfaceVariant
                              : Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              if (_rejected) ...[
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 80),
                  child: _ReasonCard(reason: status.rejectionReason),
                ),
              ] else ...[
                OsbrontEntrance(
                  delay: const Duration(milliseconds: 80),
                  child: const _Steps(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    LiveDot(color: accent),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Checking for an update automatically',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              if (_rejected)
                FilledButton.icon(
                  onPressed: () => showSupportSheet(context, user),
                  icon: const Icon(Icons.support_agent_rounded),
                  label: const Text('Contact support'),
                )
              else
                FilledButton.icon(
                  onPressed: checking ? null : onCheckAgain,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(checking ? 'Checking…' : 'Check now'),
                ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: onLogout,
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReasonCard extends StatelessWidget {
  const _ReasonCard({required this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = reason == null || reason!.trim().isEmpty
        ? 'No reason was recorded. Contact support to find out more.'
        : reason!.trim();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reason given',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget step(IconData icon, Color color, String title, String body) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      body,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        children: [
          step(Icons.check_circle_rounded, AppTheme.success, 'Application sent',
              'We have your details and documents.'),
          step(Icons.pending_rounded, AppTheme.osbrontBlue, 'Under review',
              'The team is checking your documents.'),
          step(Icons.circle_outlined, theme.colorScheme.outline, 'Approved',
              'You can start as soon as this is done.'),
        ],
      ),
    );
  }
}
