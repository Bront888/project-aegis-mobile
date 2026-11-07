import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/tracking/data/tracking_repositories.dart';
import 'package:project_aegis_mobile/features/tracking/domain/tracking.dart';
import 'package:project_aegis_mobile/features/tracking/domain/tracking_ports.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this.status, [this.body = '{}']);

  final int status;
  final String body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ApiClient _client(_Recorder adapter) => ApiClient(
      client: Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = adapter,
    );

final _now = DateTime.utc(2026, 11, 7, 12);

LocationFix _fix({
  double lat = 7.19,
  double lng = 8.13,
  double accuracy = 12,
  DateTime? at,
}) =>
    LocationFix(lat: lat, lng: lng, accuracyM: accuracy, recordedAt: at ?? _now);

void main() {
  group('LocationFix.isSendable', () {
    test('a fresh, in-range point is fine', () {
      expect(_fix().isSendable(_now), isTrue);
      expect(_fix(at: _now.subtract(const Duration(minutes: 5))).isSendable(_now), isTrue);
    });

    test('out of range, non-finite, future or stale points are not', () {
      expect(_fix(lat: 90.1).isSendable(_now), isFalse);
      expect(_fix(lat: -90.1).isSendable(_now), isFalse);
      expect(_fix(lng: 180.1).isSendable(_now), isFalse);
      expect(_fix(lng: double.nan).isSendable(_now), isFalse);
      expect(_fix(accuracy: -1).isSendable(_now), isFalse);
      expect(_fix(accuracy: double.infinity).isSendable(_now), isFalse);
      expect(_fix(at: _now.add(const Duration(seconds: 1))).isSendable(_now), isFalse);
      expect(
        _fix(at: _now.subtract(const Duration(minutes: 5, seconds: 1))).isSendable(_now),
        isFalse,
      );
    });
  });

  group('OrderTracking.fromJson', () {
    test('reads a live position', () {
      final t = OrderTracking.fromJson({
        'status': 'out_for_delivery',
        'courier_first_name': 'Emeka',
        'tracking_available': true,
        'last_location': {
          'lat': 7.19,
          'lng': 8.13,
          'recorded_at': '2026-11-07T11:59:50Z',
        },
      });

      expect(t.courierFirstName, 'Emeka');
      expect(t.trackingAvailable, isTrue);
      expect(t.lastLocation!.lat, 7.19);
      expect(t.lastLocation!.recordedAt, DateTime.utc(2026, 11, 7, 11, 59, 50));
    });

    test('a null or broken position is simply no position', () {
      for (final raw in [null, 'x', <String, dynamic>{}, {'lat': 'a', 'lng': 1, 'recorded_at': 'now'}]) {
        final t = OrderTracking.fromJson({
          'status': 'delivered',
          'last_location': raw,
        });
        expect(t.lastLocation, isNull);
        expect(t.trackingAvailable, isFalse);
      }
    });
  });

  group('repositories', () {
    test('send posts exactly the five contract fields, in the body', () async {
      final adapter = _Recorder(200);
      await LocationReportRepositoryImpl(_client(adapter)).send(
        orderId: 42,
        fix: _fix(),
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.path, '/courier/location');
      expect(request.queryParameters, isEmpty);
      expect(request.data, {
        'order_id': 42,
        'lat': 7.19,
        'lng': 8.13,
        'accuracy_m': 12.0,
        'recorded_at': '2026-11-07T12:00:00.000Z',
      });
    });

    test('a 409 means the delivery is no longer active', () async {
      expect(
        LocationReportRepositoryImpl(_client(_Recorder(409))).send(
          orderId: 1,
          fix: _fix(),
        ),
        throwsA(isA<DeliveryNotActive>()),
      );
    });

    test('getTracking reads GET /orders/{id}/tracking', () async {
      final adapter = _Recorder(
        200,
        '{"status":"out_for_delivery","courier_first_name":"Ada","tracking_available":false,"last_location":null}',
      );
      final t = await TrackingRepositoryImpl(_client(adapter)).getTracking(7);

      expect(adapter.requests.single.path, '/orders/7/tracking');
      expect(t.courierFirstName, 'Ada');
      expect(t.lastLocation, isNull);
    });
  });
}
