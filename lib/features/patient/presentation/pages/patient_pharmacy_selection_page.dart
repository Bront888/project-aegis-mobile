import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_pharmacy_repository_impl.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/repositories/patient_pharmacy_repository.dart';
import 'patient_order_entry_page.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

class PatientPharmacySelectionPage extends StatefulWidget {
  const PatientPharmacySelectionPage({
    required this.medicineName,
    super.key,
    this.repository,
  });

  final String medicineName;
  final PatientPharmacyRepository? repository;

  @override
  State<PatientPharmacySelectionPage> createState() =>
      _PatientPharmacySelectionPageState();
}

class _PatientPharmacySelectionPageState
    extends State<PatientPharmacySelectionPage> {
  late final PatientPharmacyRepository _repository;
  late Future<List<Pharmacy>> _pharmaciesFuture;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ?? PatientPharmacyRepositoryImpl(ApiClient());
    _pharmaciesFuture = _repository.getPharmacies();
  }

  void _retry() {
    setState(() {
      _pharmaciesFuture = _repository.getPharmacies();
    });
  }

  void _selectPharmacy(Pharmacy pharmacy) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientOrderEntryPage(
          medicineName: widget.medicineName,
          pharmacy: pharmacy,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose a pharmacy')),
      body: SafeArea(
        child: FutureBuilder<List<Pharmacy>>(
          future: _pharmaciesFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SkeletonList();
            }

            if (snapshot.hasError) {
              return _PharmacyMessage(
                icon: Icons.cloud_off_outlined,
                title: 'We couldn’t load pharmacies',
                message: 'Check your connection and try again.',
                actionLabel: 'Try again',
                onAction: _retry,
              );
            }

            final pharmacies = snapshot.data ?? const <Pharmacy>[];
            if (pharmacies.isEmpty) {
              return _PharmacyMessage(
                icon: Icons.local_pharmacy_outlined,
                title: 'No pharmacies available',
                message:
                    'There are no pharmacies available to choose from yet.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
              itemCount: pharmacies.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pharmacy = pharmacies[index];
                return Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _selectPharmacy(pharmacy),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: colors.primaryContainer,
                            child: Icon(
                              Icons.local_pharmacy_outlined,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  pharmacy.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  pharmacy.city,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PharmacyMessage extends StatelessWidget {
  const _PharmacyMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
