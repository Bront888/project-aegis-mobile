import '../../../../core/network/api_client.dart';
import '../../domain/entities/courier_delivery.dart';
import '../../domain/repositories/courier_deliveries_repository.dart';
import '../models/courier_delivery_model.dart';

class CourierDeliveriesRepositoryImpl implements CourierDeliveriesRepository {
  CourierDeliveriesRepositoryImpl(this._apiClient);
  final ApiClient _apiClient;

  @override
  Future<CourierDelivery> getDelivery(int orderId) async {
    final response = await _apiClient.dio.get('/orders/$orderId');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier delivery response');
    }
    return CourierDeliveryModel.fromJson(data);
  }


  @override
  Future<CourierDelivery> acceptDelivery(int orderId) async {
    final response = await _apiClient.dio.post('/orders/$orderId/accept');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier acceptance response');
    }
    return CourierDeliveryModel.fromJson(data);
  }

  @override
  Future<CourierDelivery> startDelivery(int orderId) async {
    final response = await _apiClient.dio.post('/orders/$orderId/start-delivery');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier start delivery response');
    }
    return CourierDeliveryModel.fromJson(data);
  }

  @override
  Future<CourierDelivery> completeDelivery(int orderId) async {
    final response =
        await _apiClient.dio.post('/orders/$orderId/complete-delivery');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier completion response');
    }
    return CourierDeliveryModel.fromJson(data);
  }

  @override
  Future<List<CourierDelivery>> getDeliveryHistory() async {
    final response = await _apiClient.dio.get('/orders/history');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Invalid courier delivery history response');
    }
    return data
        .map((item) => CourierDeliveryModel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<CourierDelivery>> getDeliveries() async {
    final response = await _apiClient.dio.get('/orders');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Invalid courier deliveries response');
    }
    return data
        .map((item) => CourierDeliveryModel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
