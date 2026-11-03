import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/widgets/active_order_card.dart';

PatientOrder _order(int id, String status, {String name = 'Paracetamol'}) =>
    PatientOrder(id: id, medicineName: name, quantity: 1, status: status);

class _Orders implements PatientOrdersRepository {
  _Orders(this.script);

  /// One answer per call; an entry of null is a failure.
  final List<List<PatientOrder>?> script;
  int calls = 0;

  @override
  Future<List<PatientOrder>> getMyOrders() async {
    final step = script[calls < script.length ? calls : script.length - 1];
    calls++;
    if (step == null) throw Exception('offline');
    return step;
  }

  @override
  Future<PatientOrder> getOrder(int orderId) => throw UnimplementedError();
}

Widget _host(_Orders repository, {void Function(int)? onOpen}) => MaterialApp(
      home: Scaffold(
        body: ActiveOrderCard(
          repository: repository,
          onOpen: onOpen ?? (_) {},
        ),
      ),
    );

void main() {
  group('ActiveOrderCard.pick', () {
    test('chooses the newest order that has not finished', () {
      final picked = ActiveOrderCard.pick([
        _order(1, 'processing'),
        _order(3, 'delivered'),
        _order(2, 'out_for_delivery'),
      ]);
      expect(picked?.id, 2);
    });

    test('ignores delivered and declined orders', () {
      expect(
        ActiveOrderCard.pick([_order(1, 'delivered'), _order(2, 'rejected')]),
        isNull,
      );
      expect(ActiveOrderCard.pick(const []), isNull);
    });

    test('a failed delivery still needs attention', () {
      expect(ActiveOrderCard.pick([_order(1, 'delivery_failed')])?.id, 1);
    });
  });

  group('ActiveOrderCard widget', () {
    testWidgets('shows the order in progress and opens it on tap',
        (tester) async {
      int? opened;
      await tester.pumpWidget(
        _host(
          _Orders([
            [_order(7, 'processing', name: 'Amoxicillin')],
          ]),
          onOpen: (id) => opened = id,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Order in progress'), findsOneWidget);
      expect(find.text('Amoxicillin'), findsOneWidget);
      expect(find.text('The pharmacy is preparing your medicine.'), findsOneWidget);

      await tester.tap(find.text('Track order'));
      expect(opened, 7);
    });

    testWidgets('shows nothing when no order is in progress', (tester) async {
      await tester.pumpWidget(_host(_Orders([[_order(1, 'delivered')]])));
      await tester.pump();
      await tester.pump();

      expect(find.text('Order in progress'), findsNothing);
    });

    testWidgets('shows nothing, not an error, when orders cannot be read',
        (tester) async {
      await tester.pumpWidget(_host(_Orders([null])));
      await tester.pump();
      await tester.pump();

      expect(find.text('Order in progress'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('follows the order as it moves on', (tester) async {
      await tester.pumpWidget(
        _host(
          _Orders([
            [_order(7, 'processing')],
            [_order(7, 'out_for_delivery')],
          ]),
          // A short interval keeps the test quick.
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('The pharmacy is preparing your medicine.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 21));
      await tester.pump();

      expect(find.text('Your order is on its way.'), findsOneWidget);
    });
  });
}
