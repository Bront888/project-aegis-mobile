import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/state_views.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/coverage/data/mock_coverage_repository.dart';
import 'package:project_aegis_mobile/features/coverage/domain/coverage.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/town_store.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/uploaded_document.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/document_upload_repository.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_prescription.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_shop_repositories.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/domain/payment_launcher.dart';
import 'package:project_aegis_mobile/features/shop/domain/repositories/catalog_repository.dart';
import 'package:project_aegis_mobile/features/shop/domain/repositories/checkout_repository.dart';
import 'package:project_aegis_mobile/features/shop/presentation/controllers/cart_controller.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/cart_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/catalog_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/checkout_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/order_payment_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _paracetamol = CatalogMedicine(
  id: 1,
  name: 'Paracetamol',
  strength: '500 mg',
  requiresPrescription: false,
  fromPriceKobo: 120000,
  pharmaciesAvailable: 2,
  category: 'Pain & fever',
  dosageForm: 'Tablet',
);

const _amoxicillin = CatalogMedicine(
  id: 4,
  name: 'Amoxicillin',
  strength: '500 mg',
  requiresPrescription: true,
  fromPriceKobo: 450000,
  pharmaciesAvailable: 1,
  category: 'Antibiotics',
  dosageForm: 'Capsule',
);

const _offer = MedicineOffer(
  pharmacyId: 1,
  pharmacyName: 'HealthPlus Lekki',
  city: 'Lekki',
  priceKobo: 120000,
  stockQuantity: 10,
);

class _FakeCatalog implements CatalogRepository {
  List<CatalogMedicine> items = const [_paracetamol, _amoxicillin];
  Completer<void>? gate;
  Object? failure;
  String? lastQuery;
  String? lastSearchTown;
  String? lastDetailTown;

  @override
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
    String? town,
    int? townId,
  }) async {
    lastQuery = query;
    lastSearchTown = town;
    if (gate != null) await gate!.future;
    if (failure != null) throw failure!;
    final matched = [
      for (final m in items)
        if (query.isEmpty || m.name.toLowerCase().contains(query.toLowerCase()))
          m,
    ];
    return CatalogResult(items: matched, total: matched.length);
  }

  @override
  Future<OffersResult> offers({
    OfferFilters filters = const OfferFilters(),
    int offset = 0,
    int limit = 20,
  }) async {
    lastQuery = filters.query;
    if (gate != null) await gate!.future;
    if (failure != null) throw failure!;
    final q = filters.query.toLowerCase();
    final rows = [
      for (final m in items)
        if (q.isEmpty || m.name.toLowerCase().contains(q))
          CatalogOffer(
            medicineId: m.id,
            name: m.name,
            strength: m.strength,
            dosageForm: m.dosageForm,
            category: m.category,
            requiresPrescription: m.requiresPrescription,
            pharmacyId: _offer.pharmacyId,
            pharmacyName: _offer.pharmacyName,
            town: _offer.city,
            priceKobo: _offer.priceKobo,
          ),
    ];
    return OffersResult(items: rows, total: rows.length);
  }

  @override
  Future<MedicineDetail> detail(int medicineId, {String? town, int? townId}) async {
    lastDetailTown = town;
    if (failure != null) throw failure!;
    return MedicineDetail(
      medicine: items.firstWhere((m) => m.id == medicineId),
      offers: const [_offer],
    );
  }
}

class _FakeCheckout implements CheckoutRepository {
  _FakeCheckout(this.order);

  CheckoutOrder order;
  int? checkoutPharmacyId;
  String? checkoutAddress;
  String? checkoutTown;
  List<CheckoutItem>? checkoutItems;
  CheckoutRejected? rejection;
  final List<String> paymentKeys = [];

  @override
  Future<CheckoutOrder> checkout({
    required int pharmacyId,
    required String deliveryAddress,
    required List<CheckoutItem> items,
    String? deliveryTown,
    int? deliveryTownId,
  }) async {
    checkoutPharmacyId = pharmacyId;
    checkoutTown = deliveryTown;
    checkoutAddress = deliveryAddress;
    checkoutItems = items;
    if (rejection != null) throw rejection!;
    return order;
  }

  @override
  Future<CheckoutOrder> getOrder(int orderId) async => order;

  @override
  Future<PaymentSession> startPayment(
    int orderId, {
    required String idempotencyKey,
  }) async {
    paymentKeys.add(idempotencyKey);
    if (!order.paymentAllowed) {
      throw const CheckoutRejected('Prescription review required');
    }
    return PaymentSession(Uri.parse('https://checkout.paystack.com/$orderId'));
  }

  final List<int> cancelled = [];
  CheckoutRejected? cancelRejection;

