import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/coverage/data/coverage_repository_impl.dart';
import 'package:project_aegis_mobile/features/coverage/domain/coverage.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this.status, this.body);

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

CoverageRepositoryImpl _repo(_Recorder adapter) => CoverageRepositoryImpl(
      ApiClient(
        client: Dio(BaseOptions(baseUrl: 'https://example.test'))
          ..httpClientAdapter = adapter,
      ),
    );

void main() {
  test('towns reads the public list and shows the display names', () async {
    final adapter = _Recorder(
      200,
      '[{"town":"otukpo","display_name":"Otukpo"},{"town":"makurdi","display_name":"Makurdi"}]',
    );
    final towns = await _repo(adapter).towns();

    expect(adapter.requests.single.path, '/coverage/towns');
    expect(towns.map((t) => t.displayName), ['Otukpo', 'Makurdi']);
    expect(towns.first.town, 'otukpo');
  });

  test('a malformed entry is skipped and the rest still show', () async {
    final towns = await _repo(
      _Recorder(200, '[{"nope":1},{"town":"gboko","display_name":"Gboko"},"x"]'),
    ).towns();

    expect(towns.map((t) => t.displayName), ['Gboko']);
  });

  test('a missing display name falls back to the town', () {
    expect(Town.fromJson({'town': 'gboko'}).displayName, 'gboko');
  });

  test('throttling is reported plainly', () async {
    expect(
      _repo(_Recorder(429, '{}')).towns(),
      throwsA(isA<CoverageRateLimited>()),
    );
    expect(
      _repo(_Recorder(429, '{}')).covered(const Town(town: 'otukpo', displayName: 'Otukpo')),
      throwsA(isA<CoverageRateLimited>()),
    );
  });

  test('covered asks with the town in the query and reads the flag', () async {
    final adapter = _Recorder(200, '{"covered":true}');
    final result = await _repo(adapter).covered(const Town(town: 'otukpo', displayName: ' Otukpo '));

    expect(result, isTrue);
    expect(adapter.requests.single.path, '/coverage/check');
    expect(adapter.requests.single.queryParameters, {'town': 'Otukpo'});
  });

  test('an empty town is not covered and makes no call', () async {
    final adapter = _Recorder(200, '{"covered":true}');
    expect(await _repo(adapter).covered(const Town(town: 'x', displayName: '   ')), isFalse);
    expect(adapter.requests, isEmpty);
  });

  test('a very long town is cut to 80 characters', () async {
    final adapter = _Recorder(200, '{"covered":false}');
    await _repo(adapter).covered(Town(town: 'a', displayName: 'a' * 200));

    expect((adapter.requests.single.queryParameters['town'] as String).length, 80);
  });

  test('anything but true is not covered', () async {
    expect(await _repo(_Recorder(200, '{"covered":"yes"}')).covered(const Town(town: 'x', displayName: 'x')), isFalse);
    expect(await _repo(_Recorder(200, '[]')).covered(const Town(town: 'x', displayName: 'x')), isFalse);
  });

  test('a town with an id is checked by town_id and nothing else', () async {
    final adapter = _Recorder(200, '{"covered":true}');
    final result = await _repo(adapter)
        .covered(const Town(town: 'otukpo', displayName: 'Otukpo', id: 131));

    expect(result, isTrue);
    expect(adapter.requests.single.queryParameters, {'town_id': 131});
  });

  test('towns read id, lga and state when the server sends them', () {
    final t = Town.fromJson({
      'id': 131,
      'town': 'otukpo',
      'display_name': 'Otukpo',
      'lga': {'id': 13, 'name': 'Otukpo'},
      'state': 'Benue',
    });
    expect((t.id, t.lga, t.state), (131, 'Otukpo', 'Benue'));
  });
}
