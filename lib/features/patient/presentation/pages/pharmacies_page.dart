import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_pharmacy_repository_impl.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/repositories/patient_pharmacy_repository.dart';

/// Every pharmacy on OSBRONT, open ones first, with an Open or Closed label.
/// Reached from "See all" on the home screen.
class PharmaciesPage extends StatefulWidget {
  const PharmaciesPage({this.repository, super.key});

  final PatientPharmacyRepository? repository;

  @override
  State<PharmaciesPage> createState() => _PharmaciesPageState();
}

class _PharmaciesPageState extends State<PharmaciesPage> {
  late final PatientPharmacyRepository _repository =
      widget.repository ?? PatientPharmacyRepositoryImpl(ApiClient());
  late Future<List<Pharmacy>> _future = _fetch();

  Future<List<Pharmacy>> _fetch() async {
    final all = await _repository.getPharmacies();
    int rank(Pharmacy p) => p.isOpen == true ? 0 : (p.isOpen == null ? 1 : 2);
    return [...all]..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.name.compareTo(b.name);
      });
  }

  void _retry() => setState(() => _future = _fetch());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Pharmacies')),
      body: FutureBuilder<List<Pharmacy>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SkeletonWithWakeHint(child: SkeletonList());
          }
          if (snapshot.hasError) return ErrorState(onRetry: _retry);
          final pharmacies = snapshot.data ?? const <Pharmacy>[];
          if (pharmacies.isEmpty) {
            return const EmptyState(
              icon: Icons.local_pharmacy_outlined,
              title: 'No pharmacies yet',
              message: 'Pharmacies will appear here as they join OSBRONT.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: pharmacies.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final p = pharmacies[index];
              final open = p.isOpen;
              return Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.local_pharmacy_outlined,
                      color: AppTheme.osbrontBlue,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            p.city,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (open != null)
                      Text(
                        open ? 'Open' : 'Closed',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: open
                              ? AppTheme.success
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
