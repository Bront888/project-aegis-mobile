import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/courier/data/repositories/courier_jobs_repository_impl.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/location/data/town_request_repository_impl.dart';

/// Answers each "METHOD path" with a canned status and body; records calls.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.routes);
  final Map<String, (int, Object?)> routes;
  final calls = <String>[];
  final bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<List<int>>? s,
      Future<void>? c) async {
    final key = '${o.method} ${o.path}';
    calls.add(key);
    bodies.add(o.data);
    final r = routes[key] ?? (404, null);
    return ResponseBody.fromString(
      r.$2 == null ? '' : _json(r.$2),
      r.$1,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  static String _json(Object? v) => jsonEncodeSimple(v);

  @override
  void close({bool force = false}) {}
}

String jsonEncodeSimple(Object? v) {
  if (v is Map) {
    return '{${v.entries.map((e) => '"${e.key}":${jsonEncodeSimple(e.value)}').join(',')}}';
  }
  if (v is List) return '[${v.map(jsonEncodeSimple).join(',')}]';
  if (v is String) return '"$v"';
  return '$v';
}

ApiClient _client(_Adapter a) {
  final dio = Dio(BaseOptions(baseUrl: 'https://x.test'))
    ..httpClientAdapter = a;
  return ApiClient(client: dio);
}

void main() {
  test('job board maps open and own jobs; address only for a started job',
      () async {
    final a = _Adapter({
      'GET /courier/jobs': (
        200,
        [
          {
            'order_id': 5,
            'status': 'ready_for_delivery',
            'pickup': {'name': 'Ada Pharmacy'},
            'delivery_town': 'Otukpo',
            'earning_kobo': 60000,
          }
        ]
      ),
      'GET /courier/deliveries': (
        200,
        [
          {'order_id': 6, 'status': 'out_for_delivery'},
          {'order_id': 7, 'status': 'ready_for_delivery'},
        ]
      ),
      'GET /orders/6': (200, {'delivery_address': '12 Church Rd'}),
    });
    final snap = await CourierJobsRepositoryImpl(_client(a)).getJobs();

    expect(snap.available.single.pharmacyName, 'Ada Pharmacy');
    expect(snap.available.single.earningKobo, 60000);
    expect(snap.available.single.summary, 'Medicine order');
    expect(snap.available.single.deliveryAddress, isNull);
    expect(snap.active.first.deliveryAddress, '12 Church Rd');
    expect(snap.active.last.deliveryAddress, isNull);
    expect(a.calls, isNot(contains('GET /orders/7')));
  });

  test('accept: 409 means the job was taken', () async {
    final a = _Adapter({'POST /orders/5/accept': (409, {'detail': 'x'})});
    expect(CourierJobsRepositoryImpl(_client(a)).acceptJob(5),
        throwsA(isA<CourierJobGone>()));
  });

  test('complete: 400 wrong code, 409 locked, sends only the code', () async {
    final bad = _Adapter({'POST /orders/5/complete-delivery': (400, {})});
    await expectLater(
        CourierJobsRepositoryImpl(_client(bad))
            .completeDelivery(5, deliveryCode: '1111'),
        throwsA(isA<WrongDeliveryCode>()));
    final locked = _Adapter({'POST /orders/5/complete-delivery': (409, {})});
    await expectLater(
        CourierJobsRepositoryImpl(_client(locked))
            .completeDelivery(5, deliveryCode: '1111'),
        throwsA(isA<DeliveryCodeLocked>()));
  });

  test('delivery-failed sends the wire reason and called_patient', () async {
    final a = _Adapter({'POST /orders/5/delivery-failed': (200, {})});
    await CourierJobsRepositoryImpl(_client(a)).reportFailed(5,
        reason: FailureReason.noAnswer, calledPatient: true);
    final body = a.bodies.single as Map;
    expect(body['reason'], 'no_answer');
    expect(body['called_patient'], true);
    expect(body.containsKey('note'), isFalse);
  });

  test('town request sends only lga_id and the trimmed name', () async {
    final a = _Adapter({'POST /locations/town-requests': (201, {'id': 1})});
    await TownRequestRepositoryImpl(_client(a))
        .request(lgaId: 12, name: '  Ugbokpo ');
    expect(a.bodies.single, {'lga_id': 12, 'name': 'Ugbokpo'});
  });
}
