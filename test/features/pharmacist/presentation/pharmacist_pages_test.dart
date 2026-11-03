import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/status_donut.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/inventory_item.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/payout_account.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_stats.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/payout_account_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_inventory_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_stats_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/payout_account_page.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_insights_page.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_inventory_page.dart';

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The insights page animates forever (the live dot), so settling would hang.
Future<void> pumpLoaded(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 1000));
}

const _stats = PharmacistStats(
  rangeDays: 7,
  totalOrders: 12,
  prescriptionOrders: 5,
  revenueKobo: 1540000,
  queue: PharmacistQueue(
    pending: 3,
    processing: 2,
    readyForDelivery: 1,
    prescriptionsAwaitingReview: 4,
  ),
  statusBreakdown: [
    PharmacistStatusCount(status: 'pending', count: 3),
    PharmacistStatusCount(status: 'delivered', count: 7),
  ],
  ordersPerDay: [
    PharmacistDayStat(date: '2026-10-31', orders: 4, delivered: 3),
    PharmacistDayStat(date: '2026-11-01', orders: 8, delivered: 5),
  ],
  revenuePerDay: [
    PharmacistRevenueDay(date: '2026-10-31', amountKobo: 420000),
    PharmacistRevenueDay(date: '2026-11-01', amountKobo: 1120000),
  ],
  topMedicines: [
    PharmacistTopMedicine(
      medicineName: 'Paracetamol 500 mg',
      orders: 4,
      quantity: 9,
    ),
  ],
);

class _FakeStats implements PharmacistStatsRepository {
  Completer<void>? gate;
  Object? failure;
  int? lastDays;
  int calls = 0;

  @override
  Future<PharmacistStats> getStats({int days = 7}) async {
    calls++;
    lastDays = days;
    if (gate != null) await gate!.future;
    if (failure != null) throw failure!;
    return _stats;
  }
}

class _FakeInventory implements PharmacistInventoryRepository {
  _FakeInventory({this.items = const []});

  List<InventoryItem> items;
  Completer<void>? gate;
  Object? failure;
  int? savedPriceKobo;
  int? savedStock;
  bool? savedAvailable;

  @override
  Future<List<InventoryItem>> list() async {
    if (gate != null) await gate!.future;
    if (failure != null) throw failure!;
    return items;
  }

  @override
  Future<InventoryItem> save({
    required int medicineId,
    required int priceKobo,
    required int stockQuantity,
    required bool isAvailable,
  }) async {
    savedPriceKobo = priceKobo;
    savedStock = stockQuantity;
    savedAvailable = isAvailable;
    return InventoryItem(
      medicineId: medicineId,
      name: 'Paracetamol',
      strength: '500 mg',
      priceKobo: priceKobo,
      stockQuantity: stockQuantity,
      isAvailable: isAvailable,
    );
  }

  @override
  Future<void> remove(int medicineId) async {}
}

class _FakePayouts implements PayoutAccountRepository {
  _FakePayouts({this.account});

  PayoutAccount? account;
  int resolveCalls = 0;
  String? savedNumber;
  Object? resolveFailure;

  @override
  Future<List<Bank>> banks() async => const [
        Bank(code: '044', name: 'Access Bank'),
        Bank(code: '058', name: 'Guaranty Trust Bank'),
      ];

  @override
  Future<PayoutAccount?> current() async => account;

  @override
  Future<String> resolve({
    required String bankCode,
    required String accountNumber,
  }) async {
    resolveCalls++;
    if (resolveFailure != null) throw resolveFailure!;
    return 'OSBRONT DEMO PHARMACY LTD';
  }

  @override
  Future<PayoutAccount> save({
    required String bankCode,
    required String accountNumber,
    required String accountHolder,
    required String settlementSchedule,
  }) async {
    savedNumber = accountNumber;
    return account = PayoutAccount(
      bankName: 'Access Bank',
      accountName: 'OSBRONT DEMO PHARMACY LTD',
      accountLast4: accountNumber.substring(accountNumber.length - 4),
      accountHolder: accountHolder,
      settlementSchedule: settlementSchedule,
      status: account == null ? 'active' : 'pending_approval',
    );
  }
}

