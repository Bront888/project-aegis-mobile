import 'package:flutter/foundation.dart';

import '../../domain/entities/shop_entities.dart';

class CartLine {
  CartLine({
    required this.medicineId,
    required this.title,
    required this.requiresPrescription,
    required this.unitPriceKobo,
    required this.maxQuantity,
    this.quantity = 1,
  });

  final int medicineId;
  final String title;
  final bool requiresPrescription;

  /// For display only. The server prices the order at checkout.
  final int unitPriceKobo;
  final int maxQuantity;
  int quantity;

  int get estimateKobo => unitPriceKobo * quantity;
}

/// One pharmacy per cart (contract update #2). Held in memory only: it holds
/// no address, no payment detail and no price the server relies on.
class CartController extends ChangeNotifier {
  static const int maxLines = 30;
  // Contract update #5: at most 20 of one medicine.
  static const int maxQuantityPerLine = 20;

  int? _pharmacyId;
  String? _pharmacyName;
  final List<CartLine> _lines = [];

  int? get pharmacyId => _pharmacyId;
  String? get pharmacyName => _pharmacyName;
  List<CartLine> get lines => List.unmodifiable(_lines);
  bool get isEmpty => _lines.isEmpty;
  int get itemCount => _lines.fold(0, (n, l) => n + l.quantity);
  int get estimatedSubtotalKobo => _lines.fold(0, (n, l) => n + l.estimateKobo);
  bool get needsPrescription => _lines.any((l) => l.requiresPrescription);

  /// True when adding from [pharmacyId] would mix pharmacies.
  bool conflictsWith(int pharmacyId) =>
      _pharmacyId != null && _pharmacyId != pharmacyId && _lines.isNotEmpty;

  /// Adds one. Returns false when it was refused (wrong pharmacy, no stock,
  /// cart full). The caller decides whether to ask to replace the cart.
  bool add(CatalogMedicine medicine, MedicineOffer offer) {
    if (conflictsWith(offer.pharmacyId)) return false;
    if (offer.stockQuantity < 1) return false;

    final existing = _lines.where((l) => l.medicineId == medicine.id);
    if (existing.isNotEmpty) {
      final line = existing.first;
      if (line.quantity >= line.maxQuantity) return false;
      line.quantity++;
    } else {
      if (_lines.length >= maxLines) return false;
      _pharmacyId = offer.pharmacyId;
      _pharmacyName = offer.pharmacyName;
      _lines.add(
        CartLine(
          medicineId: medicine.id,
          title: medicine.title,
          requiresPrescription: medicine.requiresPrescription,
          unitPriceKobo: offer.priceKobo,
          maxQuantity: offer.stockQuantity < maxQuantityPerLine
              ? offer.stockQuantity
              : maxQuantityPerLine,
        ),
      );
    }
    notifyListeners();
    return true;
  }

  /// Starts a new cart at [offer]'s pharmacy.
  void replaceWith(CatalogMedicine medicine, MedicineOffer offer) {
    clear();
    add(medicine, offer);
  }

  void setQuantity(int medicineId, int quantity) {
    final index = _lines.indexWhere((l) => l.medicineId == medicineId);
    if (index < 0) return;
    if (quantity < 1) {
      _lines.removeAt(index);
    } else {
      final line = _lines[index];
      line.quantity = quantity > line.maxQuantity ? line.maxQuantity : quantity;
    }
    if (_lines.isEmpty) {
      _pharmacyId = null;
      _pharmacyName = null;
    }
    notifyListeners();
  }

  void remove(int medicineId) => setQuantity(medicineId, 0);

  void clear() {
    _lines.clear();
    _pharmacyId = null;
    _pharmacyName = null;
    notifyListeners();
  }

  List<CheckoutItem> toCheckoutItems() => [
    for (final l in _lines)
      CheckoutItem(medicineId: l.medicineId, quantity: l.quantity),
  ];
}
