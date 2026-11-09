/// One medicine line of a catalog order.
class PharmacistOrderLine {
  const PharmacistOrderLine({
    required this.medicineName,
    required this.quantity,
    required this.unitPriceKobo,
  });

  final String medicineName;
  final int quantity;
  final int unitPriceKobo;

  int get lineTotalKobo => unitPriceKobo * quantity;
}

class PharmacistOrder {
  const PharmacistOrder({
    required this.id,
    required this.medicineName,
    required this.quantity,
    required this.status,
    this.prescriptionRequired = false,
    this.items = const [],
    this.subtotalKobo,
    this.pharmacyPayoutKobo,
    this.prescriptionReview,
    this.paymentAllowed,
    this.isEmergency = false,
    this.deliveryTown,
  });

  final int id;
  final String medicineName;
  final int quantity;
  final String status;
  final bool prescriptionRequired;

  /// Lines of a catalog order (contract update #2). Empty for old free-text
  /// orders.
  final List<PharmacistOrderLine> items;

  /// What the medicines cost, before the service and delivery fees, which are
  /// not the pharmacy's.
  final int? subtotalKobo;

  /// This pharmacy's own share. Commission and the other parties' shares are
  /// never read by the app.
  final int? pharmacyPayoutKobo;

  /// `not_required`, `pending`, `approved` or `rejected` (contract update #3).
  final String? prescriptionReview;

  /// True once the pharmacist has approved the prescription, so the patient
  /// can pay.
  final bool? paymentAllowed;

  /// Server-computed; emergency orders go first in the queue.
  final bool isEmergency;

  /// Town only. The pharmacist never receives the street address.
  final String? deliveryTown;

  bool get isCatalogOrder => items.isNotEmpty;
}
