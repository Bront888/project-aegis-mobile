import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_orders_page.dart';

void main() {
  testWidgets('renders the patient orders empty state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PatientOrdersPage(),
      ),
    );

    expect(find.text('My orders'), findsOneWidget);
    expect(find.text('No orders yet'), findsOneWidget);
    expect(
      find.text('Your medicine orders and their status will appear here.'),
      findsOneWidget,
    );
  });
}
