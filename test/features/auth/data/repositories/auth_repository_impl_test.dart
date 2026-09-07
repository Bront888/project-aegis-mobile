import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/core/storage/secure_storage.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/auth_repository_impl.dart';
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
  late Dio dio;
  late SecureStorage secureStorage;
  late AuthRepositoryImpl repository;
  late RequestOptions? lastRequest;

  setUp(() {
    lastRequest = null;
    dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          lastRequest = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: {
                'id': 7,
                'full_name': 'Test Patient',
                'email': 'patient@example.com',
                'phone_number': '08000000000',
                'role': 'patient',
                'access_token': 'access-token',
                'token_type': 'bearer',
              },
            ),
          );
        },
      ),
    );

    secureStorage = SecureStorage(storage: _FakeFlutterSecureStorage());
    repository = AuthRepositoryImpl(ApiClient(client: dio), secureStorage);
  });

  test('login sends credentials and role, then persists the session', () async {
    final user = await repository.login(
      email: 'patient@example.com',
      password: 'password123',
      role: UserRole.patient.name,
    );

    expect(lastRequest?.path, '/users/login');
    expect(lastRequest?.data, {
      'email': 'patient@example.com',
      'password': 'password123',
      'role': 'patient',
    });
    expect(user.id, 7);
    expect(user.role, UserRole.patient);

    final storedUser = await secureStorage.readSession();
    expect(storedUser, isNotNull);
    expect(storedUser!.accessToken, 'access-token');
    expect(storedUser.email, 'patient@example.com');
  });

  test('logout clears the persisted session', () async {
    await secureStorage.saveSession(
      userId: 7,
      fullName: 'Test Patient',
      email: 'patient@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'access-token',
      tokenType: 'bearer',
    );

    await repository.logout();

    expect(await secureStorage.readSession(), isNull);
  });

  test('registerPatient sends the patient registration payload', () async {
    await repository.registerPatient(
      fullName: 'Test Patient',
      email: 'patient@example.com',
      phoneNumber: '08000000000',
      password: 'password123',
    );

    expect(lastRequest?.path, '/users/register');
    expect(lastRequest?.data, {
      'full_name': 'Test Patient',
      'email': 'patient@example.com',
      'phone_number': '08000000000',
      'password': 'password123',
    });
  });

  test('registerPharmacist forwards the supplied registration data', () async {
    final data = <String, dynamic>{
      'full_name': 'Test Pharmacist',
      'email': 'pharmacist@example.com',
      'pcn_number': 'PCN-123',
    };

    await repository.registerPharmacist(data: data);

    expect(lastRequest?.path, '/users/register/pharmacist');
    expect(lastRequest?.data, same(data));
  });

  test('registerCourier forwards the supplied registration data', () async {
    final data = <String, dynamic>{
      'full_name': 'Test Courier',
      'email': 'courier@example.com',
      'vehicle_type': 'motorcycle',
    };

    await repository.registerCourier(data: data);

    expect(lastRequest?.path, '/users/register/courier');
    expect(lastRequest?.data, same(data));
  });
}
