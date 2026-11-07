/// Why a code is being sent.
enum PhoneCodePurpose { verify, reset }

/// SMS codes for phone sign-in (contract update #9, A).
///
/// `POST /auth/phone/send-code` always answers the same, whether or not the
/// number exists, so the app cannot reveal an account either.
abstract class PhoneVerificationRepository {
  /// Asks for a 6-digit code to be texted to [phone] (E.164).
  Future<void> sendCode({
    required String phone,
    required PhoneCodePurpose purpose,
  });

  /// Marks [phone] as verified with the code from the SMS.
  Future<void> verify({required String phone, required String code});
}

/// The code is wrong, expired or locked (5 wrong tries lock it).
class PhoneCodeRejectedException implements Exception {
  const PhoneCodeRejectedException();
}

/// Too many codes or attempts for now (429).
class PhoneRateLimitedException implements Exception {
  const PhoneRateLimitedException();
}
