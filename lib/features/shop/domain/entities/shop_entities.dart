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

/// One row of the flat "Find medicine" list (`GET /catalog/offers`): a
/// medicine as one pharmacy sells it today, with that pharmacy's price.
class CatalogOffer {
  const CatalogOffer({
    required this.medicineId,
    required this.name,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.priceKobo,
    required this.requiresPrescription,
    this.genericName,
    this.strength,
    this.dosageForm,
    this.pack,
    this.category,
    this.town,
    this.townId,
    this.lowStock = false,
    this.isOpen = true,
  });

  factory CatalogOffer.fromJson(Map<String, dynamic> json) => CatalogOffer(
    medicineId: json['medicine_id'] as int,
    name: json['name'] as String,
    genericName: json['generic_name'] as String?,
    strength: json['strength'] as String?,
    dosageForm: json['dosage_form'] as String?,
    pack: json['pack'] as String?,
    category: json['category'] as String?,
    // Unknown means prescription-only, the safe default.
    requiresPrescription: json['requires_prescription'] as bool? ?? true,
    pharmacyId: json['pharmacy_id'] as int,
    pharmacyName: json['pharmacy_name'] as String,
    town: json['town'] as String?,
    townId: (json['town_id'] as num?)?.toInt(),
    priceKobo: (json['price_kobo'] as num).toInt(),
    lowStock: json['stock_level'] == 'low',
    // A pharmacy that does not say is treated as open, as the server does.
    isOpen: json['is_open'] as bool? ?? true,
  );

  final int medicineId;
  final String name;
  final String? genericName;
  final String? strength;
  final String? dosageForm;
  final String? pack;
  final String? category;
  final bool requiresPrescription;
  final int pharmacyId;
  final String pharmacyName;
  final String? town;
  final int? townId;
  final int priceKobo;

  /// Five or fewer left. The list never carries the exact count.
  final bool lowStock;
  final bool isOpen;

  /// "Paracetamol 500 mg"
  String get title =>
      strength == null || strength!.isEmpty ? name : '$name $strength';

  /// "Tablet · pack of 12"
  String get subtitle => [
    if (dosageForm != null && dosageForm!.isNotEmpty) dosageForm!,
    if (pack != null && pack!.isNotEmpty) pack!,
  ].join(' · ');

  /// The medicine as the cart and detail page know it.
  CatalogMedicine toMedicine() => CatalogMedicine(
    id: medicineId,
    name: name,
    genericName: genericName,
    category: category,
    strength: strength,
    dosageForm: dosageForm,
    requiresPrescription: requiresPrescription,
    fromPriceKobo: priceKobo,
    pharmaciesAvailable: 1,
  );

  /// The offer as the cart knows it. The list has no exact stock, so the cart
  /// is capped by what is known (5 when low) or its own per-line limit; the
  /// server still refuses more than is in stock at checkout.
  MedicineOffer toCartOffer() => MedicineOffer(
    pharmacyId: pharmacyId,
    pharmacyName: pharmacyName,
    city: town,
    priceKobo: priceKobo,
    stockQuantity: lowStock ? 5 : 20,
  );
}

class OffersResult {
  const OffersResult({required this.items, required this.total});

  final List<CatalogOffer> items;
  final int total;
}

enum OfferSort {
  price('price', 'Price: low to high'),
  name('name', 'Name: A to Z');

  const OfferSort(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// What the person has chosen to narrow the list by. Nothing here is
/// personal: no location, only a town the person picked from the list.
class OfferFilters {
  const OfferFilters({
    this.query = '',
    this.category,
    this.townId,
    this.openNow = false,
    this.noPrescription = false,
    this.inStock = false,
    this.minPriceKobo,
    this.maxPriceKobo,
    this.sort = OfferSort.price,
  });

  final String query;
  final String? category;
  final int? townId;
  final bool openNow;
  final bool noPrescription;
  final bool inStock;
  final int? minPriceKobo;
  final int? maxPriceKobo;
  final OfferSort sort;

  OfferFilters copyWith({
    String? query,
    Object? category = _keep,
    Object? townId = _keep,
    bool? openNow,
    bool? noPrescription,
    bool? inStock,
    Object? minPriceKobo = _keep,
    Object? maxPriceKobo = _keep,
    OfferSort? sort,
  }) => OfferFilters(
    query: query ?? this.query,
    category: identical(category, _keep) ? this.category : category as String?,
    townId: identical(townId, _keep) ? this.townId : townId as int?,
    openNow: openNow ?? this.openNow,
    noPrescription: noPrescription ?? this.noPrescription,
    inStock: inStock ?? this.inStock,
    minPriceKobo: identical(minPriceKobo, _keep)
        ? this.minPriceKobo
        : minPriceKobo as int?,
    maxPriceKobo: identical(maxPriceKobo, _keep)
        ? this.maxPriceKobo
        : maxPriceKobo as int?,
    sort: sort ?? this.sort,
  );

  static const Object _keep = Object();

  bool get hasPrice => minPriceKobo != null || maxPriceKobo != null;

  /// How many filters are on, not counting the search text or the category.
  int get activeCount =>
      (townId != null ? 1 : 0) +
      (openNow ? 1 : 0) +
      (noPrescription ? 1 : 0) +
      (inStock ? 1 : 0) +
      (hasPrice ? 1 : 0);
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
