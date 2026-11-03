import '../entities/shop_entities.dart';

abstract class CatalogRepository {
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
  });

  Future<MedicineDetail> detail(int medicineId);
}
