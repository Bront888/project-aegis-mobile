import 'package:geolocator/geolocator.dart';

import '../domain/tracking.dart';
import '../domain/tracking_ports.dart';

/// The `geolocator` calls the port needs, behind a seam so the permission
/// rules can be tested without a device.
abstract class GeolocatorApi {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition(LocationSettings settings);
}

class SystemGeolocatorApi implements GeolocatorApi {
  const SystemGeolocatorApi();

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition(LocationSettings settings) =>
      Geolocator.getCurrentPosition(locationSettings: settings);
}

/// The rider's position from the phone, foreground only (contract update
/// #9, B).
///
/// Asks for "while in use" permission and nothing more: the app declares no
/// background location, so the OS never offers "always" and sharing stops
/// when the app is closed. Returns null when location is switched off,
/// permission is refused, or no fix arrives in time. Positions are never
/// logged.
class GeolocatorLocationPort implements LocationPort {
  const GeolocatorLocationPort({this.api = const SystemGeolocatorApi()});

  final GeolocatorApi api;

  static const settings = LocationSettings(
    accuracy: LocationAccuracy.high,
    timeLimit: Duration(seconds: 15),
  );

  @override
  Future<LocationFix?> current() async {
    try {
      if (!await api.isLocationServiceEnabled()) return null;

      var permission = await api.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await api.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }

      final position = await api.getCurrentPosition(settings);
      return LocationFix(
        lat: position.latitude,
        lng: position.longitude,
        accuracyM: position.accuracy,
        recordedAt: position.timestamp,
      );
    } catch (_) {
      // Timed out, switched off mid-way, or the platform refused: no fix.
      return null;
    }
  }
}
