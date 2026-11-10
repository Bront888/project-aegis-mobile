import '../entities/authenticated_user.dart';

abstract class AuthRepository {
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
    required String role,
  });

  /// Signs in with an E.164 phone number instead of an email (contract update
  /// #9, A). Only real repositories override this.
  Future<AuthenticatedUser> loginWithPhone({
    required String phone,
    required String password,
    required String role,
  }) =>
      throw UnsupportedError('Phone sign-in is not available.');

  Future<void> logout();

  Future<void> registerPatient({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,

    /// `state_id`, `lga_id` and `town_id` (contract update #10), or null.
    Map<String, int>? placeIds,
  });

  Future<void> registerPharmacist({
    required Map<String, dynamic> data,
  });

  Future<void> registerCourier({
    required Map<String, dynamic> data,
  });
}
