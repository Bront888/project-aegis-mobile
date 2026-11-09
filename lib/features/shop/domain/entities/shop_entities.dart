/// Review state of a prescription order (contract update #3, section 2).
enum PrescriptionReview {
  notRequired,
  pending,
  approved,
  rejected;

  static PrescriptionReview fromApi(Object? value) => switch (value) {
    'pending' => PrescriptionReview.pending,
    'approved' => PrescriptionReview.approved,
    'rejected' => PrescriptionReview.rejected,
    _ => PrescriptionReview.notRequired,
  };
}

class CatalogMedicine {
  const CatalogMedicine({
    required this.id,
    required this.name,
    required this.requiresPrescription,
    required this.fromPriceKobo,
    required this.pharmaciesAvailable,
    this.genericName,
    this.category,
    this.strength,
    this.dosageForm,
    this.description,
  });

  factory CatalogMedicine.fromJson(Map<String, dynamic> json) =>
      CatalogMedicine(
        id: json['id'] as int,
        name: json['name'] as String,
        genericName: json['generic_name'] as String?,
        category: json['category'] as String?,
        strength: json['strength'] as String?,
        dosageForm: json['dosage_form'] as String?,
        // Unknown means prescription-only, the safe default.
        requiresPrescription: json['requires_prescription'] as bool? ?? true,
        description: json['description'] as String?,
        fromPriceKobo: (json['from_price_kobo'] as num?)?.toInt() ?? 0,
        pharmaciesAvailable:
            (json['pharmacies_available'] as num?)?.toInt() ?? 0,
      );

  final int id;
  final String name;
  final String? genericName;
  final String? category;
  final String? strength;
  final String? dosageForm;
  final bool requiresPrescription;
  final String? description;
  final int fromPriceKobo;
  final int pharmaciesAvailable;

  /// "Paracetamol 500 mg"
  String get title =>
      strength == null || strength!.isEmpty ? name : '$name $strength';
}

class MedicineOffer {
  const MedicineOffer({
    required this.pharmacyId,
    required this.pharmacyName,
    required this.priceKobo,
    required this.stockQuantity,
    this.city,
  });

  factory MedicineOffer.fromJson(Map<String, dynamic> json) => MedicineOffer(
    pharmacyId: json['pharmacy_id'] as int,
    pharmacyName: json['pharmacy_name'] as String,
    city: json['city'] as String?,
    priceKobo: (json['price_kobo'] as num).toInt(),
    stockQuantity: (json['stock_quantity'] as num).toInt(),
  );

  final int pharmacyId;
  final String pharmacyName;
  final String? city;
  final int priceKobo;
  final int stockQuantity;
}

class MedicineDetail {
  const MedicineDetail({required this.medicine, required this.offers});

  factory MedicineDetail.fromJson(Map<String, dynamic> json) => MedicineDetail(
    medicine: CatalogMedicine.fromJson(json),
    offers: [
      for (final o in (json['offers'] as List<dynamic>? ?? const []))
        MedicineOffer.fromJson(o as Map<String, dynamic>),
    ],
  );

  final CatalogMedicine medicine;
  final List<MedicineOffer> offers;
}

class CatalogResult {
  const CatalogResult({required this.items, required this.total});

  final List<CatalogMedicine> items;
  final int total;
}

class CheckoutItem {
  const CheckoutItem({required this.medicineId, required this.quantity});

  final int medicineId;
  final int quantity;

  /// Ids and quantities only. The client never sends a price.
  Map<String, Object> toJson() => {
    'medicine_id': medicineId,
    'quantity': quantity,
  };
}

class OrderLine {
  const OrderLine({
    required this.medicineId,
    required this.medicineName,
    required this.unitPriceKobo,
    required this.quantity,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    medicineId: json['medicine_id'] as int,
    medicineName: json['medicine_name'] as String,
    unitPriceKobo: (json['unit_price_kobo'] as num).toInt(),
    quantity: (json['quantity'] as num).toInt(),
  );

  final int medicineId;
  final String medicineName;
  final int unitPriceKobo;
  final int quantity;

  int get lineTotalKobo => unitPriceKobo * quantity;
}

/// An order priced by the server. Patients never receive commission or payout
/// fields, and this class deliberately has no place to put them.
class CheckoutOrder {
  const CheckoutOrder({
    required this.id,
    required this.status,
    required this.prescriptionRequired,
    required this.deliveryAddress,
    required this.items,
    required this.subtotalKobo,
    required this.serviceFeeKobo,
    required this.deliveryFeeKobo,
    required this.totalKobo,
    required this.prescriptionReview,
    required this.paymentAllowed,
    this.deliveryCode,
    this.createdAt,
    this.deliveryTown,
  });

  factory CheckoutOrder.fromJson(Map<String, dynamic> json) => CheckoutOrder(
    id: json['id'] as int,
    status: json['status'] as String? ?? 'pending',
    prescriptionRequired: json['prescription_required'] as bool? ?? false,
    deliveryAddress: json['delivery_address'] as String? ?? '',
    items: [
      for (final i in (json['items'] as List<dynamic>? ?? const []))
        OrderLine.fromJson(i as Map<String, dynamic>),
    ],
    subtotalKobo: (json['subtotal_kobo'] as num?)?.toInt() ?? 0,
    serviceFeeKobo: (json['service_fee_kobo'] as num?)?.toInt() ?? 0,
    deliveryFeeKobo: (json['delivery_fee_kobo'] as num?)?.toInt() ?? 0,
    totalKobo: (json['total_kobo'] as num?)?.toInt() ?? 0,
    prescriptionReview: PrescriptionReview.fromApi(json['prescription_review']),
    // Safe default: never offer payment unless the server says so.
    paymentAllowed: json['payment_allowed'] as bool? ?? false,
    deliveryCode: json['delivery_code'] as String?,
    createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    deliveryTown: json['delivery_town'] as String?,
  );

  final int id;
  final String status;
  final bool prescriptionRequired;
  final String deliveryAddress;

  /// The pharmacy's own spelling of the town, frozen on the order. Null on
  /// orders placed before the town rule.
  final String? deliveryTown;
  final List<OrderLine> items;
  final int subtotalKobo;
  final int serviceFeeKobo;
  final int deliveryFeeKobo;
  final int totalKobo;
  final PrescriptionReview prescriptionReview;
  final bool paymentAllowed;

  /// 4-digit code the patient reads to the rider. Patient screens only.
  final String? deliveryCode;
  final DateTime? createdAt;

  bool get isWaitingForReview =>
      prescriptionReview == PrescriptionReview.pending;
  bool get isRejected => prescriptionReview == PrescriptionReview.rejected;
}

/// Where to send the patient to pay. Only an https Paystack address is ever
/// accepted.
class PaymentSession {
  const PaymentSession(this.authorizationUrl);

  final Uri authorizationUrl;

  static bool isTrusted(Uri uri) =>
      uri.scheme == 'https' &&
      (uri.host == 'paystack.com' || uri.host.endsWith('.paystack.com')) &&
      // No embedded credentials and no unusual port.
      uri.userInfo.isEmpty &&
      uri.port == 443;
}
