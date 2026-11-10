/// `GET /courier/balance`: what OSBRONT owes the rider and when it is paid.
class CourierBalance {
  const CourierBalance({
    required this.balanceKobo,
    required this.earnedThisMonthKobo,
    this.nextPayoutDate,
  });

  factory CourierBalance.fromJson(Map<String, dynamic> json) {
    final balance = json['balance_kobo'];
    final earned = json['earned_this_month_kobo'];
    if (balance is! int || earned is! int) {
      throw const FormatException('Invalid courier balance response');
    }
    final date = json['next_payout_date'];
    return CourierBalance(
      balanceKobo: balance,
      earnedThisMonthKobo: earned,
      nextPayoutDate: date is String ? DateTime.tryParse(date) : null,
    );
  }

  final int balanceKobo;
  final int earnedThisMonthKobo;
  final DateTime? nextPayoutDate;
}

abstract class CourierBalanceRepository {
  Future<CourierBalance> getBalance();
}
