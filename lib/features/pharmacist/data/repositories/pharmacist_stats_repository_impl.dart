import '../../../../core/network/api_client.dart';
import '../../domain/entities/pharmacist_stats.dart';
import '../../domain/repositories/pharmacist_stats_repository.dart';
import '../models/pharmacist_stats_model.dart';

class PharmacistStatsRepositoryImpl implements PharmacistStatsRepository {
  PharmacistStatsRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PharmacistStats> getStats({int days = 7}) async {
    final response = await _apiClient.dio.get<Object?>(
      '/pharmacist/stats',
      queryParameters: <String, dynamic>{'days': days},
    );
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid pharmacist stats response');
    }

    return PharmacistStatsModel.fromJson(data);
  }
}
