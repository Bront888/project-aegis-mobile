import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/tracking.dart';
import '../domain/tracking_ports.dart';

/// Sends the rider's position. Coordinates are only in the request body and
/// are never logged or stored.
class LocationReportRepositoryImpl implements LocationReportRepository {
  LocationReportRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<void> send({required int orderId, required LocationFix fix}) async {
    try {
      await _apiClient.dio.post<Object?>(
        '/courier/location',
        data: {
          'order_id': orderId,
          'lat': fix.lat,
          'lng': fix.lng,
          'accuracy_m': fix.accuracyM,
          'recorded_at': fix.recordedAt.toUtc().toIso8601String(),
        },
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 409) throw const DeliveryNotActive();
      rethrow;
    }
  }
}

class TrackingRepositoryImpl implements TrackingRepository {
  TrackingRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<OrderTracking> getTracking(int orderId) async {
    final response =
        await _apiClient.dio.get<Object?>('/orders/$orderId/tracking');
    return OrderTracking.fromJson(response.data as Map<String, dynamic>);
  }
}

/// Demo data: a rider a few seconds away.
class MockTrackingRepository implements TrackingRepository {
  MockTrackingRepository({this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  Future<OrderTracking> getTracking(int orderId) async => OrderTracking(
        status: 'out_for_delivery',
        courierFirstName: 'Emeka',
        trackingAvailable: true,
        lastLocation: RiderLocation(
          lat: 7.1936,
          lng: 8.1366,
          recordedAt: clock().toUtc().subtract(const Duration(seconds: 12)),
        ),
      );
}
