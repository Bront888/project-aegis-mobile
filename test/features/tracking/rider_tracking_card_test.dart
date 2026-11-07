import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/tracking/domain/tracking.dart';
import 'package:project_aegis_mobile/features/tracking/domain/tracking_ports.dart';
import 'package:project_aegis_mobile/features/tracking/presentation/widgets/rider_tracking_card.dart';

class _Repo implements TrackingRepository {
  _Repo(this.result);
  final Object result;

  @override
  Future<OrderTracking> getTracking(int orderId) async {
    if (result is OrderTracking) return result as OrderTracking;
    throw result;
  }
}

final _now = DateTime.utc(2026, 11, 7, 12);

Future<void> _show(WidgetTester tester, TrackingRepository repo) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RiderTrackingCard(
          orderId: 1,
          repository: repo,
          interval: const Duration(hours: 1),
          clock: () => _now,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

void main() {
  test('ago reads naturally', () {
    expect(RiderTrackingCard.ago(const Duration(seconds: 3)), 'just now');
    expect(RiderTrackingCard.ago(const Duration(seconds: 35)), '35 seconds ago');
    expect(RiderTrackingCard.ago(const Duration(seconds: 70)), '1 minute ago');
    expect(RiderTrackingCard.ago(const Duration(minutes: 4)), '4 minutes ago');
  });

  testWidgets('shows the rider and how fresh the position is', (tester) async {
    await _show(
      tester,
      _Repo(
        OrderTracking(
          status: 'out_for_delivery',
          courierFirstName: 'Emeka',
          trackingAvailable: true,
          lastLocation: RiderLocation(
            lat: 7.19,
            lng: 8.13,
            recordedAt: _now.subtract(const Duration(seconds: 35)),
          ),
        ),
      ),
    );

    expect(find.text('Emeka is on the way'), findsOneWidget);
    expect(find.text('Last seen 35 seconds ago'), findsOneWidget);
  });

  testWidgets('the map placeholder carries the OpenStreetMap credit', (tester) async {
    await _show(
      tester,
      _Repo(
        OrderTracking(
          status: 'out_for_delivery',
          trackingAvailable: true,
          lastLocation: RiderLocation(lat: 7.19, lng: 8.13, recordedAt: _now),
        ),
      ),
    );

    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    // The coordinates themselves are never printed.
    expect(find.textContaining('7.19'), findsNothing);
  });

  testWidgets('no map without a live position', (tester) async {
    await _show(
      tester,
      _Repo(const OrderTracking(status: 'out_for_delivery', trackingAvailable: true)),
    );

    expect(find.text('© OpenStreetMap contributors'), findsNothing);
  });

  testWidgets('waits politely when sharing is on but no point has arrived', (tester) async {
    await _show(
      tester,
      _Repo(
        const OrderTracking(
          status: 'out_for_delivery',
          courierFirstName: 'Emeka',
          trackingAvailable: true,
        ),
      ),
    );

    expect(find.textContaining('Waiting for the rider'), findsOneWidget);
  });

  testWidgets('a rider on an ordinary phone shows status only', (tester) async {
    await _show(
      tester,
      _Repo(const OrderTracking(status: 'out_for_delivery')),
    );

    expect(find.text('Your order is on the way'), findsOneWidget);
    expect(find.textContaining('isn’t available'), findsOneWidget);
  });

  testWidgets('a failed load shows nothing at all', (tester) async {
    await _show(tester, _Repo(Exception('offline')));

    expect(find.byType(Text), findsNothing);
  });
}
