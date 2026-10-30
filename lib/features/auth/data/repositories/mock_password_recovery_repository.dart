import '../../domain/repositories/password_recovery_repository.dart';

/// Stand-in until the reset endpoints are live. Accepts the code [validCode].
class MockPasswordRecoveryRepository implements PasswordRecoveryRepository {
  const MockPasswordRecoveryRepository({
    this.delay = const Duration(milliseconds: 700),
  });

  /// The only code the mock accepts.
  static const validCode = '123456';

  final Duration delay;

  @override
  Future<void> requestReset({required String email}) async {
    await Future<void>.delayed(delay);
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await Future<void>.delayed(delay);
    if (code.trim() != validCode) throw const InvalidResetCodeException();
  }
}
