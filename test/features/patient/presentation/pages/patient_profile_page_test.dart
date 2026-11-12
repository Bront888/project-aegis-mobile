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

    expect(find.text('Profile'), findsNWidgets(2));
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('Patient'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('My orders'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Log out'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('calls logout callback', (tester) async {
    var loggedOut = false;

    await tester.pumpWidget(
      MaterialApp(
        home: PatientProfilePage(
          user: user,
          onLogout: () => loggedOut = true,
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Log out'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    // Nothing happens until the person confirms.
    expect(loggedOut, isFalse);

    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(loggedOut, isTrue);
  });

  testWidgets('cancelling the logout confirmation keeps the session',
      (tester) async {
    var loggedOut = false;

    await tester.pumpWidget(
      MaterialApp(
        home: PatientProfilePage(
          user: user,
          onLogout: () => loggedOut = true,
        ),
      ),
    );

    await tester.scrollUntilVisible(
      find.text('Log out'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(loggedOut, isFalse);
    expect(find.text('Log out?'), findsNothing);
  });

  testWidgets('as a tab, the back arrow calls onBack (never a dead arrow)',
      (tester) async {
    var back = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PatientProfilePage(user: user, onBack: () => back++),
      ),
    );

    await tester.tap(find.byType(BackButton));
    expect(back, 1);
  });

  testWidgets('as a root page with nothing to pop, no back arrow shows',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PatientProfilePage(user: user)),
    );

    expect(find.byType(BackButton), findsNothing);
  });
}