void main() {
  group('PharmacistInsightsPage', () {
    testWidgets('skeleton first, then the live numbers', (tester) async {
      useTallScreen(tester);
      final repository = _FakeStats()..gate = Completer<void>();
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInsightsPage(repository: repository),
      ));

      expect(find.byType(SkeletonShimmer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      repository.gate!.complete();
      await pumpLoaded(tester);

      expect(find.text('₦15,400'), findsOneWidget);
      expect(find.byType(StatusDonut), findsOneWidget);
      expect(find.text('Paracetamol 500 mg'), findsOneWidget);
    });

    testWidgets('shows the live queue, not a day total', (tester) async {
      useTallScreen(tester);
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInsightsPage(repository: _FakeStats()),
      ));
      await pumpLoaded(tester);

      expect(find.text('Waiting on you'), findsOneWidget);
      expect(find.text('Prescriptions to review'), findsOneWidget);
    });

    testWidgets('switching to 30 days asks the server for 30 days', (tester) async {
      useTallScreen(tester);
      final repository = _FakeStats();
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInsightsPage(repository: repository),
      ));
      await pumpLoaded(tester);

      await tester.tap(find.text('30 days'));
      await pumpLoaded(tester);

      expect(repository.lastDays, 30);
    });

    testWidgets('a failed load offers a retry', (tester) async {
      useTallScreen(tester);
      final repository = _FakeStats()..failure = Exception('offline');
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInsightsPage(repository: repository),
      ));
      await pumpLoaded(tester);

      expect(find.text('Try again'), findsOneWidget);

      repository.failure = null;
      await tester.tap(find.text('Try again'));
      await pumpLoaded(tester);

      expect(find.text('₦15,400'), findsOneWidget);
    });
  });

  group('PharmacistInventoryPage', () {
    const paracetamol = InventoryItem(
      medicineId: 1,
      name: 'Paracetamol',
      strength: '500 mg',
      priceKobo: 120000,
      stockQuantity: 80,
      isAvailable: true,
    );

    testWidgets('skeleton while loading, never a spinner', (tester) async {
      final repository = _FakeInventory()..gate = Completer<void>();
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInventoryPage(repository: repository),
      ));
      await tester.pump();

      expect(find.byType(SkeletonShimmer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      repository.gate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('an empty inventory explains who adds medicines', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInventoryPage(repository: _FakeInventory()),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Nothing in your inventory yet'), findsOneWidget);
    });

    testWidgets('shows price and stock, and marks what is out of stock', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInventoryPage(
          repository: _FakeInventory(items: const [
            paracetamol,
            InventoryItem(
              medicineId: 4,
              name: 'Amoxicillin',
              strength: '500 mg',
              priceKobo: 450000,
              stockQuantity: 0,
              isAvailable: false,
            ),
          ]),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('₦1,200'), findsOneWidget);
      expect(find.text('80 in stock'), findsOneWidget);
      expect(find.text('Out of stock'), findsOneWidget);
      expect(find.text('Hidden'), findsOneWidget);
    });

    testWidgets('editing sends whole kobo, not a rounded naira', (tester) async {
      final repository = _FakeInventory(items: const [paracetamol]);
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInventoryPage(repository: repository),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Paracetamol 500 mg'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '1999.99');
      await tester.enterText(find.byType(TextFormField).last, '7');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(repository.savedPriceKobo, 199999);
      expect(repository.savedStock, 7);
    });

    testWidgets('a price of zero is refused before any call', (tester) async {
      final repository = _FakeInventory(items: const [paracetamol]);
      await tester.pumpWidget(MaterialApp(
        home: PharmacistInventoryPage(repository: repository),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Paracetamol 500 mg'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '0');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('The price must be above zero'), findsOneWidget);
      expect(repository.savedPriceKobo, isNull);
    });
  });

  group('PayoutAccountPage', () {
    testWidgets('an existing account shows only the last four digits', (tester) async {
      useTallScreen(tester);
      await tester.pumpWidget(MaterialApp(
        home: PayoutAccountPage(
          repository: _FakePayouts(
            account: const PayoutAccount(
              bankName: 'Access Bank',
              accountName: 'OSBRONT DEMO PHARMACY LTD',
              accountLast4: '6789',
              accountHolder: 'business',
              settlementSchedule: 'auto',
              status: 'active',
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('•••• •••• 6789'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.textContaining('0123456789'), findsNothing);
    });

    testWidgets('saving is blocked until the name is checked', (tester) async {
      useTallScreen(tester);
      final repository = _FakePayouts();
      await tester.pumpWidget(MaterialApp(
        home: PayoutAccountPage(repository: repository),
      ));
      await tester.pumpAndSettle();

      final save = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(save.onPressed, isNull);
      expect(repository.resolveCalls, 0);
    });

    testWidgets('typing the number does not resolve it on its own', (tester) async {
      useTallScreen(tester);
      final repository = _FakePayouts();
      await tester.pumpWidget(MaterialApp(
        home: PayoutAccountPage(repository: repository),
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '0123456789');
      await tester.pumpAndSettle();

      expect(repository.resolveCalls, 0);
    });

    testWidgets('checking the name then saving sends the number once', (tester) async {
      useTallScreen(tester);
      final repository = _FakePayouts();
      await tester.pumpWidget(MaterialApp(
        home: PayoutAccountPage(repository: repository),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<Bank>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Access Bank').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '0123456789');
      await tester.tap(find.text('Check account name'));
      await tester.pumpAndSettle();

      expect(repository.resolveCalls, 1);
      expect(find.text('OSBRONT DEMO PHARMACY LTD'), findsOneWidget);

      await tester.tap(find.text('Save account'));
      await tester.pumpAndSettle();

      expect(repository.savedNumber, '0123456789');
      expect(find.text('•••• •••• 6789'), findsOneWidget);
    });

    testWidgets('the number is cleared from the form after saving', (tester) async {
      useTallScreen(tester);
      final repository = _FakePayouts();
      await tester.pumpWidget(MaterialApp(
        home: PayoutAccountPage(repository: repository),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<Bank>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Access Bank').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0123456789');
      await tester.tap(find.text('Check account name'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save account'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, '0123456789'), findsNothing);
    });
  });
}
