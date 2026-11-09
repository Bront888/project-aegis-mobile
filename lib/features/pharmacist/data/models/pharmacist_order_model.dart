import '../../domain/entities/pharmacist_order.dart';

class PharmacistOrderModel extends PharmacistOrder {
  const PharmacistOrderModel({
    required super.id,
    required super.medicineName,
    required super.quantity,
    required super.status,
    super.prescriptionRequired,
    super.items,
    super.subtotalKobo,
    super.pharmacyPayoutKobo,
    super.prescriptionReview,
    super.paymentAllowed,
    super.isEmergency,
    super.deliveryTown,
  });

  factory PharmacistOrderModel.fromJson(Map<String, dynamic> json) {
    int? kobo(Object? value) => value is num ? value.toInt() : null;

    final rawItems = json['items'];
    final items = rawItems is List
        ? [
            for (final row in rawItems.whereType<Map<dynamic, dynamic>>())
              PharmacistOrderLine(
                medicineName: '${row['medicine_name'] ?? ''}',
                quantity: kobo(row['quantity']) ?? 0,
                unitPriceKobo: kobo(row['unit_price_kobo']) ?? 0,
              ),
          ]
        : const <PharmacistOrderLine>[];

    // Catalog orders list their lines; fall back to the first line so the
    // title and quantity still read sensibly.
    final name = json['medicine_name'] as String? ??
        (items.isEmpty ? '' : items.first.medicineName);
    final quantity = json['quantity'] as int? ??
        (items.isEmpty ? 0 : items.fold<int>(0, (n, l) => n + l.quantity));

    return PharmacistOrderModel(
      id: json['id'] as int,
      medicineName: name,
      quantity: quantity,
      status: json['status'] as String,
      prescriptionRequired: json['prescription_required'] as bool? ?? false,
      items: items,
      subtotalKobo: kobo(json['subtotal_kobo']),
      pharmacyPayoutKobo: kobo(json['pharmacy_payout_kobo']),
      prescriptionReview: json['prescription_review'] as String?,
      paymentAllowed: json['payment_allowed'] as bool?,
      isEmergency: json['is_emergency'] == true,
      deliveryTown: json['delivery_town'] as String?,
    );
  }
}
