import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/auth_interceptor.dart';
import 'package:project_aegis_mobile/core/network/session_events.dart';
import 'package:project_aegis_mobile/core/storage/secure_storage.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';

class _MemoryStorage extends FlutterSecureStorage {
  final Map<String, String> values = {};

  @override
  Future<String?> read({
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    required String key,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async =>
      values[key];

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
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> deleteAll({
    AndroidOptions? aOptions,
    AppleOptions? iOptions,
    LinuxOptions? lOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
    WebOptions? webOptions,
  }) async =>
      values.clear();
}

/// Answers by path. Records every call so tests can count and inspect them.
class _Server implements HttpClientAdapter {
  final List<RequestOptions> calls = [];

  /// Access tokens the server currently accepts.
  Set<String> validAccessTokens = {'new-access'};

  /// What `/auth/refresh` answers.
  ResponseBody Function(RequestOptions) onRefresh = (_) => _json(
        200,
        {
          'access_token': 'new-access',
          'refresh_token': 'new-refresh',
          'token_type': 'bearer',
        },
      );

  Completer<void>? refreshGate;

  int count(String path) => calls.where((c) => c.path == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);

    if (options.path == '/auth/refresh') {
      if (refreshGate != null) await refreshGate!.future;
      return onRefresh(options);
    }

    final header = options.headers['Authorization'] as String?;
    final token = header?.split(' ').last;
    if (token != null && validAccessTokens.contains(token)) {
      return _json(200, {'ok': true, 'path': options.path});
    }
    return _json(401, {'detail': 'Could not validate credentials'});
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

void main() {
  late _MemoryStorage backing;
  late SecureStorage storage;
  late _Server server;
  late SessionEvents events;
  late Dio dio;
  late int expired;
  late int verification;

  Future<void> signIn({String? refresh = 'old-refresh'}) =>
      storage.saveSession(
        userId: 1,
        fullName: 'Test User',
        email: 'test@example.com',
        phoneNumber: '08000000000',
        role: UserRole.patient.name,
        accessToken: 'old-access',
        tokenType: 'bearer',
        refreshToken: refresh,
      );

  setUp(() {
    backing = _MemoryStorage();
    storage = SecureStorage(storage: backing);
    server = _Server();
    events = SessionEvents();
    expired = 0;
    verification = 0;
    events.onSessionExpired.listen((_) => expired++);
    events.onVerificationRequired.listen((_) => verification++);

    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = server;
    final bare = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = server;
    dio.interceptors.add(
      AuthInterceptor(
        storage,
        sessionEvents: events,
        refreshClient: bare,
      )..attach(dio),
    );
  });

  test('an expired token is refreshed and the request is retried', () async {
    await signIn();

    final response = await dio.get<Object?>('/orders');

    expect(response.statusCode, 200);
    expect(server.count('/auth/refresh'), 1);
    expect(server.count('/orders'), 2, reason: 'once refused, once retried');
    expect(expired, 0);
  });

  test('the rotated refresh token replaces the old one', () async {
    await signIn();

    await dio.get<Object?>('/orders');

    expect(await storage.readRefreshToken(), 'new-refresh');
    expect((await storage.readSession())!.accessToken, 'new-access');
  });

  test('the refresh call carries the refresh token, not the bearer', () async {
    await signIn();

    await dio.get<Object?>('/orders');

    final refresh = server.calls.firstWhere((c) => c.path == '/auth/refresh');
    expect(refresh.data, {'refresh_token': 'old-refresh'});
    expect(refresh.headers.containsKey('Authorization'), isFalse);
  });

  test('requests that fail together share one refresh', () async {
    await signIn();
    server.refreshGate = Completer<void>();

    final futures = [
      dio.get<Object?>('/orders'),
      dio.get<Object?>('/care/updates'),
      dio.get<Object?>('/users/me'),
    ];
    await Future<void>.delayed(const Duration(milliseconds: 50));
    server.refreshGate!.complete();
    final responses = await Future.wait(futures);

    expect(responses.every((r) => r.statusCode == 200), isTrue);
    expect(server.count('/auth/refresh'), 1,
        reason: 'the refresh token rotates, so it can only be used once');
    expect(expired, 0);
  });

  test('a refused refresh token ends the session', () async {
    await signIn();
    server.onRefresh = (_) => _json(401, {'detail': 'Invalid refresh token'});

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(await storage.readSession(), isNull);
    expect(expired, 1);
  });

  test('being offline during refresh does NOT log the person out', () async {
    await signIn();
    server.onRefresh = (o) => throw DioException(
          requestOptions: o,
          type: DioExceptionType.connectionError,
        );

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(await storage.readSession(), isNotNull);
    expect(await storage.readRefreshToken(), 'old-refresh');
    expect(expired, 0);
  });

  test('a server error during refresh does NOT log the person out', () async {
    await signIn();
    server.onRefresh = (_) => _json(503, {'detail': 'sleeping'});

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(await storage.readSession(), isNotNull);
    expect(expired, 0);
  });

  test('being rate limited during refresh does NOT log the person out', () async {
    await signIn();
    server.onRefresh = (_) => _json(429, {'detail': 'slow down'});

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(await storage.readSession(), isNotNull);
    expect(expired, 0);
  });

  test('a refresh answer without tokens does not log the person out', () async {
    await signIn();
    server.onRefresh = (_) => _json(200, {'unexpected': true});

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(await storage.readSession(), isNotNull);
    expect(expired, 0);
  });

  test('a session saved before refresh tokens existed ends on a 401', () async {
    await signIn(refresh: null);

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(server.count('/auth/refresh'), 0);
    expect(await storage.readSession(), isNull);
    expect(expired, 1);
  });

  test('a request is retried only once', () async {
    await signIn();
    // Refresh "succeeds" but the new token is still refused.
    server.validAccessTokens = {};

    await expectLater(
      dio.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(server.count('/orders'), 2);
    expect(server.count('/auth/refresh'), 1);
    expect(expired, 1);
  });

  test('a stale request just retries with the newer stored token', () async {
    await signIn();
    // Another request already refreshed while this one was in flight.
    await storage.saveRotatedTokens(
      accessToken: 'new-access',
      refreshToken: 'new-refresh',
      tokenType: 'bearer',
    );

    final response = await dio.get<Object?>(
      '/orders',
      options: Options(headers: {'Authorization': 'bearer old-access'}),
    );

    expect(response.statusCode, 200);
    expect(server.count('/auth/refresh'), 0);
  });

  test('login and other public endpoints never trigger a refresh', () async {
    await signIn();

    await expectLater(
      dio.post<Object?>('/users/login', data: {'email': 'a@b.c'}),
      throwsA(isA<DioException>()),
    );

    expect(server.count('/auth/refresh'), 0);
    expect(await storage.readSession(), isNotNull);
    expect(expired, 0);
  });

  test('"Professional verification required" never logs out', () async {
    await signIn();
    final client = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = _Always403();
    client.interceptors.add(
      AuthInterceptor(storage, sessionEvents: events)..attach(client),
    );

    await expectLater(
      client.get<Object?>('/orders'),
      throwsA(isA<DioException>()),
    );
    await Future<void>.delayed(Duration.zero);

    expect(verification, 1);
    expect(expired, 0);
    expect(await storage.readSession(), isNotNull);
  });

  test('the refresh token is not part of the user object', () async {
    await signIn();

    final user = (await storage.readSession())!;

    expect(user.toString(), isNot(contains('old-refresh')));
    expect(user.accessToken, 'old-access');
  });
}

class _Always403 implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      _json(403, {'detail': 'Professional verification required'});

  @override
  void close({bool force = false}) {}
}
