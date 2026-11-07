import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/repositories/phone_verification_repository.dart';

/// Real phone verification. The phone and the code travel only in the request
/// body: never in the URL, never logged, never stored.
class PhoneVerificationRepositoryImpl implements PhoneVerificationRepository {
  PhoneVerificationRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<void> sendCode({
    required String phone,
    required PhoneCodePurpose purpose,
  }) async {
    try {
      await _apiClient.dio.post<Object?>(
        '/auth/phone/send-code',
        data: {'phone': phone, 'purpose': purpose.name},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) {
        throw const PhoneRateLimitedException();
      }
      rethrow;
    }
  }

  @override
  Future<void> verify({required String phone, required String code}) async {
    try {
      await _apiClient.dio.post<Object?>(
        '/auth/phone/verify',
        data: {'phone': phone, 'code': code.trim()},
      );
    } on DioException catch (error) {
      switch (error.response?.statusCode) {
        case 400:
        case 401:
          throw const PhoneCodeRejectedException();
        case 429:
          throw const PhoneRateLimitedException();
      }
      rethrow;
    }
  }
}
