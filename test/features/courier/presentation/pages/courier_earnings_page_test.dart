import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/courier/domain/entities/courier_earnings.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_earnings_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_earnings_page.dart';

class _FakeCourierEarningsRepository implements CourierEarningsRepository {
  _FakeCourierEarningsRepository(this.summary);
  final CourierEarningsSummary summary;
  bool shouldFail = false;

  @override
  Future<CourierEarningsSummary> getSummary() async {
    if (shouldFail) throw Exception('Unable to load earnings');
    return summary;
  }

  @override
  Future<List<CourierEarning>> getHistory() async => summary.recentEarnings;
}

void main() {
  final earning = CourierEarning(
    id: 1,
    orderId: 42,
    medicineName: 'Amoxicillin',
    amountKobo: 50_000,
    currency: 'NGN',
    status: 'available',
    createdAt: DateTime(2026, 10, 8),
  );

  testWidgets('renders courier earnings summary and recent earnings', (tester) async {
    const summary = CourierEarningsSummary(
      availableBalanceKobo: 150_000,
      pendingEarningsKobo: 50_000,
      totalEarnedKobo: 200_000,
      currency: 'NGN',
      recentEarnings: [],
    );
    final repository = _FakeCourierEarningsRepository(
      CourierEarningsSummary(
        availableBalanceKobo: summary.availableBalanceKobo,
        pendingEarningsKobo: summary.pendingEarningsKobo,
        totalEarnedKobo: summary.totalEarnedKobo,
        currency: summary.currency,
        recentEarnings: [earning],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: CourierEarningsPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Available balance'), findsOneWidget);
    expect(find.text('₦1500.00'), findsOneWidget);
    expect(find.text('₦2000.00'), findsOneWidget);
    expect(find.text('₦500.00'), findsOneWidget);
    expect(find.text('Delivery #42 · Amoxicillin'), findsOneWidget);
    expect(find.text('Withdrawal schedule'), findsOneWidget);
  });

  testWidgets('renders earnings error state', (tester) async {
    final repository = _FakeCourierEarningsRepository(
      const CourierEarningsSummary(
        availableBalanceKobo: 0,
        pendingEarningsKobo: 0,
        totalEarnedKobo: 0,
        currency: 'NGN',
        recentEarnings: [],
      ),
    )..shouldFail = true;

    await tester.pumpWidget(
      MaterialApp(home: CourierEarningsPage(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load your earnings'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('renders empty earnings state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CourierEarningsPage(
          repository: _EmptyCourierEarningsRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Completed delivery earnings will appear here.'), findsOneWidget);
  });
}

class _EmptyCourierEarningsRepository implements CourierEarningsRepository {
  const _EmptyCourierEarningsRepository();

  @override
  Future<CourierEarningsSummary> getSummary() async =>
      const CourierEarningsSummary(
        availableBalanceKobo: 0,
        pendingEarningsKobo: 0,
        totalEarnedKobo: 0,
        currency: 'NGN',
        recentEarnings: [],
      );

  @override
  Future<List<CourierEarning>> getHistory() async => const [];
}
