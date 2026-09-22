import '../../../../core/network/api_client.dart';
import '../../domain/entities/patient_care_update.dart';
import '../../domain/repositories/patient_care_repository.dart';
import '../models/patient_care_update_model.dart';

class PatientCareRepositoryImpl implements PatientCareRepository {
  PatientCareRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<PatientCareUpdate>> getUpdates() async {
    final response = await _apiClient.dio.get('/care/updates');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Invalid care updates response');
    }
    return data
        .map(
          (item) => PatientCareUpdateModel.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }
}
