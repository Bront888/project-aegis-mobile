/// One day of courier activity. [date] is a Lagos calendar date, `YYYY-MM-DD`.
class CourierDayStat {
  const CourierDayStat({
    required this.date,
    required this.deliveries,
    required this.earningsKobo,
  });

  final String date;
  final int deliveries;
  final int earningsKobo;
}

/// Result of `GET /courier/stats`. Money is whole kobo (100 kobo = 1 naira).
class CourierStats {
  const CourierStats({
    required this.rangeDays,
    required this.deliveries,
    required this.earningsKobo,
    required this.averageEarningKobo,
    required this.activeDeliveries,
    required this.availableJobs,
    required this.deliveriesPerDay,
  });

  final int rangeDays;
  final int deliveries;
  final int earningsKobo;
  final int averageEarningKobo;

  /// Deliveries this courier has accepted and not finished. Live work: it does
  /// not depend on [rangeDays].
  final int activeDeliveries;

  /// Orders ready for delivery that no courier has taken yet. Live work.
  final int availableJobs;

  /// One entry per day, oldest first.
  final List<CourierDayStat> deliveriesPerDay;
}
