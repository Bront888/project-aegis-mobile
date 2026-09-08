import '../../../../core/network/api_client.dart';
import '../../domain/entities/pharmacy.dart';
import '../../domain/repositories/patient_pharmacy_repository.dart';
import '../models/pharmacy_model.dart';

class PatientPharmacyRepositoryImpl implements PatientPharmacyRepository {
  PatientPharmacyRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<Pharmacy>> getPharmacies() async {
    final response = await _apiClient.dio.get('/pharmacies');
    final data = response.data;

    if (data is! List) {
      throw const FormatException('Invalid pharmacies response');
    }

    return data
        .map((item) => PharmacyModel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
