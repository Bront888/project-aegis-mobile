import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../coverage/presentation/town_store.dart';
import '../../../shop/domain/entities/shop_entities.dart';
import '../../../shop/domain/repositories/catalog_repository.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/repositories/patient_pharmacy_repository.dart';

/// White rounded card with a title, used for each block on the home screens.
class HomeCard extends StatelessWidget {
  const HomeCard({
    required this.title,
    required this.child,
    this.trailing,
    super.key,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.deepNavy,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// "Need a medicine?": a few medicines from the live catalog, then "See more".
/// Loads for the town the patient chose, or for no town when none is chosen
/// yet. A failure shows a retry line, never an empty row that looks like
/// "nothing is sold".
class NeedMedicineCard extends StatefulWidget {
  const NeedMedicineCard({
    required this.catalog,
    required this.towns,
    required this.onOpenMedicine,
    required this.onSeeMore,
    super.key,
  });

  final CatalogRepository catalog;
  final TownStore towns;
  final void Function(CatalogMedicine medicine) onOpenMedicine;
  final VoidCallback onSeeMore;

  @override
  State<NeedMedicineCard> createState() => _NeedMedicineCardState();
}

class _NeedMedicineCardState extends State<NeedMedicineCard> {
  late Future<List<CatalogMedicine>> _future = _fetch();

  Future<List<CatalogMedicine>> _fetch() async {
    await widget.towns.load();
    final town = widget.towns.town;
    final result = await widget.catalog.search(
      limit: 3,
      town: town?.displayName,
      townId: town?.id,
    );
    return result.items.take(3).toList(growable: false);
  }

  void _retry() => setState(() => _future = _fetch());

  @override
  Widget build(BuildContext context) {
    return HomeCard(
      title: 'Need a medicine?',
      child: FutureBuilder<List<CatalogMedicine>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SkeletonShimmer(
              child: Row(
                children: [
                  Expanded(child: SkeletonBox(height: 91)),
                  SizedBox(width: 10),
                  Expanded(child: SkeletonBox(height: 91)),
                  SizedBox(width: 10),
                  Expanded(child: SkeletonBox(height: 91)),
                  SizedBox(width: 10),
                  Expanded(child: SkeletonBox(height: 91)),
                ],
              ),
            );
          }
          if (snapshot.hasError) {
            return Row(
              children: [
                const Expanded(child: Text('Couldn’t load medicines.')),
                TextButton(onPressed: _retry, child: const Text('Try again')),
              ],
            );
          }
          final items = snapshot.data ?? const <CatalogMedicine>[];
          // Four equal columns that always fit the card, whatever the screen.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 3; i++) ...[
                Expanded(
                  child: i < items.length
                      ? _MedicineTile(
                          medicine: items[i],
                          onTap: () => widget.onOpenMedicine(items[i]),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(child: _SeeMoreTile(onTap: widget.onSeeMore)),
            ],
          );
        },
      ),
    );
  }
}

class _MedicineTile extends StatelessWidget {
  const _MedicineTile({required this.medicine, required this.onTap});

