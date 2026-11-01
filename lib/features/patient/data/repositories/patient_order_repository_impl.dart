import '../../../../core/network/api_client.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/repositories/patient_order_repository.dart';
import '../models/patient_order_model.dart';

class PatientOrderRepositoryImpl implements PatientOrderRepository {
  PatientOrderRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PatientOrder> createOrder({
    required String medicineName,
    required int quantity,
    required int pharmacyId,
  }) async {
    final response = await _apiClient.dio.post(
      '/orders',
      data: {
        'medicine_name': medicineName,
        'quantity': quantity,
        'pharmacy_id': pharmacyId,
      },
    );

    return PatientOrderModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
