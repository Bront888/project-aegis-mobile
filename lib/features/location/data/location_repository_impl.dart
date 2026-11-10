import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/location.dart';

/// Public reads: no login. Ids go in the path, the search text (cut to 40
/// characters) in the query. Nothing here is logged.
class LocationRepositoryImpl implements LocationRepository {
  LocationRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<PlaceOption>> states() => _list('/locations/states');

  @override
  Future<List<PlaceOption>> lgas(int stateId) =>
      _list('/locations/states/$stateId/lgas');

  @override
  Future<List<PlaceOption>> towns(int lgaId, {String search = ''}) {
    final text = search.trim();
    return _list(
      '/locations/lgas/$lgaId/towns',
      query: text.isEmpty
          ? null
          : {'search': text.length > 40 ? text.substring(0, 40) : text},
    );
  }

  Future<List<PlaceOption>> _list(String path, {Map<String, dynamic>? query}) async {
    try {
      final response =
          await _apiClient.dio.get<Object?>(path, queryParameters: query);
      final data = response.data;
      if (data is! List) return const [];
      return [
        for (final item in data)
          if (item is Map<String, dynamic>) ..._tryOption(item),
      ];
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) throw const LocationRateLimited();
      rethrow;
    }
  }

  static List<PlaceOption> _tryOption(Map<String, dynamic> json) {
    try {
      return [PlaceOption.fromJson(json)];
    } on FormatException {
      return const [];
    }
  }
}
