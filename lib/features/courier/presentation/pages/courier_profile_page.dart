import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/courier_profile_repository_impl.dart';
import '../../domain/entities/courier_profile.dart';
import '../../domain/repositories/courier_profile_repository.dart';

class CourierProfilePage extends StatefulWidget {
  const CourierProfilePage({required this.onLogout, this.repository, super.key});
  final VoidCallback onLogout;
  final CourierProfileRepository? repository;

  @override
  State<CourierProfilePage> createState() => _CourierProfilePageState();
}

class _CourierProfilePageState extends State<CourierProfilePage> {
  late final CourierProfileRepository _repository =
      widget.repository ?? CourierProfileRepositoryImpl(ApiClient());
  late Future<CourierProfile> _profileFuture = _repository.getMyProfile();

  void _refresh() {
    setState(() => _profileFuture = _repository.getMyProfile());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Courier profile'),
        actions: [
          IconButton(onPressed: _refresh, tooltip: 'Refresh profile', icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: FutureBuilder<CourierProfile>(
        future: _profileFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ProfileMessage(
              title: 'We couldn’t load your profile',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _refresh,
            );
          }
          final profile = snapshot.data;
          if (profile == null) {
            return const _ProfileMessage(
              title: 'Profile unavailable',
              message: 'Your courier profile could not be found.',
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.10),
                    child: Icon(Icons.person_outline, size: 34, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.fullName, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(profile.email),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _Section(title: 'Account', children: [
                _InfoRow(label: 'Phone', value: profile.phoneNumber),
                _InfoRow(label: 'Verification', value: _formatStatus(profile.verificationStatus)),
                if (profile.residentialAddress != null) _InfoRow(label: 'Address', value: profile.residentialAddress!),
              ]),
              _Section(title: 'Vehicle', children: [
                _InfoRow(label: 'Type', value: profile.vehicleType),
                _InfoRow(label: 'Registration', value: profile.vehicleRegistrationNumber),
                _InfoRow(label: 'Driver license', value: profile.driverLicenseNumber),
                _InfoRow(label: 'License expiry', value: profile.driverLicenseExpiryDate),
                _InfoRow(label: 'Coverage area', value: profile.deliveryCoverageArea),
              ]),
              _Section(title: 'Emergency contact', children: [
                _InfoRow(label: 'Name', value: profile.emergencyContactName),
                _InfoRow(label: 'Relationship', value: profile.emergencyContactRelationship),
                _InfoRow(label: 'Phone', value: profile.emergencyContactPhone),
              ]),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: widget.onLogout, child: const Text('Log out')),
            ],
          );
        },
      ),
    );
  }

  String _formatStatus(String value) {
    if (value.isEmpty) return 'Unknown';
    return value
        .split('_')
        .map((part) => part.isEmpty ? part : part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(margin: EdgeInsets.zero, child: Column(children: children)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(dense: true, title: Text(label), subtitle: Text(value));
}

class _ProfileMessage extends StatelessWidget {
  const _ProfileMessage({required this.title, required this.message, this.actionLabel, this.onAction});
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.person_outline, size: 52, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, textAlign: TextAlign.center, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
