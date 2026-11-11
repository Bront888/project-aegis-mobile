import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../location/domain/location.dart';
import '../../../location/presentation/widgets/location_picker.dart';
import '../../domain/coverage.dart';
import '../town_store.dart';

/// Asks where the patient is, with the shared State → LGA → Town picker, then
/// checks that OSBRONT delivers there (roadmap #8, contract update #10).
///
/// No location permission is used and nothing is typed. A town nobody serves
/// gets the plain "not here yet" message, with no form and no data collected.
class TownPickerPage extends StatefulWidget {
  const TownPickerPage({
    required this.repository,
    required this.location,
    required this.store,
    this.useIds = true,
    this.onChosen,
    super.key,
  });

  final CoverageRepository repository;
  final LocationRepository location;
  final TownStore store;

  /// False while the apps still send town names (see `AppFlags.townIds`).
  final bool useIds;

  /// Called after a town is chosen. When null the page pops itself.
  final VoidCallback? onChosen;

  @override
  State<TownPickerPage> createState() => _TownPickerPageState();
}

enum _Phase { picking, checking, notHere, failed }

class _TownPickerPageState extends State<TownPickerPage> {
  _Phase _phase = _Phase.picking;
  String _failure = '';

  Future<void> _picked(PlaceChoice choice) async {
    final town = Town.fromChoice(choice, withId: widget.useIds);
    setState(() => _phase = _Phase.checking);
    try {
      if (!await widget.repository.covered(town)) {
        if (mounted) setState(() => _phase = _Phase.notHere);
        return;
      }
    } on CoverageRateLimited {
      if (mounted) {
        setState(() {
          _phase = _Phase.failed;
          _failure = 'Please try again in a moment.';
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _phase = _Phase.failed;
          _failure = 'We couldn’t check that town. Please try again.';
        });
      }
      return;
    }
    await widget.store.select(town);
    if (!mounted) return;
    // Leave the checking skeleton, in case the caller keeps this page open.
    setState(() => _phase = _Phase.picking);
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
        child: switch (_phase) {
          _Phase.picking => LocationPicker(
              repository: widget.location,
              onPicked: _picked,
              prompt: 'Choose the town you want your order delivered to.',
            ),
          _Phase.checking => const Center(child: _Checking()),
          _Phase.notHere => _message(context, notHereYetText),
          _Phase.failed => _message(context, _failure),
        },
      ),
    );
  }

  Widget _message(BuildContext context, String text) {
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
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => setState(() => _phase = _Phase.picking),
              child: const Text('Choose another town'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton rows while the coverage check runs (no spinner).
class _Checking extends StatelessWidget {
  const _Checking();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(20),
        child: SkeletonRows(count: 3),
      );
}
