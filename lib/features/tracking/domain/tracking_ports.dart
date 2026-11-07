import 'tracking.dart';

/// Reads the rider's position from the phone. The real adapter needs the
/// `geolocator` package and **foreground-only** permission (the app never asks
/// for background location, so sharing stops when the app is closed).
abstract class LocationPort {
  /// The current position, or null when permission is missing, location is
  /// switched off, or no fix is available.
  Future<LocationFix?> current();
}

/// Used until a real adapter exists: reports no position, so nothing is sent.
class UnavailableLocationPort implements LocationPort {
  const UnavailableLocationPort();

  @override
  Future<LocationFix?> current() async => null;
}

/// Thrown when the server says the delivery is not active any more (409).
class DeliveryNotActive implements Exception {
  const DeliveryNotActive();
}

abstract class LocationReportRepository {
  /// `POST /courier/location`. Throws [DeliveryNotActive] on 409.
  Future<void> send({required int orderId, required LocationFix fix});
}

abstract class TrackingRepository {
  /// `GET /orders/{id}/tracking`, for the order's own patient only.
  Future<OrderTracking> getTracking(int orderId);
}
