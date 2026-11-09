import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../domain/coverage.dart';
import '../town_store.dart';

/// Asks which town the patient is in, from the list the server gives.
///
/// No location permission is used: the patient picks a name. A town that is
/// not on the list gets the plain "not here yet" message, with no form and no
/// data collected.
class TownPickerPage extends StatefulWidget {
  const TownPickerPage({
    required this.repository,
    required this.store,
    this.onChosen,
    super.key,
  });

  final CoverageRepository repository;
  final TownStore store;

  /// Called after a town is chosen. When null the page pops itself.
  final VoidCallback? onChosen;

  @override
  State<TownPickerPage> createState() => _TownPickerPageState();
}

class _TownPickerPageState extends State<TownPickerPage> {
  static const _searchFrom = 8;

  final _search = TextEditingController();
  late Future<List<Town>> _future = widget.repository.towns();
  bool _notListed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  // A block body: an arrow would hand the Future back to setState, which
  // Flutter rejects. The failure can arrive before the FutureBuilder listens
  // on the next frame, so mark it handled here; the builder still sees it.
  void _retry() => setState(() {
    _future = widget.repository.towns()..ignore();
  });

  Future<void> _choose(Town town) async {
    await widget.store.select(town);
    if (!mounted) return;
    final done = widget.onChosen;
    if (done != null) {
      done();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Where are you?')),
      body: SafeArea(
        child: _notListed ? _notHere(context) : _list(context),
      ),
    );
  }

  Widget _notHere(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_city_outlined,
                size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              notHereYetText,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => setState(() => _notListed = false),
              child: const Text('Choose another town'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context) {
    return FutureBuilder<List<Town>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonRows(count: 4),
          );
        }
        if (snapshot.hasError) {
          final limited = snapshot.error is CoverageRateLimited;
          return ErrorState(
            message: limited
                ? 'Please try again in a moment.'
                : 'We couldn’t load the towns we serve.',
            onRetry: _retry,
          );
        }

        final towns = snapshot.data ?? const <Town>[];
        if (towns.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                notHereYetText,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          );
        }

        final query = _search.text.trim().toLowerCase();
        final shown = [
          for (final t in towns)
            if (query.isEmpty || t.displayName.toLowerCase().contains(query)) t,
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text(
              'Choose the town you want your order delivered to.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            if (towns.length > _searchFrom) ...[
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Search towns',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
            ],
            for (final town in shown)
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: Text(town.displayName),
                onTap: () => _choose(town),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('My town isn’t here'),
              onTap: () => setState(() => _notListed = true),
            ),
          ],
        );
      },
    );
  }
}
