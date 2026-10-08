import '../../../../core/network/api_client.dart';
import '../../domain/entities/courier_earnings.dart';
import '../../domain/repositories/courier_earnings_repository.dart';
import '../models/courier_earnings_model.dart';

class CourierEarningsRepositoryImpl implements CourierEarningsRepository {
  CourierEarningsRepositoryImpl(this._apiClient);
  final ApiClient _apiClient;

  @override
  Future<CourierEarningsSummary> getSummary() async {
    final response = await _apiClient.dio.get('/courier/earnings');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier earnings summary response');
    }
    return CourierEarningsSummaryModel.fromJson(data);
  }

  @override
  Future<List<CourierEarning>> getHistory() async {
    final response = await _apiClient.dio.get('/courier/earnings/history');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Invalid courier earnings history response');
    }
    return data
        .map((item) => CourierEarningModel.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }
}
