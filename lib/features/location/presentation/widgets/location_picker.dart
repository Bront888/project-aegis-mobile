import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../coverage/domain/coverage.dart' show notHereYetText;
import '../../domain/location.dart';

/// State → LGA → Town, each picked from a list, with search (contract update
/// #10). No location permission is used and nothing is typed except the
/// search box and, for a pharmacist or courier, a "town not listed" request.
///
/// Calls [onPicked] with the three chosen entries. The server only gets ids.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    required this.repository,
    required this.onPicked,
    this.mode = NotListedMode.patient,
    this.requests,
    this.prompt = 'Choose your state, then your LGA, then your town.',
    super.key,
  });

  final LocationRepository repository;
  final ValueChanged<PlaceChoice> onPicked;
  final NotListedMode mode;

  /// Needed for [NotListedMode.partner]; ignored for a patient.
  final TownRequestRepository? requests;
  final String prompt;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

enum _View { list, notListedPatient, notListedPartner, requestSent }

class _LocationPickerState extends State<LocationPicker> {
  static const _searchFrom = 8;

  /// The server returns at most 500 towns for an LGA. A list that long may be
  /// cut off, so searching then asks the server (which also ignores accents).
  static const _serverListCap = 500;

  final _search = TextEditingController();
  final _requested = TextEditingController();
  PlaceOption? _state;
  PlaceOption? _lga;
  late Future<List<PlaceOption>> _future = widget.repository.states();
  _View _view = _View.list;
  bool _sending = false;
  String? _requestError;
  bool _townsCapped = false;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _requested.dispose();
    super.dispose();
  }

  // Block bodies: an arrow would hand the Future back to setState. The error
  // can land before the FutureBuilder listens, so mark it handled here.
  void _load(Future<List<PlaceOption>> future) {
    _debounce?.cancel();
    setState(() {
      _search.clear();
      _townsCapped = false;
      _future = future..ignore();
    });
  }

  /// Loads the towns of the chosen LGA and notes whether the list was capped.
  void _loadTowns(int lgaId) {
    final future = widget.repository.towns(lgaId).then((list) {
      if (mounted) _townsCapped = list.length >= _serverListCap;
      return list;
    });
    _load(future);
  }

  void _onSearchChanged(int step) {
    setState(() {});
    if (step != 2 || !_townsCapped) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted || _lga == null) return;
      setState(() {
        _future = widget.repository
            .towns(_lga!.id, search: _search.text.trim())
          ..ignore();
      });
    });
  }

  void _retry() {
    if (_state == null) {
      _load(widget.repository.states());
    } else if (_lga == null) {
      _load(widget.repository.lgas(_state!.id));
    } else {
      _loadTowns(_lga!.id);
    }
  }

  void _chooseState(PlaceOption state) {
    _state = state;
    _lga = null;
    _load(widget.repository.lgas(state.id));
  }

  void _chooseLga(PlaceOption lga) {
    _lga = lga;
    _loadTowns(lga.id);
  }

  void _backToStates() {
    _state = null;
    _lga = null;
    _load(widget.repository.states());
  }

  void _backToLgas() {
    _lga = null;
    _load(widget.repository.lgas(_state!.id));
  }

  Future<void> _sendRequest() async {
    final name = _requested.text.trim();
    if (!isValidRequestedTown(name)) {
      setState(() => _requestError =
          'Use 2 to 80 letters, numbers, spaces, hyphens, dots or apostrophes.');
      return;
    }
    final requests = widget.requests;
    if (requests == null || _lga == null || _sending) return;
    setState(() {
      _sending = true;
      _requestError = null;
    });
    try {
      await requests.request(lgaId: _lga!.id, name: name);
      if (!mounted) return;
      setState(() => _view = _View.requestSent);
    } catch (_) {
      if (!mounted) return;
      setState(() => _requestError = 'We couldn’t send that. Please try again.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: switch (_view) {
            _View.list => _list(context),
            _View.notListedPatient => _message(context, notHereYetText,
                action: 'Choose another town'),
            _View.notListedPartner => _requestForm(context),
            _View.requestSent => _message(
                context,
                'Thanks. An admin will review your town. '
                'You can finish once it has been added.',
                action: 'Back',
              ),
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Text(
            osmCredit,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }

  Widget _message(BuildContext context, String text, {required String action}) {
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
              onPressed: () => setState(() => _view = _View.list),
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestForm(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Text(
          'Tell us the name of your town in ${_lga?.name ?? 'your LGA'}. '
          'An admin will check it and add it to the list.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _requested,
          maxLength: maxRequestedTownLength,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Town name',
            errorText: _requestError,
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _sending ? null : _sendRequest,
          child: _sending
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Send request'),
        ),
        TextButton(
          onPressed: _sending ? null : () => setState(() => _view = _View.list),
          child: const Text('Back to the list'),
        ),
      ],
    );
  }

  Widget _list(BuildContext context) {
    final step = _state == null ? 0 : (_lga == null ? 1 : 2);
    final heading = const ['State', 'LGA', 'Town'][step];
    return FutureBuilder<List<PlaceOption>>(
      future: _future,
      builder: (context, snapshot) {
        final done = snapshot.connectionState == ConnectionState.done;
        final items = snapshot.data ?? const <PlaceOption>[];
        final query = _search.text.trim().toLowerCase();
        final shown = [
          for (final o in items)
            if (query.isEmpty || _townsCapped || o.name.toLowerCase().contains(query)) o,
        ];

        Widget body;
        if (!done) {
          body = const SkeletonRows(count: 5);
        } else if (snapshot.hasError) {
          body = ErrorState(
            message: snapshot.error is LocationRateLimited
                ? 'Please try again in a moment.'
                : 'We couldn’t load this list.',
            onRetry: _retry,
          );
        } else {
          body = Column(
            children: [
              if (items.length > _searchFrom || _townsCapped) ...[
                TextField(
                  controller: _search,
                  maxLength: 40,
                  onChanged: (_) => _onSearchChanged(step),
                  decoration: InputDecoration(
                    labelText: 'Search ${heading.toLowerCase()}',
                    prefixIcon: const Icon(Icons.search),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 8),
              ],
              for (final option in shown)
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(option.name),
                  onTap: () => switch (step) {
                    0 => _chooseState(option),
                    1 => _chooseLga(option),
                    _ => widget.onPicked(PlaceChoice(
                        state: _state!, lga: _lga!, town: option)),
                  },
                ),
              if (step == 2) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('My town isn’t listed'),
                  onTap: () => setState(() => _view =
                      widget.mode == NotListedMode.patient
                          ? _View.notListedPatient
                          : _View.notListedPartner),
                ),
              ],
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text(widget.prompt, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 10),
            if (_state != null)
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(_state!.name),
                    onPressed: _backToStates,
                  ),
                  if (_lga != null)
                    ActionChip(
                      avatar: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(_lga!.name),
                      onPressed: _backToLgas,
                    ),
                ],
              ),
            const SizedBox(height: 6),
            Text(
              'Step ${step + 1} of 3 · $heading',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            body,
          ],
        );
      },
    );
  }
}
