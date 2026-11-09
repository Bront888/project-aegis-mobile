import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:project_aegis_mobile/core/config/app_flags.dart';
import 'package:project_aegis_mobile/features/tracking/presentation/widgets/rider_map_view.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  test('no style URL is built in: the placeholder is the default', () {
    expect(AppFlags.mapStyleUrl, isEmpty);
    expect(AppFlags.hasMap, isFalse);
  });

  test('only an https style with a host is used', () {
    expect(
      RiderMapView.isUsableStyle('https://maps.osbront.test/style.json'),
      isTrue,
    );
    for (final bad in [
      '',
      'http://maps.osbront.test/style.json',
      'mapbox://styles/x',
      'https://user:key@maps.osbront.test/style.json',
      'https://',
    ]) {
      expect(RiderMapView.isUsableStyle(bad), isFalse, reason: bad);
    }
  });

  testWidgets('without a style URL it shows the placeholder', (tester) async {
    var built = false;
    await tester.pumpWidget(
      _host(
        RiderMapView(
          lat: 7.13,
          lng: 8.14,
          mapBuilder: (_, _) {
            built = true;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(find.text('Live map coming soon'), findsOneWidget);
    expect(find.text(mapAttribution), findsOneWidget);
    expect(built, isFalse);
  });

  testWidgets('with an https style it shows the map and the attribution', (
    tester,
  ) async {
    LatLng? rider;
    String? style;
    await tester.pumpWidget(
      _host(
        RiderMapView(
          lat: 7.13,
          lng: 8.14,
          styleUrl: 'https://maps.osbront.test/style.json',
          mapBuilder: (s, r) {
            style = s;
            rider = r;
            return const ColoredBox(color: Colors.grey);
          },
        ),
      ),
    );

    expect(find.text('Live map coming soon'), findsNothing);
    expect(find.text(mapAttribution), findsOneWidget);
    expect(style, 'https://maps.osbront.test/style.json');
    expect(rider, const LatLng(7.13, 8.14));
  });

  test('the map shows no own location, no compass, no rotation', () {
    final map = buildRiderMap(
      styleUrl: 'https://maps.osbront.test/style.json',
      rider: const LatLng(7.13, 8.14),
    );

    expect(map.myLocationEnabled, isFalse);
    expect(map.compassEnabled, isFalse);
    expect(map.rotateGesturesEnabled, isFalse);
    expect(map.tiltGesturesEnabled, isFalse);
    expect(map.initialCameraPosition!.target, const LatLng(7.13, 8.14));
  });
}
