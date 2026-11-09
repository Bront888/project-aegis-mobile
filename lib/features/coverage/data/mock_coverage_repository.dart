import '../domain/coverage.dart';

/// Demo towns, for tests and demos only.
class MockCoverageRepository implements CoverageRepository {
  MockCoverageRepository({
    List<Town>? towns,
    this.delay = const Duration(milliseconds: 250),
  }) : _towns = towns ??
            const [
              Town(town: 'gboko', displayName: 'Gboko'),
              Town(town: 'makurdi', displayName: 'Makurdi'),
              Town(town: 'otukpo', displayName: 'Otukpo'),
            ];

  final List<Town> _towns;
  final Duration delay;

  @override
  Future<List<Town>> towns() async {
    await Future<void>.delayed(delay);
    return _towns;
  }

  @override
  Future<bool> covered(String town) async {
    final wanted = town.trim().toLowerCase();
    return _towns.any((t) => t.town == wanted);
  }
}
