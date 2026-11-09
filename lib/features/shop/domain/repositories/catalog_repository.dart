import '../entities/shop_entities.dart';

abstract class CatalogRepository {
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,

    /// The patient's town (roadmap #8): only pharmacies serving it count.
    String? town,
  });

  Future<MedicineDetail> detail(int medicineId, {String? town});
}
