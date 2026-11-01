class InventoryItem {
  const InventoryItem({
    required this.medicineId,
    required this.name,
    required this.priceKobo,
    required this.stockQuantity,
    required this.isAvailable,
    this.strength,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
    medicineId: json['medicine_id'] as int,
    name: json['name'] as String? ?? '',
    strength: json['strength'] as String?,
    priceKobo: (json['price_kobo'] as num?)?.toInt() ?? 0,
    stockQuantity: (json['stock_quantity'] as num?)?.toInt() ?? 0,
    isAvailable: json['is_available'] as bool? ?? false,
  );

  final int medicineId;
  final String name;
  final String? strength;
  final int priceKobo;
  final int stockQuantity;
  final bool isAvailable;

  String get title =>
      strength == null || strength!.isEmpty ? name : '$name $strength';

  bool get isOutOfStock => stockQuantity <= 0;
}
