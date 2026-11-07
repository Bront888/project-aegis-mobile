import '../../domain/repositories/phone_verification_repository.dart';

/// For tests and demos only: accepts the code `123456`.
class MockPhoneVerificationRepository implements PhoneVerificationRepository {
  const MockPhoneVerificationRepository();

  @override
  Future<void> sendCode({
    required String phone,
    required PhoneCodePurpose purpose,
  }) async {}

  @override
  Future<void> verify({required String phone, required String code}) async {
    if (code.trim() != '123456') throw const PhoneCodeRejectedException();
  }
}
