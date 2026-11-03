import 'dart:async';

import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';
import 'api_error_message.dart';
import 'session_events.dart';

/// What happened when the app tried to swap its refresh token for new tokens.
enum RefreshOutcome {
  /// New tokens are stored. Retry the request.
  refreshed,

  /// The server refused the refresh token (expired, revoked, already used).
  /// The session is over.
  rejected,

  /// The server could not be asked (offline, timeout, 5xx, rate limited).
  /// The session may still be fine, so the person is NOT logged out.
  unavailable,
}

/// Adds the bearer token, and recovers from an expired access token.
///
/// On a 401 from a protected endpoint it calls `POST /auth/refresh` once,
/// stores the rotated tokens and retries the original request. Several
/// requests failing together share one refresh (single flight), because the
/// refresh token rotates and a second use of the same token would be refused.
///
/// Rules that matter for safety:
/// - the refresh call uses its own bare [Dio], so it can never loop back into
///   this interceptor;
/// - only a server refusal ends the session. A network failure or a 5xx keeps
///   it, so a bad signal never logs a patient out;
/// - a request is retried at most once;
/// - tokens are never logged.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(
    this._secureStorage, {
    SessionEvents? sessionEvents,
    Dio? refreshClient,
    Dio? retryClient,
  })  : _sessionEvents = sessionEvents ?? SessionEvents.instance,
        // ignore: prefer_initializing_formals
        _refreshClient = refreshClient,
        // ignore: prefer_initializing_formals
        _retryClient = retryClient;

  final SecureStorage _secureStorage;
  final SessionEvents _sessionEvents;
  Dio? _refreshClient;
  Dio? _retryClient;

  Future<RefreshOutcome>? _inFlight;

  static const _retriedKey = 'osbront.auth_retried';
  static const refreshPath = '/auth/refresh';

  static const _publicPaths = <String>{
    '/users/login',
    '/users/token',
    '/users/register',
    '/users/register/pharmacist',
    '/users/register/courier',
    '/auth/forgot-password',
    '/auth/reset-password',
    refreshPath,
    '/health',
  };

  /// Called by [ApiClient] once the main client exists, so retries go through
  /// the same client the request came from.
  void attach(Dio client) => _retryClient = client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_publicPaths.contains(options.path)) {
      final session = await _secureStorage.readSession();
      if (session != null) {
        options.headers['Authorization'] =
            '${session.tokenType} ${session.accessToken}';
      }
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;

    // A pharmacist or courier who is not verified yet: show the review
    // screen. This is never a reason to end the session.
    if (isVerificationRequired(err)) {
      _sessionEvents.notifyVerificationRequired();
      handler.next(err);
      return;
    }

    final isUnauthorized = err.response?.statusCode == 401;
    if (!isUnauthorized || _publicPaths.contains(options.path)) {
      handler.next(err);
      return;
    }

    final session = await _secureStorage.readSession();
    if (session == null) {
      handler.next(err);
      return;
    }

    // Already retried with fresh tokens and still refused: the session is
    // genuinely invalid.
    if (options.extra[_retriedKey] == true) {
      await _endSession();
      handler.next(err);
      return;
    }

    final sentWith = options.headers['Authorization'];
    final current = '${session.tokenType} ${session.accessToken}';

    if (sentWith == null || sentWith == current) {
      // The stored token is the one that just failed: refresh it.
      final refreshToken = await _secureStorage.readRefreshToken();
      if (refreshToken == null) {
        // Session from before refresh tokens existed.
        await _endSession();
        handler.next(err);
        return;
      }

      final outcome = await _refreshOnce(refreshToken);
      switch (outcome) {
        case RefreshOutcome.rejected:
          await _endSession();
          handler.next(err);
          return;
        case RefreshOutcome.unavailable:
          handler.next(err);
          return;
        case RefreshOutcome.refreshed:
          break;
      }
    }
    // Otherwise another request already refreshed while this one was in
    // flight, so the stored token is newer: just retry with it.

    await _retry(err, handler);
  }

  Future<void> _retry(DioException err, ErrorInterceptorHandler handler) async {
    final client = _retryClient;
    final options = err.requestOptions;

    // A multipart body is consumed once sent and cannot be replayed. The
    // tokens are fresh now, so the caller's next attempt will work.
    if (client == null || options.data is FormData) {
      handler.next(err);
      return;
    }

    final fresh = await _secureStorage.readSession();
    if (fresh == null) {
      handler.next(err);
      return;
    }

    try {
      final response = await client.fetch<dynamic>(
        options.copyWith(
          headers: {
            ...options.headers,
            'Authorization': '${fresh.tokenType} ${fresh.accessToken}',
          },
          extra: {...options.extra, _retriedKey: true},
        ),
      );
      handler.resolve(response);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Concurrent callers share one refresh.
  Future<RefreshOutcome> _refreshOnce(String refreshToken) {
    final running = _inFlight;
    if (running != null) return running;

    final future = _refresh(refreshToken);
    _inFlight = future;
    unawaited(
      future.whenComplete(() {
        if (identical(_inFlight, future)) _inFlight = null;
      }),
    );
    return future;
  }

  Future<RefreshOutcome> _refresh(String refreshToken) async {
    final client = _refreshClient ??= _bareClient();

    try {
      final response = await client.post<Object?>(
        refreshPath,
        data: {'refresh_token': refreshToken},
        options: Options(
          // Read 4xx answers ourselves instead of getting an exception.
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      final status = response.statusCode ?? 0;
      final data = response.data;

      if (status == 200 && data is Map) {
        final access = data['access_token'];
        final refresh = data['refresh_token'];
        final type = data['token_type'];
        if (access is String &&
            access.isNotEmpty &&
            refresh is String &&
            refresh.isNotEmpty) {
          await _secureStorage.saveRotatedTokens(
            accessToken: access,
            refreshToken: refresh,
            tokenType: type is String && type.isNotEmpty ? type : 'bearer',
          );
          return RefreshOutcome.refreshed;
        }
        // 200 with a body we cannot use: do not log the person out for it.
        return RefreshOutcome.unavailable;
      }

      // Throttled: the token may still be fine.
      if (status == 429) return RefreshOutcome.unavailable;

      // 400, 401, 403, 422: the server does not accept this refresh token.
      return RefreshOutcome.rejected;
    } on DioException {
      return RefreshOutcome.unavailable;
    } catch (_) {
      return RefreshOutcome.unavailable;
    }
  }

  Dio _bareClient() {
    final base = _retryClient?.options;
    return Dio(
      BaseOptions(
        baseUrl: base?.baseUrl ?? '',
        connectTimeout: base?.connectTimeout ?? const Duration(seconds: 60),
        receiveTimeout: base?.receiveTimeout ?? const Duration(seconds: 60),
        sendTimeout: base?.sendTimeout ?? const Duration(seconds: 60),
        headers: const {'Content-Type': 'application/json'},
      ),
    );
  }

  Future<void> _endSession() async {
    final session = await _secureStorage.readSession();
    if (session != null) {
      await _secureStorage.clearSession();
      _sessionEvents.notifySessionExpired();
    }
  }
}
