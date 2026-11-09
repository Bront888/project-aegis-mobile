import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:project_aegis_mobile/features/tracking/data/geolocator_location_port.dart';

class _FakeApi implements GeolocatorApi {
  _FakeApi({
    this.serviceOn = true,
    this.initial = LocationPermission.whileInUse,
    this.afterRequest = LocationPermission.whileInUse,
    this.positionError,
  });

  final bool serviceOn;
  final LocationPermission initial;
  final LocationPermission afterRequest;
  final Object? positionError;
  int requests = 0;
  int reads = 0;
  LocationSettings? lastSettings;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceOn;

  @override
  Future<LocationPermission> checkPermission() async => initial;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return afterRequest;
  }

  @override
  Future<Position> getCurrentPosition(LocationSettings settings) async {
    reads++;
    lastSettings = settings;
    if (positionError != null) throw positionError!;
    return Position(
      latitude: 7.1307,
      longitude: 8.1386,
      accuracy: 12,
      timestamp: DateTime.utc(2026, 11, 9, 12),
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  test('with permission, returns the fix', () async {
    final api = _FakeApi();

    final fix = await GeolocatorLocationPort(api: api).current();

    expect(fix!.lat, 7.1307);
    expect(fix.lng, 8.1386);
    expect(fix.accuracyM, 12);
    expect(fix.recordedAt, DateTime.utc(2026, 11, 9, 12));
    expect(api.requests, 0);
    expect(api.lastSettings!.timeLimit, isNotNull);
  });

  test('location switched off: null, and no permission prompt', () async {
    final api = _FakeApi(serviceOn: false);

    expect(await GeolocatorLocationPort(api: api).current(), isNull);
    expect(api.requests, 0);
    expect(api.reads, 0);
  });

  test('asks once when not decided; refusing gives null', () async {
    final api = _FakeApi(
      initial: LocationPermission.denied,
      afterRequest: LocationPermission.denied,
    );

    expect(await GeolocatorLocationPort(api: api).current(), isNull);
    expect(api.requests, 1);
    expect(api.reads, 0);
  });

  test('allowing "while in use" when asked gives a fix', () async {
    final api = _FakeApi(
      initial: LocationPermission.denied,
      afterRequest: LocationPermission.whileInUse,
    );

    expect(await GeolocatorLocationPort(api: api).current(), isNotNull);
    expect(api.requests, 1);
  });

  test('denied forever: null, and never nags with another prompt', () async {
    final api = _FakeApi(initial: LocationPermission.deniedForever);

    expect(await GeolocatorLocationPort(api: api).current(), isNull);
    expect(api.requests, 0);
    expect(api.reads, 0);
  });

  test('no fix in time: null, no crash', () async {
    final api = _FakeApi(positionError: TimeoutException('no fix'));

    expect(await GeolocatorLocationPort(api: api).current(), isNull);
  });
}
