import '../../domain/entities/authenticated_user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
    required String role,
  }) {
    throw UnimplementedError();
  }
}