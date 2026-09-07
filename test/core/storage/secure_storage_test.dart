import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/storage/secure_storage.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';

class _FakeFlutterSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> read({
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    required String key,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    return _values[key];
  }

  @override
  Future<void> write({
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    required String key,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    required String? value,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    if (value == null) {
      _values.remove(key);
      return;
    }

    _values[key] = value;
  }

  @override
  Future<void> deleteAll({
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async {
    _values.clear();
  }
}

void main() {
  late _FakeFlutterSecureStorage fakeStorage;
  late SecureStorage storage;

  setUp(() {
    fakeStorage = _FakeFlutterSecureStorage();
    storage = SecureStorage(storage: fakeStorage);
  });

  test('saves and restores a complete authenticated session', () async {
    await storage.saveSession(
      userId: 42,
      fullName: 'Test User',
      email: 'test@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'token',
      tokenType: 'bearer',
    );

    final user = await storage.readSession();

    expect(user, isNotNull);
    expect(user!.id, 42);
    expect(user.fullName, 'Test User');
    expect(user.email, 'test@example.com');
    expect(user.phoneNumber, '08000000000');
    expect(user.role, UserRole.patient);
    expect(user.accessToken, 'token');
    expect(user.tokenType, 'bearer');
  });

  test('returns null when a session field is missing', () async {
    await fakeStorage.write(key: 'auth.access_token', value: 'token');

    final user = await storage.readSession();

    expect(user, isNull);
  });

  test('clears an invalid session with an invalid user id', () async {
    await storage.saveSession(
      userId: 42,
      fullName: 'Test User',
      email: 'test@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'token',
      tokenType: 'bearer',
    );
    await fakeStorage.write(key: 'auth.user_id', value: 'not-an-id');

    final user = await storage.readSession();

    expect(user, isNull);
    expect(fakeStorage._values, isEmpty);
  });

  test('clears an invalid session with an unknown role', () async {
    await storage.saveSession(
      userId: 42,
      fullName: 'Test User',
      email: 'test@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'token',
      tokenType: 'bearer',
    );
    await fakeStorage.write(key: 'auth.role', value: 'unknown');

    final user = await storage.readSession();

    expect(user, isNull);
    expect(fakeStorage._values, isEmpty);
  });

  test('clearSession removes the stored session', () async {
    await storage.saveSession(
      userId: 42,
      fullName: 'Test User',
      email: 'test@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'token',
      tokenType: 'bearer',
    );

    await storage.clearSession();

    expect(await storage.readSession(), isNull);
    expect(fakeStorage._values, isEmpty);
  });
}
