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
}
