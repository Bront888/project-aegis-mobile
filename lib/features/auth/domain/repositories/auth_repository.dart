import '../entities/authenticated_user.dart';

abstract class AuthRepository {
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
    required String role,
  });
}