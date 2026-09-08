import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/medicine_search_page.dart';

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
}
