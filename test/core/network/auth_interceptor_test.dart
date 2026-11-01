import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/network/auth_interceptor.dart';
import 'package:project_aegis_mobile/core/network/session_events.dart';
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
  late SecureStorage storage;
  late AuthInterceptor interceptor;

  setUp(() {
    storage = SecureStorage(storage: _FakeFlutterSecureStorage());
    interceptor = AuthInterceptor(storage);
  });

  test('adds bearer authorization header for authenticated requests', () async {
    await storage.saveSession(
      userId: 1,
      fullName: 'Test User',
      email: 'test@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'access-token',
      tokenType: 'bearer',
    );

    final options = RequestOptions(path: '/orders');
    var continued = false;

    await interceptor.onRequest(
      options,
      _RecordingRequestHandler(onNext: () => continued = true),
    );

    expect(options.headers['Authorization'], 'bearer access-token');
    expect(continued, isTrue);
  });

  test('does not add authorization to public endpoints', () async {
    await storage.saveSession(
      userId: 1,
      fullName: 'Test User',
      email: 'test@example.com',
      phoneNumber: '08000000000',
      role: UserRole.patient.name,
      accessToken: 'access-token',
      tokenType: 'bearer',
    );

    final options = RequestOptions(path: '/users/login');

    await interceptor.onRequest(
      options,
      _RecordingRequestHandler(),
    );

    expect(options.headers.containsKey('Authorization'), isFalse);
  });

  group('401 handling', () {
    late SessionEvents events;
    late AuthInterceptor sessionInterceptor;
    late int expiredCount;

    setUp(() {
      events = SessionEvents();
      expiredCount = 0;
      events.onSessionExpired.listen((_) => expiredCount++);
      sessionInterceptor = AuthInterceptor(storage, sessionEvents: events);
    });

    Future<void> saveSession() => storage.saveSession(
          userId: 1,
          fullName: 'Test User',
          email: 'test@example.com',
          phoneNumber: '08000000000',
          role: UserRole.patient.name,
          accessToken: 'access-token',
          tokenType: 'bearer',
        );

    test('clears the session and signals expiry on a protected 401', () async {
      await saveSession();
      var forwarded = false;

      await sessionInterceptor.onError(
        _responseError('/orders', 401),
        _RecordingErrorHandler(onNext: () => forwarded = true),
      );
      await Future<void>.delayed(Duration.zero);

      expect(await storage.readSession(), isNull);
      expect(expiredCount, 1);
      expect(forwarded, isTrue);
    });

    test('keeps the session when login itself returns 401', () async {
      await saveSession();
      var forwarded = false;

      await sessionInterceptor.onError(
        _responseError('/users/login', 401),
        _RecordingErrorHandler(onNext: () => forwarded = true),
      );
      await Future<void>.delayed(Duration.zero);

      expect(await storage.readSession(), isNotNull);
      expect(expiredCount, 0);
      expect(forwarded, isTrue);
    });

    test('does not signal expiry when there is no stored session', () async {
      var forwarded = false;

      await sessionInterceptor.onError(
        _responseError('/orders', 401),
        _RecordingErrorHandler(onNext: () => forwarded = true),
      );
      await Future<void>.delayed(Duration.zero);

      expect(expiredCount, 0);
      expect(forwarded, isTrue);
    });

    test('ignores errors that are not 401', () async {
      await saveSession();

      await sessionInterceptor.onError(
        _responseError('/orders', 500),
        _RecordingErrorHandler(),
      );
      await Future<void>.delayed(Duration.zero);

      expect(await storage.readSession(), isNotNull);
      expect(expiredCount, 0);
    });
  });
}

DioException _responseError(String path, int statusCode) {
  final options = RequestOptions(path: path);
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: statusCode),
  );
}

class _RecordingErrorHandler extends ErrorInterceptorHandler {
  _RecordingErrorHandler({this.onNext});

  final void Function()? onNext;

  @override
  void next(DioException err) {
    onNext?.call();
  }
}

class _RecordingRequestHandler extends RequestInterceptorHandler {
  _RecordingRequestHandler({this.onNext});

  final void Function()? onNext;

  @override
  void next(RequestOptions request) {
    onNext?.call();
  }
}
