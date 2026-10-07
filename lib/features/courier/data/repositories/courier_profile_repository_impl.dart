import '../../../../core/network/api_client.dart';
import '../../domain/entities/courier_profile.dart';
import '../../domain/repositories/courier_profile_repository.dart';
import '../models/courier_profile_model.dart';

class CourierProfileRepositoryImpl implements CourierProfileRepository {
  CourierProfileRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CourierProfile> getMyProfile() async {
    final response = await _apiClient.dio.get('/users/me/courier-profile');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier profile response');
    }
    return CourierProfileModel.fromJson(data);
  }
}
