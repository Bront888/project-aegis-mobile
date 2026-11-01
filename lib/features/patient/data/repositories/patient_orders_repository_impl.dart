import '../../../../core/network/api_client.dart';
import '../../domain/entities/patient_order.dart';
import '../../domain/repositories/patient_orders_repository.dart';
import '../models/patient_order_model.dart';

class PatientOrdersRepositoryImpl implements PatientOrdersRepository {
  PatientOrdersRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<PatientOrder>> getMyOrders() async {
    final response = await _apiClient.dio.get('/orders');
    final data = response.data;

    if (data is! List) {
      throw const FormatException('Invalid orders response');
    }

    return data
        .map((item) => PatientOrderModel.fromJson(
              item as Map<String, dynamic>,
            ))
        .toList(growable: false);
  }

  @override
  Future<PatientOrder> getOrder(int orderId) async {
    final response = await _apiClient.dio.get('/orders/$orderId');
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid order response');
    }

    return PatientOrderModel.fromJson(data);
  }
}
