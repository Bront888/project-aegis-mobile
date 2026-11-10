import '../domain/location.dart';

/// Demo places, for tests and demos only, until the backend marks #10 LIVE.
class MockLocationRepository implements LocationRepository {
  MockLocationRepository({this.delay = const Duration(milliseconds: 200)});

  final Duration delay;

  static const _states = [
    PlaceOption(id: 1, name: 'Benue'),
    PlaceOption(id: 2, name: 'Federal Capital Territory'),
    PlaceOption(id: 3, name: 'Lagos'),
  ];

  static const _lgas = {
    1: [
      PlaceOption(id: 11, name: 'Gboko'),
      PlaceOption(id: 12, name: 'Makurdi'),
      PlaceOption(id: 13, name: 'Otukpo'),
    ],
    2: [
      PlaceOption(id: 21, name: 'Abuja Municipal'),
      PlaceOption(id: 22, name: 'Gwagwalada'),
    ],
    3: [
      PlaceOption(id: 31, name: 'Ikeja'),
      PlaceOption(id: 32, name: 'Lagos Island'),
    ],
  };

  static const _towns = {
    11: [PlaceOption(id: 111, name: 'Gboko'), PlaceOption(id: 112, name: 'Yandev')],
    12: [PlaceOption(id: 121, name: 'Makurdi'), PlaceOption(id: 122, name: 'Wadata')],
    13: [PlaceOption(id: 131, name: 'Otukpo')],
    21: [PlaceOption(id: 211, name: 'Garki'), PlaceOption(id: 212, name: 'Wuse')],
    22: [PlaceOption(id: 221, name: 'Gwagwalada')],
    31: [PlaceOption(id: 311, name: 'Ikeja')],
    32: [PlaceOption(id: 321, name: 'Lagos Island')],
  };

  @override
  Future<List<PlaceOption>> states() async {
    await Future<void>.delayed(delay);
    return _states;
  }

  @override
  Future<List<PlaceOption>> lgas(int stateId) async {
    await Future<void>.delayed(delay);
    return _lgas[stateId] ?? const [];
  }

  @override
  Future<List<PlaceOption>> towns(int lgaId, {String search = ''}) async {
    await Future<void>.delayed(delay);
    final all = _towns[lgaId] ?? const <PlaceOption>[];
    final q = search.trim().toLowerCase();
    return [
      for (final t in all)
        if (q.isEmpty || t.name.toLowerCase().contains(q)) t,
    ];
  }
}

/// Records the request and does nothing else. The real endpoint is not
/// defined yet (asked of Chat A).
class MockTownRequestRepository implements TownRequestRepository {
  final List<({int lgaId, String name})> sent = [];

  @override
  Future<void> request({required int lgaId, required String name}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    sent.add((lgaId: lgaId, name: name.trim()));
  }
}
