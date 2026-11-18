import 'dart:math';

import '../../../core/format/money.dart';
import '../domain/entities/shop_entities.dart';
import '../domain/repositories/catalog_repository.dart';
import '../domain/repositories/checkout_repository.dart';

// Stand-ins for contract update #2/#3 endpoints, which are PLANNED, not live.
// The pricing here only imitates the server so the screens can be shown.
// Replace with Dio implementations when Chat A posts "LIVE". The real app
// never computes fees itself.

class _Stock {
  const _Stock(this.pharmacyId, this.name, this.city, this.priceKobo, this.qty);
  final int pharmacyId;
  final String name;
  final String city;
  final int priceKobo;
  final int qty;
}

class _Item {
  const _Item(this.medicine, this.stock);
  final CatalogMedicine medicine;
  final List<_Stock> stock;
}

const _lekki = 'Lekki';
const _ikeja = 'Ikeja';

final List<_Item> _catalog = [
  _item(
    1,
    'Paracetamol',
    'Paracetamol',
    'Pain & fever',
    '500 mg',
    'Tablet',
    false,
    'Relieves mild pain and fever.',
    [
      const _Stock(1, 'HealthPlus Lekki', _lekki, 120000, 80),
      const _Stock(2, 'MedPoint Ikeja', _ikeja, 150000, 40),
    ],
  ),
  _item(
    2,
    'Vitamin C',
    'Ascorbic acid',
    'Vitamins',
    '1000 mg',
    'Effervescent',
    false,
    'Daily immune support.',
    [const _Stock(1, 'HealthPlus Lekki', _lekki, 280000, 30)],
  ),
  _item(
    3,
    'Ibuprofen',
    'Ibuprofen',
    'Pain & fever',
    '400 mg',
    'Tablet',
    false,
    'Anti-inflammatory pain relief. Take with food.',
    [
      const _Stock(2, 'MedPoint Ikeja', _ikeja, 210000, 25),
      const _Stock(1, 'HealthPlus Lekki', _lekki, 190000, 5),
    ],
  ),
  _item(
    4,
    'Amoxicillin',
    'Amoxicillin',
    'Antibiotics',
    '500 mg',
    'Capsule',
    true,
    'Antibiotic. Needs a valid prescription.',
    [
      const _Stock(1, 'HealthPlus Lekki', _lekki, 450000, 20),
      const _Stock(2, 'MedPoint Ikeja', _ikeja, 480000, 12),
    ],
  ),
  _item(
    5,
    'Metformin',
    'Metformin',
    'Diabetes',
    '500 mg',
    'Tablet',
    true,
    'For type 2 diabetes. Needs a valid prescription.',
    [const _Stock(2, 'MedPoint Ikeja', _ikeja, 320000, 50)],
  ),
  _item(
    6,
    'Oral rehydration salts',
    'ORS',
    'Digestive',
    null,
    'Sachet',
    false,
    'Replaces fluids and salts lost to diarrhoea.',
    [
      const _Stock(1, 'HealthPlus Lekki', _lekki, 90000, 100),
      const _Stock(2, 'MedPoint Ikeja', _ikeja, 100000, 60),
    ],
  ),
];

_Item _item(
  int id,
  String name,
  String generic,
  String category,
  String? strength,
  String form,
  bool rx,
  String description,
  List<_Stock> stock,
) {
  final cheapest = stock.map((s) => s.priceKobo).reduce(min);
  return _Item(
    CatalogMedicine(
      id: id,
      name: name,
      genericName: generic,
      category: category,
      strength: strength,
      dosageForm: form,
      requiresPrescription: rx,
      description: description,
      fromPriceKobo: cheapest,
      pharmaciesAvailable: stock.length,
    ),
    stock,
  );
}

class MockCatalogRepository implements CatalogRepository {
  MockCatalogRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;

