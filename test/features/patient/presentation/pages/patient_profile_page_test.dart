import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_profile_page.dart';

void main() {
  const user = AuthenticatedUser(
    id: 42,
    fullName: 'Ada Lovelace',
    email: 'ada@example.com',
    phoneNumber: '+2348012345678',
    role: UserRole.patient,
    accessToken: 'token',
    tokenType: 'bearer',
  );

  testWidgets('renders patient profile details', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PatientProfilePage(user: user),
      ),
    );

    expect(find.text('My profile'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsNWidgets(2));
    expect(find.text('Patient account'), findsOneWidget);
    expect(find.text('ada@example.com'), findsOneWidget);
    expect(find.text('+2348012345678'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('Patient'), findsOneWidget);
  });
}
