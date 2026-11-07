/// One position of a rider (contract update #9, B).
class RiderLocation {
  const RiderLocation({
    required this.lat,
    required this.lng,
    required this.recordedAt,
  });

  final double lat;
  final double lng;
  final DateTime recordedAt;
}

/// What a patient may see about their own delivery.
///
/// `lastLocation` is null when sharing is off, the rider has no smartphone, or
/// the delivery has ended: the server clears it after delivery, failure or
/// cancellation.
class OrderTracking {
  const OrderTracking({
    required this.status,
    this.courierFirstName,
    this.lastLocation,
    this.trackingAvailable = false,
  });

  final String status;
  final String? courierFirstName;
  final RiderLocation? lastLocation;
  final bool trackingAvailable;

  factory OrderTracking.fromJson(Map<String, dynamic> json) {
    RiderLocation? location;
    final raw = json['last_location'];
    if (raw is Map<String, dynamic>) {
      final lat = raw['lat'];
      final lng = raw['lng'];
      final at = DateTime.tryParse('${raw['recorded_at']}');
      if (lat is num && lng is num && at != null) {
        location = RiderLocation(
          lat: lat.toDouble(),
          lng: lng.toDouble(),
          recordedAt: at.toUtc(),
        );
      }
    }
    return OrderTracking(
      status: '${json['status'] ?? ''}',
      courierFirstName: json['courier_first_name'] as String?,
      lastLocation: location,
      trackingAvailable: json['tracking_available'] == true,
    );
  }
}

/// A position read from the phone, before it is sent.
class LocationFix {
  const LocationFix({
    required this.lat,
    required this.lng,
    required this.accuracyM,
    required this.recordedAt,
  });

  final double lat;
  final double lng;
  final double accuracyM;
  final DateTime recordedAt;

  /// The server rejects out-of-range numbers and points that are in the
  /// future or older than five minutes. Checking here avoids useless calls.
  bool isSendable(DateTime now) =>
      lat.isFinite &&
      lng.isFinite &&
      accuracyM.isFinite &&
      lat >= -90 &&
      lat <= 90 &&
      lng >= -180 &&
      lng <= 180 &&
      accuracyM >= 0 &&
      !recordedAt.isAfter(now) &&
      now.difference(recordedAt) <= const Duration(minutes: 5);
}