  @override
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
    String? town,
    int? townId,
  }) async {
    await Future<void>.delayed(delay);
    final q = query.trim().toLowerCase();
    final matches = [
      for (final i in _catalog)
        if ((q.isEmpty ||
                i.medicine.name.toLowerCase().contains(q) ||
                (i.medicine.genericName ?? '').toLowerCase().contains(q)) &&
            (category == null || i.medicine.category == category))
          i.medicine,
    ];
    return CatalogResult(
      items: matches.skip(offset).take(limit).toList(),
      total: matches.length,
    );
  }

  /// Sample offers for demo builds and tests, filtered like the server does.
  @override
  Future<OffersResult> offers({
    OfferFilters filters = const OfferFilters(),
    int offset = 0,
    int limit = 20,
  }) async {
    await Future<void>.delayed(delay);
    final q = filters.query.trim().toLowerCase();
    final rows = <CatalogOffer>[
      for (final i in _catalog)
        for (final s in i.stock)
          CatalogOffer(
            medicineId: i.medicine.id,
            name: i.medicine.name,
            genericName: i.medicine.genericName,
            strength: i.medicine.strength,
            dosageForm: i.medicine.dosageForm,
            category: i.medicine.category,
            requiresPrescription: i.medicine.requiresPrescription,
            pharmacyId: s.pharmacyId,
            pharmacyName: s.name,
            town: s.city,
            priceKobo: s.priceKobo,
            lowStock: s.qty <= 5,
          ),
    ].where((o) {
      if (q.isNotEmpty &&
          !o.name.toLowerCase().contains(q) &&
          !(o.genericName ?? '').toLowerCase().contains(q) &&
          !o.pharmacyName.toLowerCase().contains(q)) {
        return false;
      }
      if (filters.category != null && o.category != filters.category) {
        return false;
      }
      if (filters.noPrescription && o.requiresPrescription) return false;
      if (filters.openNow && !o.isOpen) return false;
      if (filters.minPriceKobo != null && o.priceKobo < filters.minPriceKobo!) {
        return false;
      }
      if (filters.maxPriceKobo != null && o.priceKobo > filters.maxPriceKobo!) {
        return false;
      }
      return true;
    }).toList()
      ..sort(
        (a, b) => filters.sort == OfferSort.name
            ? a.title.compareTo(b.title) != 0
                ? a.title.compareTo(b.title)
                : a.priceKobo.compareTo(b.priceKobo)
            : a.priceKobo != b.priceKobo
                ? a.priceKobo.compareTo(b.priceKobo)
                : a.title.compareTo(b.title),
      );
    return OffersResult(
      items: rows.skip(offset).take(limit).toList(),
      total: rows.length,
    );
  }

  @override
  Future<MedicineDetail> detail(int medicineId, {String? town, int? townId}) async {
    await Future<void>.delayed(delay);
    final item = _catalog.firstWhere(
      (i) => i.medicine.id == medicineId,
      orElse: () => throw StateError('Medicine not found'),
    );
    return MedicineDetail(
      medicine: item.medicine,
      offers: [
        for (final s in item.stock)
          MedicineOffer(
            pharmacyId: s.pharmacyId,
            pharmacyName: s.name,
            city: s.city,
            priceKobo: s.priceKobo,
            stockQuantity: s.qty,
          ),
      ],
    );
  }
}

class MockCheckoutRepository implements CheckoutRepository {
  MockCheckoutRepository({this.delay = const Duration(milliseconds: 500)});

  final Duration delay;
  final Map<int, CheckoutOrder> _orders = {};
  final Map<int, int> _reads = {};
  final Map<String, PaymentSession> _paid = {};
  int _nextId = 9000;

  static const _minSubtotalKobo = 200000;
  static const _deliveryFeeKobo = 60000;

  static int serviceFeeFor(int subtotalKobo) =>
      19990 + 10000 * (subtotalKobo ~/ 1000000);

