import '../../domain/entities/courier_earnings.dart';

class CourierEarningModel extends CourierEarning {
  const CourierEarningModel({
    required super.id,
    required super.orderId,
    required super.medicineName,
    required super.amountKobo,
    required super.currency,
    required super.status,
    required super.createdAt,
  });

  factory CourierEarningModel.fromJson(Map<String, dynamic> json) {
    return CourierEarningModel(
      id: json['id'] as int,
      orderId: json['order_id'] as int,
      medicineName: json['medicine_name'] as String,
      amountKobo: json['amount_kobo'] as int,
      currency: json['currency'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class CourierEarningsSummaryModel extends CourierEarningsSummary {
  const CourierEarningsSummaryModel({
    required super.availableBalanceKobo,
    required super.pendingEarningsKobo,
    required super.totalEarnedKobo,
    required super.currency,
    required super.recentEarnings,
  });

  factory CourierEarningsSummaryModel.fromJson(Map<String, dynamic> json) {
    final recent = json['recent_earnings'];
    if (recent is! List) {
      throw const FormatException('Invalid courier earnings summary response');
    }
    return CourierEarningsSummaryModel(
      availableBalanceKobo: json['available_balance_kobo'] as int,
      pendingEarningsKobo: json['pending_earnings_kobo'] as int,
      totalEarnedKobo: json['total_earned_kobo'] as int,
      currency: json['currency'] as String,
      recentEarnings: recent
          .map((item) => CourierEarningModel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
