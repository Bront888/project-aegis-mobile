import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../features/auth/domain/entities/authenticated_user.dart';
import '../../features/patient/data/repositories/patient_profile_repository_impl.dart';
import '../../features/patient/domain/entities/patient_profile.dart';
import '../../features/patient/domain/repositories/patient_profile_repository.dart';
import '../../features/pharmacist/data/repositories/mock_pharmacist_repositories.dart';
import '../../features/pharmacist/domain/repositories/payout_account_repository.dart';
import '../../features/pharmacist/presentation/pages/payout_account_page.dart';
import '../presentation/widgets/edit_profile_dialog.dart';
import '../presentation/widgets/osbront_dialogs.dart';

/// Profile for pharmacist, courier and admin accounts.
///
/// It is shown as a tab inside the shell, or pushed from a role home page, so
/// it carries no bottom navigation of its own.
class RoleProfilePage extends StatefulWidget {
  const RoleProfilePage({
    required this.user,
    required this.onLogout,
    this.profileRepository,
    this.payoutAccountRepository,
    this.onBack,
    super.key,
  });

  /// Set when the page is a bottom-nav tab: a back arrow returns to Home.
  final VoidCallback? onBack;

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final PatientProfileRepository? profileRepository;

  /// Pharmacists only. Mocked until the payout endpoints are live.
  final PayoutAccountRepository? payoutAccountRepository;

  @override
  State<RoleProfilePage> createState() => _RoleProfilePageState();
}

class _RoleProfilePageState extends State<RoleProfilePage> {
  late final PatientProfileRepository _repository;

  /// Built on first use, so only pharmacists create it.
  late final PayoutAccountRepository _payoutAccounts =
      widget.payoutAccountRepository ?? MockPayoutAccountRepository();

  late String _fullName;
  late String _phoneNumber;
  late String _address;
  String? _profilePicture;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.profileRepository ?? PatientProfileRepositoryImpl(ApiClient());
    _fullName = widget.user.fullName;
    _phoneNumber = widget.user.phoneNumber;
    _address = widget.user.residentialAddress ?? '';
    _profilePicture = widget.user.profilePicture;
  }

  String get _roleLabel => roleLabelFor(widget.user.role);

  /// The details sheet and support sheet read from this snapshot so they
  /// reflect edits made on this page.
  AuthenticatedUser get _currentUser => AuthenticatedUser(
        id: widget.user.id,
        fullName: _fullName,
        email: widget.user.email,
        phoneNumber: _phoneNumber,
        role: widget.user.role,
        accessToken: widget.user.accessToken,
        tokenType: widget.user.tokenType,
        dateOfBirth: widget.user.dateOfBirth,
        residentialAddress: _address,
        profilePicture: _profilePicture,
      );

  Future<void> _editProfile() async {
    final result = await showEditProfileDialog(
      context,
      repository: _repository,
      fullName: _fullName,
      phoneNumber: _phoneNumber,
      address: _address,
      profilePicture: _profilePicture,
    );

    if (result == null || !mounted) return;
    setState(() => _applyProfile(result));
  }

  void _applyProfile(PatientProfile profile) {
    _fullName = profile.fullName;
    _phoneNumber = profile.phoneNumber;
    _address = profile.residentialAddress ?? '';
    _profilePicture = profile.profilePicture;
  }

  void _openPayoutAccount() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PayoutAccountPage(repository: _payoutAccounts),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasPicture = _profilePicture != null && _profilePicture!.isNotEmpty;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        leading:
            widget.onBack != null ? BackButton(onPressed: widget.onBack) : null,
        title: const Text('Profile'),
        actions: [
          TextButton(
            onPressed: _editProfile,
            child: const Text('Edit profile'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: colors.primary.withValues(alpha: 0.10),
                backgroundImage:
                    hasPicture ? NetworkImage(_profilePicture!) : null,
                child: hasPicture
                    ? null
                    : Icon(Icons.person_outline, size: 32, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fullName,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _roleLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.surface,
                  colors.primary.withValues(alpha: 0.13),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.user.role == UserRole.admin
                      ? 'Platform overview'
                      : 'Account overview',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _Metric(
                        title: 'Account ID',
                        value: widget.user.id.toString(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: _Metric(title: 'Status', value: 'Active'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                _ProfileAction(
                  icon: Icons.person_outline,
                  title: 'Account details',
                  onTap: () => showAccountDetailsSheet(context, _currentUser),
                ),
                if (widget.user.role == UserRole.pharmacist)
                  _ProfileAction(
                    icon: Icons.account_balance_outlined,
                    title: 'Payout account',
                    onTap: _openPayoutAccount,
                  ),
                _ProfileAction(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () => showSettingsSheet(context),
                ),
                _ProfileAction(
                  icon: Icons.help_outline_rounded,
                  title: 'Support',
                  onTap: () => showSupportSheet(context, _currentUser),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () => requestLogout(context, widget.onLogout),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: colors.primary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
