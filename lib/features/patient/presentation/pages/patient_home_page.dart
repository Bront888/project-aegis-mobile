import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_bottom_nav.dart';
import '../../../../app/presentation/widgets/osbront_brand_header.dart';
import '../../../auth/domain/entities/authenticated_user.dart';
import 'medicine_search_page.dart';
import 'patient_orders_page.dart';
import 'patient_care_page.dart';
import 'patient_profile_page.dart';

class PatientHomePage extends StatefulWidget {
  const PatientHomePage({required this.user, required this.onLogout, super.key});

  final AuthenticatedUser user;
  final VoidCallback onLogout;

  @override
  State<PatientHomePage> createState() => _PatientHomePageState();
}

class _PatientHomePageState extends State<PatientHomePage> {
  int _currentIndex = 0;

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientProfilePage(
          user: widget.user,
          onLogout: widget.onLogout,
        ),
      ),
    );
  }

  void _selectNavigation(int index) {
    if (index == 0) {
      setState(() => _currentIndex = 0);
      return;
    }
    if (index == 1) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const MedicineSearchPage()),
      );
      return;
    }
    if (index == 4) {
      _openProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final firstName = widget.user.fullName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.surface,
                      colors.primary.withValues(alpha: 0.16),
                      colors.primary.withValues(alpha: 0.82),
                    ],
                    stops: const [0, 0.38, 1],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const OsbrontBrandHeader(),
                        const Spacer(),
                        IconButton(
                          onPressed: () {},
                          tooltip: 'Notifications',
                          icon: const Icon(Icons.notifications_none_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search, color: colors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Search for Medicines and Hospitals',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Icon(Icons.mic_none_rounded, color: colors.primary),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: colors.surface,
                          backgroundImage: widget.user.profilePicture == null ||
                                  widget.user.profilePicture!.isEmpty
                              ? null
                              : NetworkImage(widget.user.profilePicture!),
                          child: widget.user.profilePicture == null ||
                                  widget.user.profilePicture!.isEmpty
                              ? Icon(Icons.person, color: colors.primary)
                              : null,
                        ),
                        const SizedBox(width: 12),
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
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const PatientOrdersPage(),
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.primary,
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white, width: 1.5),
                            ),
                            child: const Text('View orders'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _openProfile,
                            style: FilledButton.styleFrom(
                              backgroundColor: colors.surface,
                              foregroundColor: colors.primary,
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
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  const _HomeNotice(text: 'Your healthcare, within reach.'),
                  const SizedBox(height: 24),
                  Text(
                    'What do you need?',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.medication_outlined,
                          title: 'Find medicine',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const MedicineSearchPage(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.receipt_long_outlined,
                          title: 'My orders',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PatientOrdersPage(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.local_hospital_outlined,
                          title: 'Care & follow-up',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const PatientCarePage(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickAction(
                          icon: Icons.calendar_month_outlined,
                          title: 'Appointments',
                          onTap: () {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _ProfileCard(user: widget.user, onTap: _openProfile),
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: OsbrontBottomNav(
        currentIndex: _currentIndex,
        onSelected: _selectNavigation,
        items: const [
          OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
          OsbrontNavItem(icon: Icons.local_pharmacy_outlined, label: 'Pharmacy'),
          OsbrontNavItem(icon: Icons.calendar_month_outlined, label: 'Appointments'),
          OsbrontNavItem(icon: Icons.assignment_outlined, label: 'Lab Reports'),
          OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeNotice extends StatelessWidget {
  const _HomeNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(child: Text(text)),
          const Icon(Icons.arrow_forward_rounded, size: 20),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 3,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: 132,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: colors.primary, size: 28),
              ),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user, required this.onTap});

  final AuthenticatedUser user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: colors.primary.withValues(alpha: 0.12),
                backgroundImage: user.profilePicture == null ||
                        user.profilePicture!.isEmpty
                    ? null
                    : NetworkImage(user.profilePicture!),
                child: user.profilePicture == null ||
                        user.profilePicture!.isEmpty
                    ? Icon(Icons.person_outline, color: colors.primary)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  user.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w800),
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
