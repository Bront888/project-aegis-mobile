import 'package:flutter/material.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/osbront_bottom_nav.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/auth_gate.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/core/network/session_events.dart';
import 'package:project_aegis_mobile/core/storage/secure_storage.dart';
import 'package:project_aegis_mobile/features/auth/data/models/authenticated_user_model.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/guest/presentation/pages/guest_entry_page.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_care_update.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_care_repository.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_home_page.dart';

void main() {
  final secureStorage = _FakeSecureStorage();
  final patientOrdersRepository = _FakePatientOrdersRepository();
  final patientCareRepository = _FakePatientCareRepository();

  setUp(() {
    secureStorage.session = _authenticatedSession();
  });

  Widget testApp() {
    return MaterialApp(
      theme: AppTheme.light(),
      home: AuthGate(
        secureStorage: secureStorage,
        patientOrdersRepository: patientOrdersRepository,
        patientCareRepository: patientCareRepository,
      ),
    );
  }

  testWidgets('restores an authenticated session to the role destination',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pump();

    expect(find.byType(PatientHomePage), findsOneWidget);
    expect(find.text('OSBRONT'), findsOneWidget);
  });

  testWidgets('shows guest entry when no session exists', (tester) async {
    await secureStorage.clearSession();

    await tester.pumpWidget(testApp());
    await tester.pump();

    expect(find.byType(GuestEntryPage), findsOneWidget);
  });

  testWidgets('logout clears the session and returns to guest entry',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pump();

    expect(find.byType(PatientHomePage), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(OsbrontBottomNav),
        matching: find.text('Profile'),
      ),
    );
    await tester.pump();

    // The Profile tab opens the Profile page.
    expect(find.widgetWithText(AppBar, 'Profile'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Log out'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    // Logging out asks for confirmation first.
    expect(find.text('Log out?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(GuestEntryPage), findsOneWidget);
  });

  testWidgets('an expired session returns to sign-in with an explanation',
      (tester) async {
    final events = SessionEvents();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AuthGate(
          secureStorage: secureStorage,
          sessionEvents: events,
          patientOrdersRepository: patientOrdersRepository,
          patientCareRepository: patientCareRepository,
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PatientHomePage), findsOneWidget);

    events.notifySessionExpired();
    await tester.pumpAndSettle();

    // Sign-in is pushed on top of the guest entry page, so that page is
    // offstage. Look offstage too, which also proves the old home is gone
    // rather than just hidden.
    expect(find.byType(PatientHomePage, skipOffstage: false), findsNothing);
    expect(find.byType(GuestEntryPage, skipOffstage: false), findsOneWidget);
    expect(secureStorage.session, isNull);
    expect(
      find.text('Your session expired. Please sign in again.'),
      findsOneWidget,
    );
    // Sign-in opens straight away.
    expect(find.text('Continue as'), findsOneWidget);
  });
}

Map<String, dynamic> _authenticatedSession() {
  return {
    'id': 1,
    'full_name': 'Test User',
    'email': 'test@example.com',
    'phone_number': '08000000000',
    'role': 'patient',
    'access_token': 'token',
    'token_type': 'bearer',
  };
}

class _FakePatientOrdersRepository implements PatientOrdersRepository {
  @override
  Future<List<PatientOrder>> getMyOrders() async => const [];

  @override
  Future<PatientOrder> getOrder(int orderId) async => const PatientOrder(
        id: 1,
        medicineName: 'Test medicine',
        quantity: 1,
        status: 'pending',
      );
}

class _FakePatientCareRepository implements PatientCareRepository {
  @override
  Future<List<PatientCareUpdate>> getUpdates() async => const [];
}

class _FakeSecureStorage implements SecureStorage {
  Map<String, dynamic>? session = _authenticatedSession();

  @override
  Future<void> saveSession({
    required int userId,
    required String fullName,
    required String email,
    required String phoneNumber,
    String? profilePicture,
    required String role,
    required String accessToken,
    required String tokenType,
    String? refreshToken,
  }) async {
    session = {
      'id': userId,
      'full_name': fullName,
      'email': email,
      'phone_number': phoneNumber,
      'profile_picture': ?profilePicture,
      'role': role,
      'access_token': accessToken,
      'token_type': tokenType,
    };
  }

  @override
  Future<AuthenticatedUser?> readSession() async {
    final data = session;
    if (data == null) return null;

    return AuthenticatedUserModel.fromJson(data);
  }

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> saveRotatedTokens({
    required String accessToken,
    required String refreshToken,
    required String tokenType,
  }) async {}

  @override
  Future<void> clearSession() async {
    session = null;
  }
}
