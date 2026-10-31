import '../entities/courier_stats.dart';

abstract class CourierStatsRepository {
  /// [days] is 1 to 90.
  Future<CourierStats> getStats({int days = 7});
}
