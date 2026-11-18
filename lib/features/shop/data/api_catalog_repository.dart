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
    String? town,
    int? townId,
  }) {
    final search = query.trim();
    final cat = category?.trim() ?? '';
    return {
      ...townQuery(town, townId: townId),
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

  static const maxTownLength = 80;

  /// `{town}` for the patient's town (roadmap #8), cut to 80 characters, or
  /// nothing when no town is chosen.
  static Map<String, Object> townQuery(String? town, {int? townId}) {
    // Contract update #10: an id replaces the typed name.
    if (townId != null) return {'town_id': townId};
    final text = town?.trim() ?? '';
    if (text.isEmpty) return const {};
    return {
      'town': text.length > maxTownLength
          ? text.substring(0, maxTownLength)
          : text,
    };
  }

  /// Only pharmacies serving [town] count (roadmap #8).
  @override
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
    String? town,
    int? townId,
  }) async {
    final response = await _apiClient.dio.get<Object?>(
      '/catalog/medicines',
      queryParameters: queryFor(
        query: query,
        category: category,
        offset: offset,
        limit: limit,
        town: town,
        townId: townId,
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

  static const maxPriceKobo = 100000000;

  /// The query for `GET /catalog/offers`, inside the server's limits. Filters
  /// that are off are left out rather than sent as false.
  static Map<String, Object> offersQuery(
    OfferFilters filters, {
    int offset = 0,
    int limit = 20,
  }) {
    final search = filters.query.trim();
    final cat = filters.category?.trim() ?? '';
    return {
      if (search.isNotEmpty)
        'search': search.length > maxSearchLength
            ? search.substring(0, maxSearchLength)
            : search,
      if (cat.isNotEmpty)
        'category': cat.length > maxCategoryLength
            ? cat.substring(0, maxCategoryLength)
            : cat,
      if (filters.townId != null) 'town_id': filters.townId!,
      if (filters.openNow) 'open_now': true,
      if (filters.noPrescription) 'requires_prescription': false,
      if (filters.inStock) 'in_stock': true,
      if (filters.minPriceKobo != null)
        'min_price_kobo': filters.minPriceKobo!.clamp(0, maxPriceKobo),
      if (filters.maxPriceKobo != null)
        'max_price_kobo': filters.maxPriceKobo!.clamp(0, maxPriceKobo),
      'sort': filters.sort.apiValue,
      'limit': limit.clamp(1, maxLimit),
      'offset': offset.clamp(0, maxOffset),
    };
  }

  @override
  Future<OffersResult> offers({
    OfferFilters filters = const OfferFilters(),
    int offset = 0,
    int limit = 20,
  }) async {
    final response = await _apiClient.dio.get<Object?>(
      '/catalog/offers',
      queryParameters: offersQuery(filters, offset: offset, limit: limit),
    );
    final data = response.data;
    if (data is! Map) throw const FormatException('Unexpected offers reply');
    final items = data['items'];
    return OffersResult(
      items: [
        if (items is List)
          for (final item in items)
            CatalogOffer.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      total: (data['total'] as num?)?.toInt() ?? 0,
    );
  }

  /// Only offers from pharmacies serving [town] (roadmap #8).
  @override
  Future<MedicineDetail> detail(int medicineId, {String? town, int? townId}) async {
    final response = await _apiClient.dio.get<Object?>(
      '/catalog/medicines/$medicineId',
      queryParameters: townQuery(town, townId: townId),
    );
    final data = response.data;
    if (data is! Map) throw const FormatException('Unexpected medicine reply');
    return MedicineDetail.fromJson(Map<String, dynamic>.from(data));
  }
}
