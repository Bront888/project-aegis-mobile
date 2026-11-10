import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/courier/data/models/courier_stats_model.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_job.dart';
import 'package:project_aegis_mobile/features/courier/data/repositories/mock_courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/courier/data/repositories/unconnected_courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_jobs_repository.dart';

void main() {
  group('CourierStatsModel', () {
    test('parses the /courier/stats response', () {
      final stats = CourierStatsModel.fromJson({
        'range_days': 7,
        'generated_at': '2026-10-31T10:00:00Z',
        'currency': 'NGN',
        'deliveries': 12,
        'earnings_kobo': 1850000,
        'average_earning_kobo': 154167,
        'active_deliveries': 2,
        'available_jobs': 5,
        'deliveries_per_day': [
          {'date': '2026-10-30', 'deliveries': 3, 'earnings_kobo': 450000},
          {'date': '2026-10-31', 'deliveries': 0, 'earnings_kobo': 0},
        ],
      });

      expect(stats.rangeDays, 7);
      expect(stats.deliveries, 12);
      expect(stats.earningsKobo, 1850000);
      expect(stats.averageEarningKobo, 154167);
      expect(stats.activeDeliveries, 2);
      expect(stats.availableJobs, 5);
      expect(stats.deliveriesPerDay, hasLength(2));
      expect(stats.deliveriesPerDay.first.date, '2026-10-30');
      expect(stats.deliveriesPerDay.first.earningsKobo, 450000);
    });

    test('tolerates missing or odd fields', () {
      final stats = CourierStatsModel.fromJson({
        'deliveries': '3',
        'deliveries_per_day': 'nope',
      });

      expect(stats.deliveries, 0);
      expect(stats.earningsKobo, 0);
      expect(stats.deliveriesPerDay, isEmpty);
    });

    test('accepts whole numbers sent as doubles', () {
      final stats = CourierStatsModel.fromJson({'earnings_kobo': 1500.0});
      expect(stats.earningsKobo, 1500);
    });
  });

  group('MockCourierJobsRepository', () {
    MockCourierJobsRepository repo() =>
        MockCourierJobsRepository(delay: Duration.zero);

    test('accept moves a job into the active list', () async {
      final r = repo();
      final before = await r.getJobs();
      expect(before.available, hasLength(3));
      expect(before.active, isEmpty);

      await r.acceptJob(101);
      final after = await r.getJobs();
      expect(after.available.map((j) => j.id), isNot(contains(101)));
      expect(after.active.single.id, 101);
      expect(after.active.single.isStarted, isFalse);
    });

    test('start then complete walks the delivery to the end', () async {
      final r = repo();
      await r.acceptJob(102);
      await r.startDelivery(102);
      expect((await r.getJobs()).active.single.isStarted, isTrue);

      await r.completeDelivery(102, deliveryCode: '1234');
      expect((await r.getJobs()).active, isEmpty);
    });

    test('actions on a job that is gone throw CourierJobGone', () async {
      final r = repo();
      expect(() => r.acceptJob(999), throwsA(isA<CourierJobGone>()));
      expect(() => r.startDelivery(101), throwsA(isA<CourierJobGone>()));
      expect(() => r.completeDelivery(101, deliveryCode: '1234'), throwsA(isA<CourierJobGone>()));
    });
  });

  group('delivery code and failed delivery (mock)', () {
    MockCourierJobsRepository started() => MockCourierJobsRepository(
          delay: Duration.zero,
          active: const [CourierJob(id: 7, summary: 's', status: 'out_for_delivery')],
          available: const [],
        );

    test('a wrong code is refused and the delivery stays open', () async {
      final r = started();
      expect(() => r.completeDelivery(7, deliveryCode: '0000'), throwsA(isA<WrongDeliveryCode>()));
      expect((await r.getJobs()).active, hasLength(1));
    });

    test('five wrong tries lock the order, even for the right code', () async {
      final r = started();
      for (var i = 0; i < 5; i++) {
        await r.completeDelivery(7, deliveryCode: '0000').then((_) {}, onError: (_) {});
      }
      expect(() => r.completeDelivery(7, deliveryCode: '1234'), throwsA(isA<DeliveryCodeLocked>()));
    });

    test('a failed delivery needs the rider to have called the patient', () async {
      final r = started();
      expect(
        () => r.reportFailed(7, reason: FailureReason.noAnswer, calledPatient: false),
        throwsA(isA<WrongDeliveryCode>()),
      );
      await r.reportFailed(7, reason: FailureReason.noAnswer, calledPatient: true);
      expect((await r.getJobs()).active, isEmpty);
    });

    test('reasons use the server wire values', () {
      expect(FailureReason.values.map((r) => r.wire),
          ['no_answer', 'not_home', 'refused', 'wrong_address']);
    });
  });

  test('UnconnectedCourierJobsRepository reports unavailable, never fake jobs',
      () async {
    const r = UnconnectedCourierJobsRepository();
    expect(r.getJobs, throwsA(isA<CourierJobsUnavailable>()));
    expect(() => r.acceptJob(1), throwsA(isA<CourierJobsUnavailable>()));
    expect(() => r.startDelivery(1), throwsA(isA<CourierJobsUnavailable>()));
    expect(() => r.completeDelivery(1, deliveryCode: '1234'), throwsA(isA<CourierJobsUnavailable>()));
  });
}
