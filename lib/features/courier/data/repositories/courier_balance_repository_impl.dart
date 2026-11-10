import '../../../../core/network/api_client.dart';
import '../../domain/entities/courier_balance.dart';

class CourierBalanceRepositoryImpl implements CourierBalanceRepository {
  CourierBalanceRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CourierBalance> getBalance() async {
    final response = await _apiClient.dio.get<Object?>('/courier/balance');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier balance response');
    }
    return CourierBalance.fromJson(data);
  }
}
