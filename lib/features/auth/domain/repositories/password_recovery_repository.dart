/// Account recovery by email.
///
/// Backed by `POST /auth/forgot-password` and `POST /auth/reset-password`
/// once the backend ships them. Until then use
/// [MockPasswordRecoveryRepository].
abstract class PasswordRecoveryRepository {
  /// Sends a reset code to [email]. Never reveals whether the account exists.
  Future<void> requestReset({required String email});

  /// Sets a new password using the code from the email.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });
}

/// Thrown when the reset code is wrong or has expired.
class InvalidResetCodeException implements Exception {
  const InvalidResetCodeException();
}

/// Thrown on a 429: too many reset requests or attempts for now.
class ResetRateLimitedException implements Exception {
  const ResetRateLimitedException();
}
