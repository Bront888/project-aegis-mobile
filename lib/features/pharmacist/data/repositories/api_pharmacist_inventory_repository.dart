import 'package:dio/dio.dart';

import '../../../../core/format/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../shop/data/shop_api_errors.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/repositories/pharmacist_inventory_repository.dart';

/// The signed-in pharmacist's own inventory (contract update #5).
///
/// The server scopes every call to the pharmacist's own pharmacy, so no
/// pharmacy id is ever sent: only the medicine id in the path and, to save,
/// `{price_kobo, stock_quantity, is_available}`.
class ApiPharmacistInventoryRepository
    implements PharmacistInventoryRepository {
  ApiPharmacistInventoryRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Server limits.
  static const minPriceKobo = 1;
  static const maxPriceKobo = 100000000;
  static const maxStock = 100000;

  /// The exact body for a save: no pharmacy id.
  static Map<String, Object> saveBody({
    required int priceKobo,
    required int stockQuantity,
    required bool isAvailable,
  }) => {
    'price_kobo': priceKobo,
    'stock_quantity': stockQuantity,
    'is_available': isAvailable,
  };

  @override
  Future<List<InventoryItem>> list() async {
    final response = await _apiClient.dio.get<Object?>('/pharmacist/inventory');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Unexpected inventory reply');
    }
    return [
      for (final item in data)
        InventoryItem.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  @override
  Future<InventoryItem> save({
    required int medicineId,
    required int priceKobo,
    required int stockQuantity,
    required bool isAvailable,
  }) async {
    if (priceKobo < minPriceKobo || priceKobo > maxPriceKobo) {
      throw InventoryRejected(
        'Set a price between ${formatNaira(minPriceKobo)} and '
        '${formatNaira(maxPriceKobo)}.',
      );
    }
    if (stockQuantity < 0 || stockQuantity > maxStock) {
      throw const InventoryRejected('Stock must be between 0 and 100,000.');
    }
    try {
      final response = await _apiClient.dio.put<Object?>(
        '/pharmacist/inventory/$medicineId',
        data: saveBody(
          priceKobo: priceKobo,
          stockQuantity: stockQuantity,
          isAvailable: isAvailable,
        ),
      );
      final data = response.data;
      if (data is! Map) throw const FormatException('Unexpected item reply');
      return InventoryItem.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (error) {
      throw InventoryRejected(_message(error));
    }
  }

  @override
  Future<void> remove(int medicineId) async {
    try {
      await _apiClient.dio.delete<Object?>('/pharmacist/inventory/$medicineId');
    } on DioException catch (error) {
      throw InventoryRejected(
        _message(
          error,
          on404: 'That medicine is not in your inventory any more.',
        ),
      );
    }
  }

  static String _message(
    DioException error, {
    String on404 = 'We could not find that medicine.',
  }) {
    if (isVerificationRequired(error)) {
      return 'Your account is still being reviewed.';
    }
    return shopErrorMessage(
      error,
      on400: 'We could not save that. Please check the details.',
      on404: on404,
      on422: 'Please check the price and stock, then try again.',
    );
  }
}
