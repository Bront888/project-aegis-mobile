import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/features/courier/data/repositories/mock_courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/courier/data/repositories/unconnected_courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_job.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/controllers/courier_jobs_controller.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_jobs_page.dart';

/// Pumps frames until [future] completes (timers in fakes need the clock to
/// move, so a plain `await` would hang).
Future<T> settle<T>(WidgetTester tester, Future<T> future) async {
  var done = false;
  late T value;
  future.then((v) {
    value = v;
    done = true;
  });
  for (var i = 0; i < 50 && !done; i++) {
    await tester.pump(const Duration(milliseconds: 5));
  }
  expect(done, isTrue, reason: 'future did not complete');
  return value;
}

Future<void> pumpLoaded(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 700));
}

class _FailingActions extends MockCourierJobsRepository {
  _FailingActions() : super(delay: Duration.zero);

  @override
  Future<void> acceptJob(int orderId) async => throw const CourierJobGone();
}

void main() {
  const quiet = Duration(minutes: 5);

  group('CourierJobsController', () {
    testWidgets('accept, start and complete drive the board', (tester) async {
      final controller = CourierJobsController(
        MockCourierJobsRepository(delay: Duration.zero),
        interval: quiet,
      )..start();
      await pumpLoaded(tester);

      expect(controller.snapshot.available, hasLength(3));

      expect(await settle(tester, controller.accept(101)), isNull);
      expect(controller.snapshot.active.single.id, 101);
      expect(controller.snapshot.available, hasLength(2));

      expect(await settle(tester, controller.startDelivery(101)), isNull);
      expect(controller.snapshot.active.single.isStarted, isTrue);

      expect(await settle(tester, controller.complete(101, '1234')), isNull);
      expect(controller.snapshot.active, isEmpty);

      controller.dispose();
    });

    testWidgets('completing a delivery tells the page at once, a failure does not',
        (tester) async {
      var finished = 0;
      final controller = CourierJobsController(
        MockCourierJobsRepository(delay: Duration.zero),
        interval: quiet,
        onDeliveryFinished: () => finished++,
      )..start();
      await pumpLoaded(tester);

      await settle(tester, controller.accept(101));
      await settle(tester, controller.startDelivery(101));
      expect(finished, 0);

      await settle(tester, controller.complete(101, '1234'));
      expect(finished, 1);

      // A job that is gone cannot be completed: nothing is announced.
      await settle(tester, controller.complete(999, '1234'));
      expect(finished, 1);

      controller.dispose();
    });

    testWidgets('a taken job reports a message and refreshes the board',
        (tester) async {
      final controller = CourierJobsController(_FailingActions(), interval: quiet)
        ..start();
      await pumpLoaded(tester);

      final failure = await settle(tester, controller.accept(101));
      expect(failure, 'That job is no longer available.');
      expect(controller.isBusy(101), isFalse);

      controller.dispose();
    });

    testWidgets('not connected is detected', (tester) async {
      final controller = CourierJobsController(
        const UnconnectedCourierJobsRepository(),
        interval: quiet,
      )..start();
      await pumpLoaded(tester);

      expect(controller.notConnected, isTrue);

      final failure = await settle(tester, controller.accept(1));
      expect(failure, 'Deliveries are not connected yet.');

      controller.dispose();
    });
  });

  group('CourierJobsPage', () {
    Widget host(CourierJobsRepository repository) => MaterialApp(
          home: CourierJobsPage(repository: repository, pollInterval: quiet),
        );

    testWidgets('shows a skeleton first, then the available jobs',
        (tester) async {
      await tester.pumpWidget(
        host(MockCourierJobsRepository(delay: const Duration(milliseconds: 200))),
      );

      expect(find.byType(SkeletonList), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(SkeletonList), findsNothing);
      expect(find.text('Available jobs'), findsOneWidget);
      expect(find.text('Greenfield Pharmacy'), findsWidgets);
      expect(find.text('Accept job'), findsWidgets);
    });

    testWidgets('a courier can accept, start and finish a delivery',
        (tester) async {
      await tester.pumpWidget(host(MockCourierJobsRepository(delay: Duration.zero)));
      await pumpLoaded(tester);

      await tester.tap(find.text('Accept job').first);
      await pumpLoaded(tester);
      expect(find.text('Active now'), findsOneWidget);
      expect(find.text('Start delivery'), findsOneWidget);

      await tester.tap(find.text('Start delivery'));
      await pumpLoaded(tester);
      expect(find.text('Mark delivered'), findsOneWidget);
      expect(find.text('Out for delivery'), findsOneWidget);

      await tester.tap(find.text('Mark delivered'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Enter the delivery code'), findsOneWidget);

      // Delivered stays off until all four digits are in.
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Delivered')).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();
      await tester.tap(find.text('Delivered'));
      await pumpLoaded(tester);
      expect(find.text('Active now'), findsNothing);
      expect(find.text('Delivered. Great work!'), findsOneWidget);
    });

    testWidgets('declining the confirmation leaves the delivery active',
        (tester) async {
      await tester.pumpWidget(
        host(
          MockCourierJobsRepository(
            delay: Duration.zero,
            active: const [
              CourierJob(
                id: 7,
                summary: 'Test order',
                status: 'out_for_delivery',
              ),
            ],
            available: const [],
          ),
        ),
      );
      await pumpLoaded(tester);

      await tester.tap(find.text('Mark delivered'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Mark delivered'), findsOneWidget);
    });

    testWidgets('an empty board explains itself', (tester) async {
      await tester.pumpWidget(
        host(MockCourierJobsRepository(delay: Duration.zero, available: const [])),
      );
      await pumpLoaded(tester);

      expect(find.text('No jobs right now'), findsOneWidget);
    });

    testWidgets('says so honestly when the job board is not connected',
        (tester) async {
      await tester.pumpWidget(host(const UnconnectedCourierJobsRepository()));
      await pumpLoaded(tester);

      expect(find.text('Deliveries are being connected'), findsOneWidget);
      expect(find.text('Accept job'), findsNothing);
    });
  });
}
