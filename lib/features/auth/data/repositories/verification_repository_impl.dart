import '../../../../core/network/api_client.dart';
import '../../domain/entities/verification_status.dart';
import '../../domain/repositories/verification_repository.dart';

class VerificationRepositoryImpl implements VerificationRepository {
  VerificationRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<VerificationStatus> getStatus() async {
    final response = await _apiClient.dio.get<Object?>('/users/me');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid profile response');
    }
    return VerificationStatus.fromJson(data);
  }
}
