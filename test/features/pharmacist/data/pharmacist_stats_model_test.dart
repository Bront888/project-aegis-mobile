import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/models/pharmacist_stats_model.dart';

void main() {
  group('PharmacistStatsModel', () {
    test('reads the whole stats payload', () {
      final stats = PharmacistStatsModel.fromJson({
        'range_days': 7,
        'generated_at': '2026-11-01T09:00:00Z',
        'currency': 'NGN',
        'total_orders': 12,
        'prescription_orders': 5,
        'revenue_kobo': 1540000,
        'queue': {
          'pending': 3,
          'processing': 2,
          'ready_for_delivery': 1,
          'prescriptions_awaiting_review': 4,
        },
        'status_breakdown': [
          {'status': 'pending', 'count': 3},
          {'status': 'delivered', 'count': 7},
        ],
        'orders_per_day': [
          {'date': '2026-10-31', 'orders': 4, 'delivered': 3},
        ],
        'revenue_per_day': [
          {'date': '2026-10-31', 'amount_kobo': 420000},
        ],
        'top_medicines': [
          {'medicine_name': 'Paracetamol 500 mg', 'orders': 4, 'quantity': 9},
        ],
      });

      expect(stats.rangeDays, 7);
      expect(stats.totalOrders, 12);
      expect(stats.revenueKobo, 1540000);
      expect(stats.queue.pending, 3);
      expect(stats.queue.prescriptionsAwaitingReview, 4);
      expect(stats.queue.total, 6);
      expect(stats.statusBreakdown, hasLength(2));
      expect(stats.ordersPerDay.single.delivered, 3);
      expect(stats.revenuePerDay.single.amountKobo, 420000);
      expect(stats.topMedicines.single.quantity, 9);
    });

    test('a missing queue and empty lists do not throw', () {
      final stats = PharmacistStatsModel.fromJson({'range_days': 7});

      expect(stats.queue.total, 0);
      expect(stats.statusBreakdown, isEmpty);
      expect(stats.ordersPerDay, isEmpty);
      expect(stats.topMedicines, isEmpty);
      expect(stats.revenueKobo, 0);
    });

    test('rows of the wrong shape are skipped, not crashed on', () {
      final stats = PharmacistStatsModel.fromJson({
        'status_breakdown': ['nonsense', 42],
        'orders_per_day': {'not': 'a list'},
      });

      expect(stats.statusBreakdown, isEmpty);
      expect(stats.ordersPerDay, isEmpty);
    });
  });
}
