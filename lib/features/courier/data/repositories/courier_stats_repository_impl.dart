import '../../../../core/network/api_client.dart';
import '../../domain/entities/courier_stats.dart';
import '../../domain/repositories/courier_stats_repository.dart';
import '../models/courier_stats_model.dart';

class CourierStatsRepositoryImpl implements CourierStatsRepository {
  CourierStatsRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CourierStats> getStats({int days = 7}) async {
    final response = await _apiClient.dio.get<Object?>(
      '/courier/stats',
      queryParameters: <String, dynamic>{'days': days},
    );
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid courier stats response');
    }

    return CourierStatsModel.fromJson(data);
  }
}
