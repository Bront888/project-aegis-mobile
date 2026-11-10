import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/coverage.dart';

/// Public reads: no login needed. The town goes only in the query string of
/// the check call, is never logged, and is cut to 80 characters.
class CoverageRepositoryImpl implements CoverageRepository {
  CoverageRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<Town>> towns() async {
    try {
      final response = await _apiClient.dio.get<Object?>('/coverage/towns');
      final data = response.data;
      if (data is! List) return const [];
      return [
        for (final item in data)
          if (item is Map<String, dynamic>) ..._tryTown(item),
      ];
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) throw const CoverageRateLimited();
      rethrow;
    }
  }

  @override
  Future<bool> covered(Town town) async {
    final Map<String, Object> query;
    if (town.id != null) {
      query = {'town_id': town.id!};
    } else {
      final text = town.displayName.trim();
      if (text.isEmpty) return false;
      query = {'town': text.length > 80 ? text.substring(0, 80) : text};
    }
    try {
      final response = await _apiClient.dio
          .get<Object?>('/coverage/check', queryParameters: query);
      final data = response.data;
      return data is Map && data['covered'] == true;
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) throw const CoverageRateLimited();
      rethrow;
    }
  }

  static List<Town> _tryTown(Map<String, dynamic> json) {
    try {
      return [Town.fromJson(json)];
    } on FormatException {
      return const [];
    }
  }
}
