import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/edit_profile_dialog.dart';
import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../../app/presentation/widgets/osbront_dialogs.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import '../../data/repositories/patient_profile_repository_impl.dart';
import '../../domain/entities/patient_profile.dart';
import '../../domain/repositories/patient_profile_repository.dart';
import '../../../shop/presentation/pages/find_medicine_page.dart';
import 'patient_orders_page.dart';

class PatientProfilePage extends StatefulWidget {
  const PatientProfilePage({
    required this.user,
    this.onLogout,
    this.profileRepository,
    this.onBack,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback? onLogout;
  final PatientProfileRepository? profileRepository;

  /// Set when the page is a bottom-nav tab (nothing to pop): the back arrow
  /// returns to the Home tab instead.
  final VoidCallback? onBack;

  @override
  State<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends State<PatientProfilePage> {
  late final PatientProfileRepository _repository;
  late String _fullName;
  late String _phoneNumber;
  late String _address;
  String? _profilePicture;

  @override
  void initState() {
    super.initState();
    _repository = widget.profileRepository ??
        PatientProfileRepositoryImpl(ApiClient());
    _fullName = widget.user.fullName;
    _phoneNumber = widget.user.phoneNumber;
    _address = widget.user.residentialAddress ?? '';
    _profilePicture = widget.user.profilePicture;
  }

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
    setState(() {
      _applyProfile(result);
    });
  }

  void _openOrders() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PatientOrdersPage()),
    );
  }

  /// Bottom navigation shown when this page is pushed over the shell.
  void _selectNavigation(int index) {
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
      case 1:
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => FindMedicinePage()),
        );
      case 2:
        showComingSoonSheet(
          context,
          feature: 'Appointments',
          icon: Icons.calendar_month_outlined,
        );
      case 3:
        showComingSoonSheet(
          context,
          feature: 'Lab reports',
          icon: Icons.assignment_outlined,
        );
    }
  }

  void _applyProfile(PatientProfile profile) {
    _fullName = profile.fullName;
    _phoneNumber = profile.phoneNumber;
    _address = profile.residentialAddress ?? '';
    _profilePicture = profile.profilePicture;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        leading: widget.onBack != null
            ? BackButton(onPressed: widget.onBack)
            : (Navigator.of(context).canPop() ? const BackButton() : null),
        automaticallyImplyLeading: false,
        title: const Text('Profile'),
        actions: [
          TextButton(
            onPressed: _editProfile,
            child: const Text('Edit'),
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
                backgroundImage: _profilePicture == null ||
                        _profilePicture!.isEmpty
                    ? null
                    : NetworkImage(_profilePicture!),
                child: _profilePicture == null || _profilePicture!.isEmpty
                    ? Icon(
                        Icons.person_outline,
                        size: 32,
                        color: colors.primary,
                      )
                    : null,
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
                      'Patient',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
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
                  'Health overview',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(child: _Metric(title: 'Orders', value: '—')),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: _Metric(title: 'Reminders', value: '—'),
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
                  icon: Icons.receipt_long_outlined,
                  title: 'My orders',
                  onTap: _openOrders,
                ),
                _ProfileAction(
                  icon: Icons.science_outlined,
                  title: 'My lab tests',
                  onTap: () => showComingSoonSheet(
                    context,
                    feature: 'Lab tests',
                    icon: Icons.science_outlined,
                  ),
                ),
                _ProfileAction(
                  icon: Icons.medical_services_outlined,
                  title: 'My consultation',
                  onTap: () => showComingSoonSheet(
                    context,
                    feature: 'Consultations',
                    icon: Icons.medical_services_outlined,
                  ),
                ),
                _ProfileAction(
                  icon: Icons.payments_outlined,
                  title: 'Payment history',
                  onTap: () => showComingSoonSheet(
                    context,
                    feature: 'Payment history',
                    icon: Icons.payments_outlined,
                  ),
                ),
                _ProfileAction(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  onTap: () => showSettingsSheet(context),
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
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: 4,
        onSelected: _selectNavigation,
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(
            icon: Icons.local_pharmacy_outlined,
            label: 'Pharmacy',
          ),
          OsbrontNavItem(
            icon: Icons.calendar_month_outlined,
            label: 'Appointments',
          ),
          OsbrontNavItem(
            icon: Icons.assignment_outlined,
            label: 'Lab Reports',
          ),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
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
