import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/town_store.dart';
import 'package:project_aegis_mobile/features/patient/data/models/pharmacy_model.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/pharmacy.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_pharmacy_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/widgets/home_cards.dart';

const _grace = Pharmacy(id: 1, name: 'Grace Pharmacy', city: 'Otukpo', isOpen: true);
const _ochi = Pharmacy(id: 2, name: 'Ochi Meds', city: 'Otukpo', isOpen: false);
const _unity = Pharmacy(id: 3, name: 'Unity Health', city: 'Otukpo');
const _lagos = Pharmacy(id: 4, name: 'Lekki Care', city: 'Lagos', isOpen: true);

class _Fake implements PatientPharmacyRepository {
  _Fake(this.result);
  final List<Pharmacy> result;

  @override
  Future<List<Pharmacy>> getPharmacies() async => result;
}

void main() {
  group('ActivePharmaciesCard.pick', () {
    test('keeps only the chosen town, open ones first, at most three', () {
      final picked = ActivePharmaciesCard.pick(
        [_ochi, _lagos, _unity, _grace],
        townName: 'Otukpo',
      );
      expect(picked.map((p) => p.id), [1, 3, 2]);
    });

    test('with no town chosen lists everyone', () {
      final picked = ActivePharmaciesCard.pick([_ochi, _lagos, _grace]);
      expect(picked.map((p) => p.id), [1, 4, 2]);
    });

    test('a town nobody is in gives an empty list, not other towns', () {
      expect(
        ActivePharmaciesCard.pick([_grace, _lagos], townName: 'Gboko'),
        isEmpty,
      );
    });
  });

  test('the pharmacy model reads is_open and tolerates its absence', () {
    final open = PharmacyModel.fromJson(
      {'id': 1, 'name': 'A', 'city': 'B', 'is_open': true},
    );
    final unknown = PharmacyModel.fromJson({'id': 2, 'name': 'A', 'city': 'B'});
    expect(open.isOpen, isTrue);
    expect(unknown.isOpen, isNull);
  });

  testWidgets('the pharmacies card shows Open and Closed labels', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ActivePharmaciesCard(
            repository: _Fake([_grace, _ochi]),
            towns: TownStore(),
            onSeeAll: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Grace Pharmacy'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
  });

  testWidgets('with no town chosen the card lists the pharmacies',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ActivePharmaciesCard(
            repository: _Fake([_lagos]),
            towns: TownStore(),
            onSeeAll: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lekki Care'), findsOneWidget);
  });
}
