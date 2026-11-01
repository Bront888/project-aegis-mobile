import '../entities/pharmacist_stats.dart';

abstract class PharmacistStatsRepository {
  /// [days] is 1 to 90 on the server; the default is 7.
  Future<PharmacistStats> getStats({int days = 7});
}
