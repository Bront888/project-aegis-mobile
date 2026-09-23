import '../../../../core/network/api_client.dart';
import '../../domain/entities/pharmacist_order.dart';
import '../../domain/repositories/pharmacist_orders_repository.dart';
import '../models/pharmacist_order_model.dart';

class PharmacistOrdersRepositoryImpl implements PharmacistOrdersRepository {
  PharmacistOrdersRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<PharmacistOrder>> getOrders() async {
    final response = await _apiClient.dio.get('/orders');
    final data = response.data;

    if (data is! List) {
      throw const FormatException('Invalid pharmacist orders response');
    }

    return data
        .map(
          (item) => PharmacistOrderModel.fromJson(
            item as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) async {
    final response = await _apiClient.dio.post(
      '/orders/$orderId/review',
      data: <String, dynamic>{'status': status},
    );
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid pharmacist order review response');
    }

    return PharmacistOrderModel.fromJson(data);
  }

  @override
  Future<PharmacistOrder> markReady(int orderId) async {
    final response = await _apiClient.dio.post('/orders/$orderId/ready');
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid pharmacist ready-order response');
    }

    return PharmacistOrderModel.fromJson(data);
  }

  @override
  Future<PharmacistOrder> getOrder(int orderId) async {
    final response = await _apiClient.dio.get('/orders/$orderId');
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid pharmacist order response');
    }

    return PharmacistOrderModel.fromJson(data);
  }
}
