import '../../../core/network/api_client.dart';
import '../domain/entities/shop_entities.dart';
import '../domain/repositories/catalog_repository.dart';

/// The live catalog (contract update #5): `GET /catalog/medicines` and
/// `GET /catalog/medicines/{id}`. Read-only; sends no personal data.
class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Server limits.
  static const maxLimit = 50;
  static const maxSearchLength = 80;
  static const maxCategoryLength = 60;
  static const maxOffset = 10000;

  /// The query parameters for one page, within the server's limits. Empty
  /// filters are left out rather than sent blank.
  static Map<String, Object> queryFor({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
  }) {
    final search = query.trim();
    final cat = category?.trim() ?? '';
    return {
      if (search.isNotEmpty)
        'search': search.length > maxSearchLength
            ? search.substring(0, maxSearchLength)
            : search,
      if (cat.isNotEmpty)
        'category': cat.length > maxCategoryLength
            ? cat.substring(0, maxCategoryLength)
            : cat,
      'limit': limit.clamp(1, maxLimit),
      'offset': offset.clamp(0, maxOffset),
    };
  }

  /// [town] (roadmap #8) is accepted but not sent yet: the live contract
  /// (openapi.json, contract update #5) declares no town parameter, and town
  /// coverage is not live. Send it once the server declares it.
  @override
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
    String? town,
  }) async {
    final response = await _apiClient.dio.get<Object?>(
      '/catalog/medicines',
      queryParameters: queryFor(
        query: query,
        category: category,
        offset: offset,
        limit: limit,
      ),
    );
    final data = response.data;
    if (data is! Map) throw const FormatException('Unexpected catalog reply');
    final items = data['items'];
    return CatalogResult(
      items: [
        if (items is List)
          for (final item in items)
            CatalogMedicine.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      total: (data['total'] as num?)?.toInt() ?? 0,
    );
  }

  /// [town] is not sent yet, for the same reason as in [search].
  @override
  Future<MedicineDetail> detail(int medicineId, {String? town}) async {
    final response = await _apiClient.dio.get<Object?>(
      '/catalog/medicines/$medicineId',
    );
    final data = response.data;
    if (data is! Map) throw const FormatException('Unexpected medicine reply');
    return MedicineDetail.fromJson(Map<String, dynamic>.from(data));
  }
}