  final CatalogMedicine medicine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.softCloud,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: const Icon(
                Icons.medication_outlined,
                color: AppTheme.osbrontBlue,
                size: 30,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            medicine.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppTheme.deepNavy,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeeMoreTile extends StatelessWidget {
  const _SeeMoreTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            'See\nmore',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppTheme.osbrontBlue,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Active pharmacies in your area": up to three pharmacies, open ones first,
/// with an Open or Closed label. When the patient has chosen a town only
/// pharmacies in that town are listed.
class ActivePharmaciesCard extends StatefulWidget {
  const ActivePharmaciesCard({
    required this.repository,
    required this.towns,
    required this.onSeeAll,
    super.key,
  });

  final PatientPharmacyRepository repository;
  final TownStore towns;
  final VoidCallback onSeeAll;

  /// Pharmacies to show: only those in [townName] when given, open ones first,
  /// at most [limit].
  static List<Pharmacy> pick(
    List<Pharmacy> all, {
    String? townName,
    int limit = 3,
  }) {
    final wanted = townName?.trim().toLowerCase() ?? '';
    final inArea = wanted.isEmpty
        ? all
        : all.where((p) {
            final city = p.city.trim().toLowerCase();
            return city.isNotEmpty &&
                (city.contains(wanted) || wanted.contains(city));
          }).toList();
    final sorted = [...inArea]
      ..sort((a, b) {
        int rank(Pharmacy p) =>
            p.isOpen == true ? 0 : (p.isOpen == null ? 1 : 2);
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.name.compareTo(b.name);
      });
    return sorted.take(limit).toList(growable: false);
  }

  @override
  State<ActivePharmaciesCard> createState() => _ActivePharmaciesCardState();
}

class _ActivePharmaciesCardState extends State<ActivePharmaciesCard> {
  late Future<List<Pharmacy>> _future = _fetch();

  Future<List<Pharmacy>> _fetch() async {
    await widget.towns.load();
    final all = await widget.repository.getPharmacies();
    return ActivePharmaciesCard.pick(
      all,
      townName: widget.towns.town?.displayName,
    );
  }

  void _retry() => setState(() => _future = _fetch());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      title: 'Active pharmacies in your area',
      trailing: TextButton(
        onPressed: widget.onSeeAll,
        style: TextButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 24),
        ),
        child: const Text('See all'),
      ),
      child: FutureBuilder<List<Pharmacy>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SkeletonShimmer(
              child: Row(
                children: [
                  Expanded(child: SkeletonBox(height: 103)),
                  SizedBox(width: 14),
                  Expanded(child: SkeletonBox(height: 103)),
                  SizedBox(width: 14),
                  Expanded(child: SkeletonBox(height: 103)),
                ],
              ),
            );
          }
          if (snapshot.hasError) {
            return Row(
              children: [
                const Expanded(child: Text('Couldn’t load pharmacies.')),
                TextButton(onPressed: _retry, child: const Text('Try again')),
              ],
            );
          }
          final pharmacies = snapshot.data ?? const <Pharmacy>[];
          if (pharmacies.isEmpty) {
            return Text(
              'No pharmacies are listed here yet.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            );
          }
          // Always three equal slots, so a name has room to wrap and two
          // pharmacies do not stretch into each other.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: i < pharmacies.length
                      ? Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _PharmacyTile(pharmacy: pharmacies[i]),
                        )
                      : const SizedBox.shrink(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PharmacyTile extends StatelessWidget {
  const _PharmacyTile({required this.pharmacy});

  final Pharmacy pharmacy;

  static String initials(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final open = pharmacy.isOpen;
    return Column(
      children: [
        Container(
          width: 62,
          height: 62,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.osbrontBlue.withValues(alpha: 0.10),
            shape: BoxShape.circle,
          ),
          child: Text(
            initials(pharmacy.name),
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppTheme.osbrontBlue,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          pharmacy.name,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppTheme.deepNavy,
          ),
        ),
        if (open != null) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: open ? AppTheme.success : theme.colorScheme.outline,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                open ? 'Open' : 'Closed',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: open
                      ? AppTheme.success
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// What a guest sees in place of the pharmacies: nothing is loaded.
class LockedPharmaciesCard extends StatelessWidget {
  const LockedPharmaciesCard({required this.onCreateAccount, super.key});

  final VoidCallback onCreateAccount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      title: 'Active pharmacies in your area',
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppTheme.osbrontBlue.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: AppTheme.osbrontBlue,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sign up to view pharmacies near you',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onCreateAccount,
              style: FilledButton.styleFrom(
                minimumSize: const Size(152, 34),
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              child: const Text('Create an account'),
            ),
          ],
        ),
      ),
    );
  }
}

class QuickAction {
  const QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// "Quick actions": four icon buttons in a row.
class QuickActionsCard extends StatelessWidget {
  const QuickActionsCard({required this.actions, super.key});

  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return HomeCard(
      title: 'Quick actions',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final action in actions)
            Expanded(
              child: InkWell(
                onTap: action.onTap,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(action.icon, color: AppTheme.osbrontBlue),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      action.label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.deepNavy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
