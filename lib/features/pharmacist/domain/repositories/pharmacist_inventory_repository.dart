import '../entities/inventory_item.dart';

/// Thrown with a message that is safe to show the pharmacist.
class InventoryRejected implements Exception {
  const InventoryRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The server scopes every call to the signed-in pharmacist's own pharmacy, so
/// no pharmacy id is passed from the app.
abstract class PharmacistInventoryRepository {
  Future<List<InventoryItem>> list();

  Future<InventoryItem> save({
    required int medicineId,
    required int priceKobo,
    required int stockQuantity,
    required bool isAvailable,
  });

  Future<void> remove(int medicineId);
}