  @override
  Future<CheckoutOrder> cancel(int orderId) async {
    cancelled.add(orderId);
    if (cancelRejection != null) throw cancelRejection!;
    order = _order(status: 'rejected', paymentAllowed: false);
    return order;
  }
}

/// Production defaults to the live API, so every test passes its fakes or
/// the mocks explicitly and nothing here can reach the network.
ShopDependencies _deps({
  CatalogRepository? catalog,
  CheckoutRepository? checkout,
  DocumentUploadRepository? uploads,
  PatientPrescriptionsRepository? prescriptions,
  PaymentLauncher? payment,
  TownStore? towns,
}) {
  final explicitCatalog =
      catalog ?? MockCatalogRepository(delay: Duration.zero);
  final explicitCheckout =
      checkout ?? MockCheckoutRepository(delay: Duration.zero);
  // Shopping starts with a town; tests begin with one already chosen.
  final chosenTowns =
      towns ??
      (TownStore()..select(const Town(town: 'otukpo', displayName: 'Otukpo')));
  final coverage = MockCoverageRepository(delay: Duration.zero);
  final explicitUploads =
      uploads ?? const MockDocumentUploadRepository(delay: Duration.zero);
  final explicitPrescriptions = prescriptions ?? MockPrescriptionsRepository();
  return payment == null
      ? ShopDependencies(
          catalog: explicitCatalog,
          checkout: explicitCheckout,
          uploads: explicitUploads,
          prescriptions: explicitPrescriptions,
          coverage: coverage,
          towns: chosenTowns,
        )
      : ShopDependencies(
          catalog: explicitCatalog,
          checkout: explicitCheckout,
          uploads: explicitUploads,
          prescriptions: explicitPrescriptions,
          coverage: coverage,
          towns: chosenTowns,
          payment: payment,
        );
}

class _FakeUploads implements DocumentUploadRepository {
  @override
  Future<UploadedDocument?> pickAndUpload({required String kind}) async =>
      const UploadedDocument(reference: 'docs/test.pdf', fileName: 'test.pdf');
}

class _FakePrescriptions implements PatientPrescriptionsRepository {
  String? submitted;

  @override
  Future<PatientPrescription?> getForOrder(int orderId) async => null;

  @override
  Future<PatientPrescription> submit({
    required int orderId,
    required String documentReference,
  }) async {
    submitted = documentReference;
    return PatientPrescription(
      id: 1,
      orderId: orderId,
      documentReference: documentReference,
      status: 'pending',
    );
  }
}

class _RecordingLauncher implements PaymentLauncher {
  final List<Uri> opened = [];
  bool result = true;

  @override
  Future<bool> open(PaymentSession session) async {
    opened.add(session.authorizationUrl);
    return result;
  }
}

class _UntrustedCheckout extends _FakeCheckout {
  _UntrustedCheckout(super.order);

  @override
  Future<PaymentSession> startPayment(
    int orderId, {
    required String idempotencyKey,
  }) async {
    paymentKeys.add(idempotencyKey);
    return PaymentSession(Uri.parse('https://pay.evil.example/$orderId'));
  }
}

CheckoutOrder _order({
  PrescriptionReview review = PrescriptionReview.notRequired,
  bool paymentAllowed = true,
  String? deliveryCode,
  String status = 'pending',
}) => CheckoutOrder(
  id: 9001,
  status: status,
  prescriptionRequired: review != PrescriptionReview.notRequired,
  deliveryAddress: '12 Admiralty Way, Lekki',
  items: const [
    OrderLine(
      medicineId: 1,
      medicineName: 'Paracetamol 500 mg',
      unitPriceKobo: 120000,
      quantity: 2,
    ),
  ],
  subtotalKobo: 240000,
  serviceFeeKobo: 19990,
  deliveryFeeKobo: 60000,
  totalKobo: 319990,
  prescriptionReview: review,
  paymentAllowed: paymentAllowed,
  deliveryCode: deliveryCode,
);

Widget _host(Widget child) => MaterialApp(home: child);

