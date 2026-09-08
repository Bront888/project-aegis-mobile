import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/pharmacy.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_pharmacy_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/medicine_search_page.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_pharmacy_selection_page.dart';

void main() {
  testWidgets('renders the medicine search foundation', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MedicineSearchPage(),
      ),
    );

    expect(find.text('Find medicine'), findsOneWidget);
    expect(find.text('What medicine do you need?'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Search medicines'), findsOneWidget);
  });

  testWidgets('opens pharmacy selection with the entered medicine name', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MedicineSearchPage()),
    );

    await tester.enterText(find.byType(TextField), 'Paracetamol');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(PatientPharmacySelectionPage), findsOneWidget);
    expect(find.text('Choose a pharmacy'), findsOneWidget);
  });

  testWidgets('requires a medicine name before continuing', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: MedicineSearchPage()),
    );

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.byType(PatientPharmacySelectionPage), findsNothing);
    expect(find.text('Enter a medicine name first.'), findsOneWidget);
  });
}
