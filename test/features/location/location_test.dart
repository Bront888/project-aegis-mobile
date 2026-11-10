import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/coverage/domain/coverage.dart';
import 'package:project_aegis_mobile/features/location/data/location_repository_impl.dart';
import 'package:project_aegis_mobile/features/location/data/mock_location_repository.dart';
import 'package:project_aegis_mobile/features/location/domain/location.dart';
import 'package:project_aegis_mobile/features/location/presentation/widgets/location_field.dart';
import 'package:project_aegis_mobile/features/location/presentation/widgets/location_picker.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this.status, this.body);
  final int status;
  final String body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(body, status, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

LocationRepositoryImpl _repo(_Recorder a) => LocationRepositoryImpl(ApiClient(
    client: Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = a));

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _tap(WidgetTester t, String text) async {
  await t.tap(find.widgetWithText(ListTile, text));
  await t.pumpAndSettle();
}

void main() {
  group('LocationRepositoryImpl', () {
    test('reads states, LGAs and towns from the three public paths', () async {
      final a = _Recorder(200, '[{"id":1,"name":"Benue"}]');
      final r = _repo(a);
      expect((await r.states()).single, const PlaceOption(id: 1, name: 'Benue'));
      await r.lgas(1);
      await r.towns(13, search: ' Ot ');
      expect(a.requests.map((q) => q.path), [
        '/locations/states',
        '/locations/states/1/lgas',
        '/locations/lgas/13/towns',
      ]);
      expect(a.requests.last.queryParameters, {'search': 'Ot'});
      expect(a.requests[0].queryParameters, isEmpty);
    });

    test('search is cut to 40 characters; blank search sends nothing', () async {
      final a = _Recorder(200, '[]');
      await _repo(a).towns(1, search: 'a' * 90);
      await _repo(a).towns(1, search: '  ');
      expect((a.requests[0].queryParameters['search'] as String).length, 40);
      expect(a.requests[1].queryParameters, isEmpty);
    });

    test('malformed items are dropped and ids may be numeric strings', () async {
      final a = _Recorder(
          200, '[{"id":"7","name":"Ok"},{"id":null,"name":"x"},{"id":2},{"id":3,"name":" "}]');
      expect(await _repo(a).states(), [const PlaceOption(id: 7, name: 'Ok')]);
    });

    test('429 is reported as rate limited', () {
      expect(_repo(_Recorder(429, '{}')).states(), throwsA(isA<LocationRateLimited>()));
    });
  });

  group('PlaceChoice', () {
    test('sends ids only', () {
      const c = PlaceChoice(
        state: PlaceOption(id: 1, name: 'Benue'),
        lga: PlaceOption(id: 13, name: 'Otukpo'),
        town: PlaceOption(id: 131, name: 'Otukpo'),
      );
      expect(c.toIds(), {'state_id': 1, 'lga_id': 13, 'town_id': 131});
      expect(c.label, 'Otukpo, Otukpo, Benue');
    });

    test('requested town names follow the server rule', () {
      expect(isValidRequestedTown("Ado-Ekiti St. Mary's"), isTrue);
      expect(isValidRequestedTown('A'), isFalse);
      expect(isValidRequestedTown('<script>'), isFalse);
      expect(isValidRequestedTown('a' * 81), isFalse);
      expect(isValidRequestedTown('Ìkòyí 2'), isTrue);
    });
  });

  group('LocationPicker', () {
    testWidgets('walks the three steps and hands back the choice', (tester) async {
      PlaceChoice? got;
      await tester.pumpWidget(_app(LocationPicker(
        repository: MockLocationRepository(delay: Duration.zero),
        onPicked: (c) => got = c,
      )));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3 · State'), findsOneWidget);
      await _tap(tester, 'Benue');
      expect(find.text('Step 2 of 3 · LGA'), findsOneWidget);
      await _tap(tester, 'Makurdi');
      expect(find.text('Step 3 of 3 · Town'), findsOneWidget);
      await _tap(tester, 'Wadata');
      expect(got?.toIds(), {'state_id': 1, 'lga_id': 12, 'town_id': 122});
      expect(find.text(osmCredit), findsOneWidget);
    });

    testWidgets('a chip goes back a step', (tester) async {
      await tester.pumpWidget(_app(LocationPicker(
        repository: MockLocationRepository(delay: Duration.zero),
        onPicked: (_) {},
      )));
      await tester.pumpAndSettle();
      await _tap(tester, 'Benue');
      await tester.tap(find.widgetWithText(ActionChip, 'Benue'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 3 · State'), findsOneWidget);
    });

    testWidgets('patient: town not listed shows the fixed text and no form', (tester) async {
      await tester.pumpWidget(_app(LocationPicker(
        repository: MockLocationRepository(delay: Duration.zero),
        onPicked: (_) {},
      )));
      await tester.pumpAndSettle();
      await _tap(tester, 'Benue');
      await _tap(tester, 'Makurdi');
      await _tap(tester, 'My town isn’t listed');
      expect(find.text(notHereYetText), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('partner: town not listed sends a checked request', (tester) async {
      final requests = MockTownRequestRepository();
      await tester.pumpWidget(_app(LocationPicker(
        repository: MockLocationRepository(delay: Duration.zero),
        mode: NotListedMode.partner,
        requests: requests,
        onPicked: (_) {},
      )));
      await tester.pumpAndSettle();
      await _tap(tester, 'Benue');
      await _tap(tester, 'Makurdi');
      await _tap(tester, 'My town isn’t listed');

      await tester.enterText(find.byType(TextField), '<b>');
      await tester.tap(find.text('Send request'));
      await tester.pump();
      expect(requests.sent, isEmpty);

      await tester.enterText(find.byType(TextField), ' Agan ');
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(requests.sent.single, (lgaId: 12, name: 'Agan'));
      expect(find.textContaining('An admin will review'), findsOneWidget);
    });

    testWidgets('partner: a failed request is not reported as sent', (tester) async {
      await tester.pumpWidget(_app(LocationPicker(
        repository: MockLocationRepository(delay: Duration.zero),
        mode: NotListedMode.partner,
        requests: _Refusing(),
        onPicked: (_) {},
      )));
      await tester.pumpAndSettle();
      await _tap(tester, 'Benue');
      await _tap(tester, 'Makurdi');
      await _tap(tester, 'My town isn’t listed');
      await tester.enterText(find.byType(TextField), 'Agan');
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      expect(find.textContaining('An admin will review'), findsNothing);
      expect(find.textContaining('couldn’t send'), findsOneWidget);
    });

    testWidgets('a failed load offers a retry', (tester) async {
      await tester.pumpWidget(_app(LocationPicker(
        repository: _FailingOnce(),
        onPicked: (_) {},
      )));
      await tester.pumpAndSettle();
      expect(find.text('We couldn’t load this list.'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Benue'), findsOneWidget);
    });
  });

  group('LocationField', () {
    testWidgets('fills the id controllers and refuses an empty form', (tester) async {
      final ids = List.generate(4, (_) => TextEditingController());
      final key = GlobalKey<FormState>();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Form(
            key: key,
            child: LocationField(
              stateId: ids[0],
              lgaId: ids[1],
              townId: ids[2],
              label: ids[3],
              repository: MockLocationRepository(delay: Duration.zero),
            ),
          ),
        ),
      ));
      expect(key.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Choose your state, LGA and town from the list'), findsOneWidget);

      await tester.tap(find.text('Choose from the list'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Benue');
      await _tap(tester, 'Otukpo');
      await _tap(tester, 'Otukpo');

      expect([ids[0].text, ids[1].text, ids[2].text], ['1', '13', '131']);
      expect(ids[3].text, 'Otukpo, Otukpo, Benue');
      expect(key.currentState!.validate(), isTrue);
    });
  });
}

class _Refusing implements TownRequestRepository {
  @override
  Future<void> request({required int lgaId, required String name}) =>
      Future.error(StateError('no'));
}

class _FailingOnce extends MockLocationRepository {
  _FailingOnce() : super(delay: Duration.zero);
  bool failed = false;

  @override
  Future<List<PlaceOption>> states() {
    if (!failed) {
      failed = true;
      return Future.error(StateError('boom'));
    }
    return super.states();
  }
}
