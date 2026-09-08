import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_care_page.dart';

void main() {
  testWidgets('renders patient care foundation', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PatientCarePage(),
      ),
    );

    expect(find.text('Care & follow-up'), findsOneWidget);
    expect(find.text('Your care journey'), findsOneWidget);
    expect(
      find.text('Care plans, follow-ups, and health updates will appear here.'),
      findsOneWidget,
    );
  });
}
