class CourierEarning {
  const CourierEarning({
    required this.id,
    required this.orderId,
    required this.medicineName,
    required this.amountKobo,
    required this.currency,
    required this.status,
    required this.createdAt,
  });

  final int id;
  final int orderId;
  final String medicineName;
  final int amountKobo;
  final String currency;
  final String status;
  final DateTime createdAt;
}

class CourierEarningsSummary {
  const CourierEarningsSummary({
    required this.availableBalanceKobo,
    required this.pendingEarningsKobo,
    required this.totalEarnedKobo,
    required this.currency,
    required this.recentEarnings,
  });

  final int availableBalanceKobo;
  final int pendingEarningsKobo;
  final int totalEarnedKobo;
  final String currency;
  final List<CourierEarning> recentEarnings;
}
