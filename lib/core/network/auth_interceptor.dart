import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';
import 'session_events.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._secureStorage, {SessionEvents? sessionEvents})
      : _sessionEvents = sessionEvents ?? SessionEvents.instance;

  final SecureStorage _secureStorage;
  final SessionEvents _sessionEvents;

  static const _publicPaths = <String>{
    '/users/login',
    '/users/token',
    '/users/register',
    '/users/register/pharmacist',
    '/users/register/courier',
    '/health',
  };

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

  /// A 401 on a protected endpoint means the stored session is no longer
  /// valid. Clear it once and tell the app so it can return to sign-in.
  /// Public endpoints are excluded so a wrong password at login is still
  /// reported to the login form instead of being treated as an expiry.
  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final isUnauthorized = err.response?.statusCode == 401;
    if (isUnauthorized && !_publicPaths.contains(err.requestOptions.path)) {
      final session = await _secureStorage.readSession();
      if (session != null) {
        await _secureStorage.clearSession();
        _sessionEvents.notifySessionExpired();
      }
    }

    handler.next(err);
  }
}
