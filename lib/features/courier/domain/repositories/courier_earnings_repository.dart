import '../entities/courier_earnings.dart';

abstract class CourierEarningsRepository {
  Future<CourierEarningsSummary> getSummary();
  Future<List<CourierEarning>> getHistory();
}
