import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/repositories/password_recovery_repository.dart';

/// Real account recovery (contract update #1).
///
/// - `POST /auth/forgot-password {email}` always answers 200, whether or not
///   the account exists, so nothing here can reveal that either.
/// - `POST /auth/reset-password {email, code, new_password}` answers 400 for a
///   wrong, expired or locked code (the server locks a code after 5 wrong
///   tries) and 429 when throttled.
///
/// The code and password are only ever in the request body: never in the URL,
/// never logged, never stored.
class PasswordRecoveryRepositoryImpl implements PasswordRecoveryRepository {
  PasswordRecoveryRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<void> requestReset({required String email}) async {
    try {
      await _apiClient.dio.post<Object?>(
        '/auth/forgot-password',
        data: {'email': email.trim()},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) {
        throw const ResetRateLimitedException();
      }
      rethrow;
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _apiClient.dio.post<Object?>(
        '/auth/reset-password',
        data: {
          'email': email.trim(),
          'code': code.trim(),
          'new_password': newPassword,
        },
      );
    } on DioException catch (error) {
      switch (error.response?.statusCode) {
        case 400:
          throw const InvalidResetCodeException();
        case 429:
          throw const ResetRateLimitedException();
      }
      rethrow;
    }
  }
}