void main() {
  group('CatalogPage', () {
    testWidgets('shows a skeleton first, never a spinner', (tester) async {
      final catalog = _FakeCatalog()..gate = Completer<void>();
      await tester.pumpWidget(
        _host(CatalogPage(dependencies: _deps(catalog: catalog))),
      );

      expect(find.byType(SkeletonShimmer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      catalog.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    });

    testWidgets('an empty catalog is a friendly empty state, not an error', (
      tester,
    ) async {
      final catalog = _FakeCatalog()..items = const [];
      await tester.pumpWidget(
        _host(CatalogPage(dependencies: _deps(catalog: catalog))),
      );
      await tester.pumpAndSettle();

      expect(find.text('No medicines yet'), findsOneWidget);
      expect(find.byType(ErrorState), findsNothing);
    });

    testWidgets('marks prescription medicines', (tester) async {
      await tester.pumpWidget(
        _host(CatalogPage(dependencies: _deps(catalog: _FakeCatalog()))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Prescription'), findsOneWidget);
    });

    testWidgets('a failed load offers a retry', (tester) async {
      final catalog = _FakeCatalog()..failure = Exception('offline');
      await tester.pumpWidget(
        _host(CatalogPage(dependencies: _deps(catalog: catalog))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Try again'), findsOneWidget);

      catalog.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    });

    testWidgets('typing searches the catalog', (tester) async {
      final catalog = _FakeCatalog();
      await tester.pumpWidget(
        _host(CatalogPage(dependencies: _deps(catalog: catalog))),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'amox');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(catalog.lastQuery, 'amox');
      expect(find.text('Amoxicillin 500 mg'), findsOneWidget);
      expect(find.text('Paracetamol 500 mg'), findsNothing);
    });
  });

  group('CartPage', () {
    testWidgets('an empty cart invites the person to browse', (tester) async {
      await tester.pumpWidget(
        _host(
          CartPage(
            cart: CartController(),
            dependencies: _deps(catalog: _FakeCatalog()),
          ),
        ),
      );

      expect(find.text('Your cart is empty'), findsOneWidget);
    });

    testWidgets('shows the pharmacy and keeps fees off the subtotal', (
      tester,
    ) async {
      final cart = CartController()..add(_paracetamol, _offer);
      await tester.pumpWidget(
        _host(
          CartPage(
            cart: cart,
            dependencies: _deps(catalog: _FakeCatalog()),
          ),
        ),
      );

      expect(find.text('From HealthPlus Lekki'), findsOneWidget);
      expect(find.text('₦1,200'), findsWidgets);
      expect(
        find.text('Service and delivery fees are added at checkout.'),
        findsOneWidget,
      );
    });

    testWidgets('the stepper changes the quantity', (tester) async {
      final cart = CartController()..add(_paracetamol, _offer);
      await tester.pumpWidget(
        _host(
          CartPage(
            cart: cart,
            dependencies: _deps(catalog: _FakeCatalog()),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.add_rounded));
      await tester.pumpAndSettle();
      expect(cart.lines.single.quantity, 2);
    });
  });

  group('CheckoutPage', () {
    Future<CartController> cartWith(
      WidgetTester tester,
      CatalogMedicine medicine,
    ) async {
      final cart = CartController();
      cart.add(medicine, _offer);
      cart.setQuantity(medicine.id, 2);
      return cart;
    }

    testWidgets('refuses a short address and never calls checkout', (
      tester,
    ) async {
      useTallScreen(tester);
      final checkout = _FakeCheckout(_order());
      final cart = await cartWith(tester, _paracetamol);

      await tester.pumpWidget(
        _host(
          CheckoutPage(
            cart: cart,
            dependencies: _deps(checkout: checkout),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'Lekki');
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(
        find.text('Give a full address so the rider can find you.'),
        findsOneWidget,
      );
      expect(checkout.checkoutPharmacyId, isNull);
    });

    testWidgets('sends ids, quantities and the address, never a price', (
      tester,
    ) async {
      useTallScreen(tester);
      final checkout = _FakeCheckout(_order());
      final cart = await cartWith(tester, _paracetamol);

      await tester.pumpWidget(
        _host(
          CheckoutPage(
            cart: cart,
            dependencies: _deps(checkout: checkout),
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField),
        '12 Admiralty Way, Lekki',
      );
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(checkout.checkoutPharmacyId, 1);
      expect(checkout.checkoutAddress, '12 Admiralty Way, Lekki');
      expect(checkout.checkoutTown, 'Otukpo');
      expect(checkout.checkoutItems!.single.toJson(), {
        'medicine_id': 1,
        'quantity': 2,
      });
      expect(cart.isEmpty, isTrue);
    });

    testWidgets('asks for a prescription when the cart needs one', (
      tester,
    ) async {
      useTallScreen(tester);
      final prescriptions = _FakePrescriptions();
      final cart = await cartWith(tester, _amoxicillin);

      await tester.pumpWidget(
        _host(
          CheckoutPage(
            cart: cart,
            dependencies: _deps(
              checkout: _FakeCheckout(
                _order(
                  review: PrescriptionReview.pending,
                  paymentAllowed: false,
                ),
              ),
              uploads: _FakeUploads(),
              prescriptions: prescriptions,
            ),
          ),
        ),
      );

      expect(find.text('Your prescription'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        '12 Admiralty Way, Lekki',
      );
      await tester.tap(find.text('Prescription').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(prescriptions.submitted, 'docs/test.pdf');
    });

    testWidgets('a rejected checkout shows the reason the server gave', (
      tester,
    ) async {
      useTallScreen(tester);
      final checkout = _FakeCheckout(_order())
        ..rejection = const CheckoutRejected(
          'Not enough stock for Paracetamol 500 mg.',
        );
      final cart = await cartWith(tester, _paracetamol);

      await tester.pumpWidget(
        _host(
          CheckoutPage(
            cart: cart,
            dependencies: _deps(checkout: checkout),
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField),
        '12 Admiralty Way, Lekki',
      );
      await tester.tap(find.text('Place order'));
      await tester.pumpAndSettle();

      expect(
        find.text('Not enough stock for Paracetamol 500 mg.'),
        findsOneWidget,
      );
      expect(cart.isEmpty, isFalse);
    });
  });

  group('OrderPaymentPage', () {
    testWidgets('a prescription under review hides Pay and explains the wait', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order(
        review: PrescriptionReview.pending,
        paymentAllowed: false,
      );
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(checkout: _FakeCheckout(order)),
          ),
        ),
      );
      await tester.pump();

      expect(
        find.text('Waiting for the pharmacist to check your prescription'),
        findsOneWidget,
      );
      expect(find.text('Pay now'), findsNothing);
    });

    testWidgets('shows the fee breakdown with two decimals', (tester) async {
      useTallScreen(tester);
      final order = _order();
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(checkout: _FakeCheckout(order)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('₦199.90'), findsOneWidget);
      expect(find.text('₦600'), findsOneWidget);
      expect(find.text('₦3,199.90'), findsOneWidget);
    });

    testWidgets('an approved order can pay, and opens only Paystack', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order(review: PrescriptionReview.approved);
      final launcher = _RecordingLauncher();
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(
              checkout: _FakeCheckout(order),
              payment: launcher,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(launcher.opened.single.host, 'checkout.paystack.com');
    });

    testWidgets('an address that is not Paystack is never opened', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order();
      final launcher = _RecordingLauncher();
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(
              checkout: _UntrustedCheckout(order),
              payment: launcher,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(launcher.opened, isEmpty);
      expect(
        find.text('We could not verify the payment page. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets('retrying a failed attempt reuses the idempotency key', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order();
      final checkout = _FakeCheckout(order);
      final launcher = _RecordingLauncher()..result = false;
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(checkout: checkout, payment: launcher),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(checkout.paymentKeys, hasLength(2));
      expect(checkout.paymentKeys.first, checkout.paymentKeys.last);
    });

    testWidgets('a page that will not open says so plainly, without the URL', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order();
      final launcher = _RecordingLauncher()..result = false;
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(
              checkout: _FakeCheckout(order),
              payment: launcher,
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'We could not open the payment page. Your order is saved. '
          'Tap Pay to try again.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('paystack.com'), findsNothing);
      expect(find.text('Pay now'), findsOneWidget);
    });

    testWidgets('an unpaid order can be cancelled after confirming', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order();
      final checkout = _FakeCheckout(order);
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(checkout: checkout),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Cancel order'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep order'));
      await tester.pumpAndSettle();
      expect(checkout.cancelled, isEmpty);

      await tester.tap(find.text('Cancel order'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel order'));
      await tester.pumpAndSettle();

      expect(checkout.cancelled, [order.id]);
      expect(
        find.text('This order was cancelled. Nothing was charged.'),
        findsOneWidget,
      );
      expect(find.text('Pay now'), findsNothing);
      expect(find.text('Cancel order'), findsNothing);
    });

    testWidgets('a paid order offers no cancel; a refusal is shown plainly', (
      tester,
    ) async {
      useTallScreen(tester);
      final paid = _order(status: 'processing', paymentAllowed: false);
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: paid.id,
            initialOrder: paid,
            dependencies: _deps(checkout: _FakeCheckout(paid)),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Cancel order'), findsNothing);

      final order = _order();
      final checkout = _FakeCheckout(order)
        ..cancelRejection = const CheckoutRejected(
          'This order has been paid. Please contact support.',
        );
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            key: const ValueKey('second'),
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(checkout: checkout),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Cancel order'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel order'));
      await tester.pumpAndSettle();

      expect(
        find.text('This order has been paid. Please contact support.'),
        findsOneWidget,
      );
    });

    testWidgets('the delivery code is hidden until the patient shows it', (
      tester,
    ) async {
      useTallScreen(tester);
      final order = _order(deliveryCode: '4821');
      await tester.pumpWidget(
        _host(
          OrderPaymentPage(
            orderId: order.id,
            initialOrder: order,
            dependencies: _deps(checkout: _FakeCheckout(order)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('• • • •'), findsOneWidget);
      expect(find.text('4 8 2 1'), findsNothing);

      await tester.tap(find.byTooltip('Show code'));
      await tester.pumpAndSettle();
      expect(find.text('4 8 2 1'), findsOneWidget);
    });
  });
}
