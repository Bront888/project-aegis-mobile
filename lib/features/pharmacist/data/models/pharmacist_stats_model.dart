import '../../domain/entities/pharmacist_stats.dart';

class PharmacistStatsModel {
  const PharmacistStatsModel._();

  static PharmacistStats fromJson(Map<String, dynamic> json) {
    int whole(Object? value) => value is num ? value.toInt() : 0;

    List<Map<dynamic, dynamic>> rows(Object? value) => value is List
        ? value.whereType<Map<dynamic, dynamic>>().toList(growable: false)
        : const [];

    final queue = json['queue'];
    final queueMap = queue is Map ? queue : const {};

    return PharmacistStats(
      rangeDays: whole(json['range_days']),
      totalOrders: whole(json['total_orders']),
      prescriptionOrders: whole(json['prescription_orders']),
      revenueKobo: whole(json['revenue_kobo']),
      queue: PharmacistQueue(
        pending: whole(queueMap['pending']),
        processing: whole(queueMap['processing']),
        readyForDelivery: whole(queueMap['ready_for_delivery']),
        prescriptionsAwaitingReview: whole(
          queueMap['prescriptions_awaiting_review'],
        ),
      ),
      statusBreakdown: [
        for (final row in rows(json['status_breakdown']))
          PharmacistStatusCount(
            status: '${row['status'] ?? ''}',
            count: whole(row['count']),
          ),
      ],
      ordersPerDay: [
        for (final row in rows(json['orders_per_day']))
          PharmacistDayStat(
            date: '${row['date'] ?? ''}',
            orders: whole(row['orders']),
            delivered: whole(row['delivered']),
          ),
      ],
      revenuePerDay: [
        for (final row in rows(json['revenue_per_day']))
          PharmacistRevenueDay(
            date: '${row['date'] ?? ''}',
            amountKobo: whole(row['amount_kobo']),
          ),
      ],
      topMedicines: [
        for (final row in rows(json['top_medicines']))
          PharmacistTopMedicine(
            medicineName: '${row['medicine_name'] ?? ''}',
            orders: whole(row['orders']),
            quantity: whole(row['quantity']),
          ),
      ],
    );
  }
}
