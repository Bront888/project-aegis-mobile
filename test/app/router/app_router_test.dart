import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/router/app.router.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_home_page.dart';

void main() {
  const baseUser = AuthenticatedUser(
    id: 1,
    fullName: 'Test User',
    email: 'test@example.com',
    phoneNumber: '08000000000',
    role: UserRole.patient,
    accessToken: 'token',
    tokenType: 'bearer',
  );

  Future<void> pumpRoleHome(WidgetTester tester, UserRole role) async {
    final user = AuthenticatedUser(
      id: baseUser.id,
      fullName: baseUser.fullName,
      email: baseUser.email,
      phoneNumber: baseUser.phoneNumber,
      role: role,
      accessToken: baseUser.accessToken,
      tokenType: baseUser.tokenType,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AppRouter.authenticatedHome(
          user: user,
          onLogout: () {},
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('routes patient to patient destination', (tester) async {
    await pumpRoleHome(tester, UserRole.patient);

    expect(find.byType(PatientHomePage), findsOneWidget);
    expect(find.text('OSBRONT'), findsOneWidget);
    expect(find.text('Welcome Test'), findsOneWidget);
  });

  testWidgets('routes pharmacist to pharmacist destination', (tester) async {
    await pumpRoleHome(tester, UserRole.pharmacist);

    expect(find.text('Welcome Test'), findsOneWidget);
    expect(find.text('Pharmacist'), findsOneWidget);
    expect(find.text('Manage orders'), findsOneWidget);
  });

  testWidgets('routes courier to courier destination', (tester) async {
    await pumpRoleHome(tester, UserRole.courier);

    expect(find.text('Welcome Test'), findsOneWidget);
    expect(find.text('Courier'), findsOneWidget);
    expect(find.text('My deliveries'), findsOneWidget);
  });

  testWidgets('routes admin to admin console', (tester) async {
    await pumpRoleHome(tester, UserRole.admin);

    expect(find.text('Welcome Test'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Manage users'), findsOneWidget);
  });

  test('allows a role to access only its authorized route', () {
    for (final role in UserRole.values) {
      final authorizedRoute = AppRouter.authorizedRoute(role);

      expect(
        AppRouter.canAccessRoute(role: role, route: authorizedRoute),
        isTrue,
      );

      for (final otherRole in UserRole.values) {
        if (otherRole == role) continue;

        final otherRoute = AppRouter.authorizedRoute(otherRole);
        expect(
          AppRouter.canAccessRoute(role: role, route: otherRoute),
          isFalse,
        );
      }
    }
  });

  test('denies protected routes without an authenticated user', () {
    for (final role in UserRole.values) {
      final route = AppRouter.authorizedRoute(role);

      expect(
        AppRouter.canAccessAuthenticated(user: null, route: route),
        isFalse,
      );
    }
  });

  test('allows only the authenticated user role route', () {
    for (final role in UserRole.values) {
      final user = AuthenticatedUser(
        id: baseUser.id,
        fullName: baseUser.fullName,
        email: baseUser.email,
        phoneNumber: baseUser.phoneNumber,
        role: role,
        accessToken: baseUser.accessToken,
        tokenType: baseUser.tokenType,
      );

      for (final targetRole in UserRole.values) {
        final route = AppRouter.authorizedRoute(targetRole);
        final expected = role == targetRole;

        expect(
          AppRouter.canAccessAuthenticated(user: user, route: route),
          expected,
        );
      }
    }
  });
}
