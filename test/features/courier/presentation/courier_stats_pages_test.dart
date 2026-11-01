import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_stats.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_stats_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_earnings_page.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_home_page.dart';

const _user = AuthenticatedUser(
  id: 1,
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  phoneNumber: '08000000000',
  role: UserRole.courier,
  accessToken: 'token',
  tokenType: 'bearer',
);

class _FakeStats implements CourierStatsRepository {
  _FakeStats({this.failuresBeforeSuccess = 0});

  int failuresBeforeSuccess;
  final requestedDays = <int>[];
  Completer<void>? gate;

  @override
  Future<CourierStats> getStats({int days = 7}) async {
    requestedDays.add(days);
    final wait = gate;
    if (wait != null) await wait.future;
    if (failuresBeforeSuccess > 0) {
      failuresBeforeSuccess--;
      throw StateError('offline');
    }
    return CourierStats(
      rangeDays: days,
      deliveries: 12,
      earningsKobo: 1850000,
      averageEarningKobo: 154167,
      activeDeliveries: 2,
      availableJobs: 7,
      deliveriesPerDay: [
        for (var i = 0; i < days; i++)
          CourierDayStat(
            date: DateTime(
              2026,
              10,
              1,
            ).add(Duration(days: i)).toIso8601String().substring(0, 10),
            deliveries: i % 3,
            earningsKobo: (i % 3) * 150000,
          ),
      ],
    );
  }
}

/// A tall phone, so the whole home list is built and findable.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> pumpLoaded(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 1000));
}

void main() {
  const quiet = Duration(minutes: 5);

  group('CourierHomePage', () {
    Widget host(CourierStatsRepository repo, {ValueChanged<int>? onOpenTab}) =>
        MaterialApp(
          home: CourierHomePage(
            user: _user,
            statsRepository: repo,
            onOpenTab: onOpenTab ?? (_) {},
            pollInterval: quiet,
          ),
        );

    testWidgets('skeleton while loading, then live numbers', (tester) async {
      useTallScreen(tester);
      final repo = _FakeStats()..gate = Completer<void>();
      await tester.pumpWidget(host(repo));

      expect(find.text('Hello, Ada'), findsOneWidget);
      expect(find.text('Checking for jobs…'), findsOneWidget);
      expect(find.byType(SkeletonShimmer), findsWidgets);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      repo.gate!.complete();
      await pumpLoaded(tester);

      expect(find.text('7 jobs waiting for you'), findsOneWidget);
      expect(find.text('Available jobs'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('₦18,500'), findsOneWidget);
      expect(find.text('See 7 jobs available'), findsOneWidget);
    });

    testWidgets('the call to action opens the Deliveries tab', (tester) async {
      useTallScreen(tester);
      int? opened;
      await tester.pumpWidget(host(_FakeStats(), onOpenTab: (i) => opened = i));
      await pumpLoaded(tester);

      final button = find.text('See 7 jobs available');
      await tester.ensureVisible(button);
      await tester.tap(button);

      expect(opened, 1);
    });

    testWidgets('a failed first load offers retry, never an empty screen', (
      tester,
    ) async {
      useTallScreen(tester);
      final repo = _FakeStats(failuresBeforeSuccess: 1);
      await tester.pumpWidget(host(repo));
      await pumpLoaded(tester);

      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Available jobs'), findsNothing);

      await tester.tap(find.text('Try again'));
      await pumpLoaded(tester);

      expect(find.text('Available jobs'), findsOneWidget);
      expect(find.text('Try again'), findsNothing);
    });
  });

  group('CourierEarningsPage', () {
    Widget host(CourierStatsRepository repo) => MaterialApp(
      home: CourierEarningsPage(repository: repo, pollInterval: quiet),
    );

    testWidgets('shows the total and day-by-day list', (tester) async {
      final repo = _FakeStats();
      await tester.pumpWidget(host(repo));

      expect(find.byType(SkeletonShimmer), findsWidgets);

      await pumpLoaded(tester);

      expect(repo.requestedDays, [7]);
      expect(find.text('Earned in the last 7 days'), findsOneWidget);
      expect(find.text('₦18,500'), findsOneWidget);
      expect(find.text('Earnings per day'), findsOneWidget);
      expect(find.text('Day by day'), findsOneWidget);
    });

    testWidgets('switching to 30 days reloads with a skeleton', (tester) async {
      final repo = _FakeStats();
      await tester.pumpWidget(host(repo));
      await pumpLoaded(tester);

      repo.gate = Completer<void>();
      await tester.tap(find.text('30 days'));
      await tester.pump();

      expect(find.byType(SkeletonShimmer), findsWidgets);
      expect(find.text('Earned in the last 7 days'), findsNothing);

      repo.gate!.complete();
      await pumpLoaded(tester);

      expect(repo.requestedDays, contains(30));
      expect(find.text('Earned in the last 30 days'), findsOneWidget);
    });
  });
}
