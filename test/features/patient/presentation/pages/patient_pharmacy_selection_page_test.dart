import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/pharmacy.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_pharmacy_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_order_entry_page.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_pharmacy_selection_page.dart';

void main() {
  testWidgets('renders available pharmacies', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientPharmacySelectionPage(
          medicineName: 'Paracetamol',
          repository: _FakePharmacyRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a pharmacy'), findsOneWidget);
    expect(find.text('HealthPlus Pharmacy'), findsOneWidget);
    expect(find.text('Lagos'), findsOneWidget);
  });

  testWidgets('opens order entry for the selected pharmacy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientPharmacySelectionPage(
          medicineName: 'Paracetamol',
          repository: _FakePharmacyRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('HealthPlus Pharmacy'));
    await tester.pumpAndSettle();

    expect(find.byType(PatientOrderEntryPage), findsOneWidget);
    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('HealthPlus Pharmacy'), findsOneWidget);
  });

  testWidgets('renders an empty pharmacy state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientPharmacySelectionPage(
          medicineName: 'Paracetamol',
          repository: _EmptyPharmacyRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No pharmacies available'), findsOneWidget);
  });
}

class _FakePharmacyRepository implements PatientPharmacyRepository {
  @override
  Future<List<Pharmacy>> getPharmacies() async => const [
        Pharmacy(id: 1, name: 'HealthPlus Pharmacy', city: 'Lagos'),
      ];
}

class _EmptyPharmacyRepository implements PatientPharmacyRepository {
  @override
  Future<List<Pharmacy>> getPharmacies() async => const [];
}
