import '../domain/coverage.dart';

/// Demo towns, for tests and demos only.
class MockCoverageRepository implements CoverageRepository {
  MockCoverageRepository({
    List<Town>? towns,
    this.delay = const Duration(milliseconds: 250),
  }) : _towns = towns ??
            const [
              Town(town: 'gboko', displayName: 'Gboko', id: 111),
              Town(town: 'makurdi', displayName: 'Makurdi', id: 121),
              Town(town: 'otukpo', displayName: 'Otukpo', id: 131),
            ];

  final List<Town> _towns;
  final Duration delay;

  @override
  Future<List<Town>> towns() async {
    await Future<void>.delayed(delay);
    return _towns;
  }

  @override
  Future<bool> covered(Town town) async {
    final wanted = town.displayName.trim().toLowerCase();
    return _towns.any(
      (t) => town.id != null ? t.id == town.id : t.town == wanted,
    );
  }
}
