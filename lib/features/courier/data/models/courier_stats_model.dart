import '../../domain/entities/courier_stats.dart';

class CourierStatsModel {
  const CourierStatsModel._();

  static CourierStats fromJson(Map<String, dynamic> json) {
    int whole(Object? value) => value is num ? value.toInt() : 0;

    final perDay = json['deliveries_per_day'];
    final days = perDay is List
        ? perDay
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (day) => CourierDayStat(
                  date: '${day['date'] ?? ''}',
                  deliveries: whole(day['deliveries']),
                  earningsKobo: whole(day['earnings_kobo']),
                ),
              )
              .toList(growable: false)
        : const <CourierDayStat>[];

    return CourierStats(
      rangeDays: whole(json['range_days']),
      deliveries: whole(json['deliveries']),
      earningsKobo: whole(json['earnings_kobo']),
      averageEarningKobo: whole(json['average_earning_kobo']),
      activeDeliveries: whole(json['active_deliveries']),
      availableJobs: whole(json['available_jobs']),
      deliveriesPerDay: days,
    );
  }
}
