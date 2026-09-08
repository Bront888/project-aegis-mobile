import 'package:dio/dio.dart';

import '../storage/secure_storage.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._secureStorage);

  final SecureStorage _secureStorage;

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
}
