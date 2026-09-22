import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../models/authenticated_user_model.dart';
import '../models/login_request_model.dart';
import '../models/signup_request_model.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._apiClient, this._secureStorage);
  final ApiClient _apiClient;
  final SecureStorage _secureStorage;

  @override
  Future<AuthenticatedUser> login({required String email, required String password, required String role}) async {
    final request = LoginRequestModel(email: email, password: password, role: role);
    final response = await _apiClient.dio.post('/users/login', data: request.toJson());
    final user = AuthenticatedUserModel.fromJson(response.data as Map<String, dynamic>);
    await _secureStorage.saveSession(userId: user.id, fullName: user.fullName, email: user.email, phoneNumber: user.phoneNumber, role: user.role.name, accessToken: user.accessToken, tokenType: user.tokenType, profilePicture: user.profilePicture);
    return user;
  }

  @override
  Future<void> logout() async => _secureStorage.clearSession();

  @override
  Future<void> registerPatient({required String fullName, required String email, required String phoneNumber, required String password}) async {
    final request = SignupRequestModel(fullName: fullName, email: email, phoneNumber: phoneNumber, password: password);
    await _apiClient.dio.post('/users/register', data: request.toJson());
  }

  @override
  Future<void> registerPharmacist({required Map<String, dynamic> data}) async {
    await _apiClient.dio.post('/users/register/pharmacist', data: data);
    final email = data['email']; final password = data['password'];
    if (email is String && password is String && password.isNotEmpty) {
      await login(email: email, password: password, role: UserRole.pharmacist.name);
    }
  }

  @override
  Future<void> registerCourier({required Map<String, dynamic> data}) async {
    await _apiClient.dio.post('/users/register/courier', data: data);
    final email = data['email']; final password = data['password'];
    if (email is String && password is String && password.isNotEmpty) {
      await login(email: email, password: password, role: UserRole.courier.name);
    }
  }
}
