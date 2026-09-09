import '../../../../core/network/api_client.dart';
import '../../domain/entities/patient_profile.dart';
import '../../domain/repositories/patient_profile_repository.dart';
import '../models/patient_profile_model.dart';

class PatientProfileRepositoryImpl implements PatientProfileRepository {
  PatientProfileRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PatientProfile> getProfile() async {
    final response = await _apiClient.dio.get('/users/me');
    return PatientProfileModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  @override
  Future<PatientProfile> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? residentialAddress,
    String? profilePicture,
  }) async {
    final data = <String, dynamic>{
      if (fullName != null) 'full_name': fullName,
      if (phoneNumber != null) 'phone_number': phoneNumber,
      if (residentialAddress != null)
        'residential_address': residentialAddress,
      if (profilePicture != null) 'profile_picture': profilePicture,
    };
    final response = await _apiClient.dio.patch('/users/me', data: data);
    return PatientProfileModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
