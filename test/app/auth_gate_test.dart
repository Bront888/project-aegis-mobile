import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/app/auth_gate.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/core/storage/secure_storage.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/guest/presentation/pages/guest_entry_page.dart';

class _FakeFlutterSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> read({required String key, Map<String, String>? options}) async {
    return _values[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    Map<String, String>? options,
  }) async {
    if (value == null) {
      _values.remove(key);
      return;
    }

    _values[key] = value;
  }

  @override
  Future<void> deleteAll({Map<String, String>? options}) async {
    _values.clear();
  }
}

void main() {
  late _FakeFlutterSecureStorage fakeStorage;
  late SecureStorage secureStorage;

  const user = AuthenticatedUser(
    id: 1,
    fullName: 'Test User',
    email: 'test@example.com',
    phoneNumber: '08000000000',
    role: UserRole.patient,
    accessToken: 'token',
    tokenType: 'bearer',
  );

  setUp(() async {
    fakeStorage = _FakeFlutterSecureStorage();
    secureStorage = SecureStorage(storage: fakeStorage);
    await secureStorage.saveSession(
      userId: user.id,
      fullName: user.fullName,
      email: user.email,
      phoneNumber: user.phoneNumber,
      role: user.role.name,
      accessToken: user.accessToken,
      tokenType: user.tokenType,
    );
  });

  Widget testApp() {
    return MaterialApp(
      theme: AppTheme.light(),
      home: AuthGate(secureStorage: secureStorage),
    );
  }

  testWidgets('restores an authenticated session to the role destination',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pump();

    expect(find.text('Patient Home'), findsOneWidget);
    expect(find.text('/patient'), findsOneWidget);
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

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pump();

    expect(find.byType(GuestEntryPage), findsOneWidget);
    expect(await secureStorage.readSession(), isNull);
  });
}