  @override
  Future<CheckoutOrder> checkout({
    required int pharmacyId,
    required String deliveryAddress,
    required List<CheckoutItem> items,
    String? deliveryTown,
    int? deliveryTownId,
  }) async {
    await Future<void>.delayed(delay);
    if (items.isEmpty) throw const CheckoutRejected('Your cart is empty.');
    if (deliveryAddress.trim().isEmpty) {
      throw const CheckoutRejected('Enter a delivery address.');
    }

    final lines = <OrderLine>[];
    var rx = false;
    for (final line in items) {
      if (line.quantity < 1) {
        throw const CheckoutRejected('Quantity must be at least 1.');
      }
      final item = _catalog.firstWhere(
        (i) => i.medicine.id == line.medicineId,
        orElse: () => throw const CheckoutRejected(
          'A medicine in your cart is unavailable.',
        ),
      );
      final stock = item.stock.where((s) => s.pharmacyId == pharmacyId);
      if (stock.isEmpty) {
        throw CheckoutRejected(
          '${item.medicine.title} is not sold by this pharmacy.',
        );
      }
      if (line.quantity > stock.first.qty) {
        throw CheckoutRejected('Not enough stock for ${item.medicine.title}.');
      }
      rx = rx || item.medicine.requiresPrescription;
      lines.add(
        OrderLine(
          medicineId: item.medicine.id,
          medicineName: item.medicine.title,
          unitPriceKobo: stock.first.priceKobo,
          quantity: line.quantity,
        ),
      );
    }

    final subtotal = lines.fold<int>(0, (s, l) => s + l.lineTotalKobo);
    if (subtotal < _minSubtotalKobo) {
      throw CheckoutRejected(
        'The minimum order is ${formatNaira(_minSubtotalKobo)} for medicines, before fees.',
      );
    }
    final service = serviceFeeFor(subtotal);
    final id = _nextId++;
    final order = CheckoutOrder(
      id: id,
      status: 'pending',
      prescriptionRequired: rx,
      deliveryAddress: deliveryAddress.trim(),
      items: lines,
      subtotalKobo: subtotal,
      serviceFeeKobo: service,
      deliveryFeeKobo: _deliveryFeeKobo,
      totalKobo: subtotal + service + _deliveryFeeKobo,
      prescriptionReview: rx
          ? PrescriptionReview.pending
          : PrescriptionReview.notRequired,
      paymentAllowed: !rx,
      deliveryCode: _newCode(),
      createdAt: DateTime.now(),
      deliveryTown: deliveryTown,
    );
    _orders[id] = order;
    return order;
  }

  @override
  Future<CheckoutOrder> getOrder(int orderId) async {
    await Future<void>.delayed(delay);
    final order = _orders[orderId];
    if (order == null) throw const CheckoutRejected('Order not found.');
    final reads = _reads.update(orderId, (n) => n + 1, ifAbsent: () => 1);
    // Demo: a pharmacist "approves" a prescription order after a few checks.
    if (order.isWaitingForReview && reads >= 3) {
      final approved = _copy(
        order,
        review: PrescriptionReview.approved,
        paymentAllowed: true,
      );
      _orders[orderId] = approved;
      return approved;
    }
    return order;
  }

  @override
  Future<PaymentSession> startPayment(
    int orderId, {
    required String idempotencyKey,
  }) async {
    await Future<void>.delayed(delay);
    final order = _orders[orderId];
    if (order == null) throw const CheckoutRejected('Order not found.');
    if (!order.paymentAllowed) {
      throw const CheckoutRejected('Prescription review required');
    }
    return _paid.putIfAbsent(
      idempotencyKey,
      () => PaymentSession(
        Uri.parse('https://checkout.paystack.com/demo-$orderId'),
      ),
    );
  }

  @override
  Future<CheckoutOrder> cancel(int orderId) async {
    await Future<void>.delayed(delay);
    final o = _orders[orderId];
    if (o == null) throw const CheckoutRejected('Order not found.');
    if (o.status != 'pending') {
      throw const CheckoutRejected(
        'This order has been paid, so it cannot be cancelled here. '
        'Please contact support.',
      );
    }
    final cancelled = CheckoutOrder(
      id: o.id,
      status: 'rejected',
      prescriptionRequired: o.prescriptionRequired,
      deliveryAddress: o.deliveryAddress,
      items: o.items,
      subtotalKobo: o.subtotalKobo,
      serviceFeeKobo: o.serviceFeeKobo,
      deliveryFeeKobo: o.deliveryFeeKobo,
      totalKobo: o.totalKobo,
      prescriptionReview: o.prescriptionReview,
      paymentAllowed: false,
      createdAt: o.createdAt,
    );
    _orders[orderId] = cancelled;
    return cancelled;
  }

  static String _newCode() =>
      Random.secure().nextInt(10000).toString().padLeft(4, '0');

  static CheckoutOrder _copy(
    CheckoutOrder o, {
    required PrescriptionReview review,
    required bool paymentAllowed,
  }) => CheckoutOrder(
    id: o.id,
    status: o.status,
    prescriptionRequired: o.prescriptionRequired,
    deliveryAddress: o.deliveryAddress,
    items: o.items,
    subtotalKobo: o.subtotalKobo,
    serviceFeeKobo: o.serviceFeeKobo,
    deliveryFeeKobo: o.deliveryFeeKobo,
    totalKobo: o.totalKobo,
    prescriptionReview: review,
    paymentAllowed: paymentAllowed,
    deliveryCode: o.deliveryCode,
    createdAt: o.createdAt,
    deliveryTown: o.deliveryTown,
  );
}
