import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import '../presentation/widgets/osbront_action_card.dart';
import '../presentation/widgets/osbront_brand_header.dart';
import '../presentation/widgets/osbront_dialogs.dart';
import '../presentation/widgets/osbront_entrance.dart';
import '../presentation/widgets/osbront_hero_header.dart';
import '../theme/app_tokens.dart';
import 'role_profile_page.dart';

/// Home page for courier and admin accounts.
///
/// Inside the authenticated shell, [onOpenTab] switches the shell's bottom
/// navigation so every action lands on a real screen. Without it (for example
/// when the page is shown on its own) actions fall back to pushing pages.
class RoleHomePage extends StatelessWidget {
  const RoleHomePage({
    required this.user,
    required this.onLogout,
    required this.title,
    required this.route,
    this.onOpenTab,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final String title;
  final String route;
  final ValueChanged<int>? onOpenTab;

  /// Index of the Profile tab in the shell for courier and admin accounts.
  static const int _profileTab = 3;

  String get _roleName {
    switch (user.role) {
      case UserRole.pharmacist:
        return 'Pharmacist';
      case UserRole.courier:
        return 'Courier';
      case UserRole.admin:
        return 'Admin';
      case UserRole.patient:
        return 'Patient';
    }
  }

  /// Tab used by the primary hero button, with its label.
  ({String label, int tab}) get _primaryAction {
    switch (user.role) {
      case UserRole.courier:
        return (label: 'View deliveries', tab: 1);
      case UserRole.admin:
        return (label: 'Review verifications', tab: 1);
      case UserRole.pharmacist:
      case UserRole.patient:
        return (label: 'View orders', tab: 1);
    }
  }

  List<_ActionData> get _actions {
    switch (user.role) {
      case UserRole.pharmacist:
        return const [
          _ActionData(Icons.inventory_2_outlined, 'Manage orders', tab: 1),
          _ActionData(Icons.medication_outlined, 'Update inventory', tab: 2),
          _ActionData(
            Icons.people_outline,
            'View customers',
            comingSoon: 'Customers',
          ),
          _ActionData(Icons.storefront_outlined, 'Pharmacy profile', tab: 3),
        ];
      case UserRole.courier:
        return const [
          _ActionData(Icons.local_shipping_outlined, 'My deliveries', tab: 1),
          _ActionData(
            Icons.qr_code_scanner_outlined,
            'Scan package',
            comingSoon: 'Package scanning',
          ),
          _ActionData(
            Icons.account_balance_wallet_outlined,
            'Earnings',
            tab: 2,
          ),
          _ActionData(
            Icons.support_agent_outlined,
            'Support',
            opensSupport: true,
          ),
        ];
      case UserRole.admin:
        return const [
          _ActionData(Icons.people_outline, 'Manage users', tab: 1),
          _ActionData(
            Icons.local_pharmacy_outlined,
            'Manage pharmacies',
            tab: 2,
          ),
          _ActionData(
            Icons.inventory_2_outlined,
            'View orders',
            comingSoon: 'Order oversight',
            message: 'Order oversight lives in the OSBRONT admin app.',
          ),
          _ActionData(
            Icons.bar_chart_outlined,
            'Platform reports',
            comingSoon: 'Platform reports',
            message: 'Platform reports live in the OSBRONT admin app.',
          ),
        ];
      case UserRole.patient:
        return const [];
    }
  }

  void _openProfile(BuildContext context) {
    if (onOpenTab != null) {
      onOpenTab!(_profileTab);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoleProfilePage(user: user, onLogout: onLogout),
      ),
    );
  }

  void _openTab(BuildContext context, int tab) {
    if (onOpenTab != null) {
      onOpenTab!(tab);
      return;
    }
    // Standalone fallback: only the profile has a page of its own here.
    if (tab == _profileTab) {
      _openProfile(context);
    }
  }

  void _runAction(BuildContext context, _ActionData action) {
    if (action.opensSupport) {
      showSupportSheet(context, user);
      return;
    }
    final tab = action.tab;
    if (tab != null && onOpenTab != null) {
      onOpenTab!(tab);
      return;
    }
    showComingSoonSheet(
      context,
      feature: action.comingSoon ?? action.title,
      icon: action.icon,
      message: action.message,
    );
  }

  void _showNotifications(BuildContext context) {
    showOsbrontSheet(
      context,
      icon: Icons.notifications_none_rounded,
      title: 'Notifications',
      message:
          'You are all caught up. Updates about your work will appear '
          'here as they happen.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstName = user.fullName.trim().split(' ').first;
    final actions = _actions;
    final primary = _primaryAction;

    return Scaffold(
      backgroundColor: colors.surface,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: OsbrontHeroHeader(
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const OsbrontBrandHeader(onDark: true),
                        const Spacer(),
                        IconButton(
                          onPressed: () => _showNotifications(context),
                          tooltip: 'Notifications',
                          color: Colors.white,
                          icon: const Icon(Icons.notifications_none_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    OsbrontEntrance(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.person, color: colors.primary),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Welcome $firstName',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _roleName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _openTab(context, primary.tab),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: colors.primary,
                            ),
                            child: Text(primary.label),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _openProfile(context),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Colors.white70,
                                width: 1.5,
                              ),
                            ),
                            child: const Text('View profile'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text(
                  'Quick Actions',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                for (var row = 0; row + 1 < actions.length; row += 2) ...[
                  if (row > 0) const SizedBox(height: AppSpacing.md),
                  OsbrontEntrance(
                    delay: Duration(milliseconds: 80 * (row ~/ 2 + 1)),
                    child: Row(
                      children: [
                        Expanded(
                          child: OsbrontActionCard(
                            icon: actions[row].icon,
                            title: actions[row].title,
                            onTap: () => _runAction(context, actions[row]),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: OsbrontActionCard(
                            icon: actions[row + 1].icon,
                            title: actions[row + 1].title,
                            onTap: () => _runAction(context, actions[row + 1]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionData {
  const _ActionData(
    this.icon,
    this.title, {
    this.tab,
    this.comingSoon,
    this.message,
    this.opensSupport = false,
  });

  final IconData icon;
  final String title;

  /// Shell tab this action opens, when it has one.
  final int? tab;

  /// Feature name shown in the placeholder sheet when there is no tab.
  final String? comingSoon;

  /// Optional replacement for the default placeholder message.
  final String? message;

  final bool opensSupport;
}
