import '../entities/authenticated_user.dart';

abstract class AuthRepository {
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
    required String role,
  });

  Future<void> logout();

  Future<void> registerPatient({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
  });

  Future<void> registerPharmacist({
    required Map<String, dynamic> data,
  });

  Future<void> registerCourier({
    required Map<String, dynamic> data,
  });
}
