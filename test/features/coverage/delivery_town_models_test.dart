import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_job.dart';
import 'package:project_aegis_mobile/features/patient/data/models/patient_order_model.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/models/pharmacist_order_model.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';

void main() {
  final base = {
    'id': 1,
    'medicine_name': 'Paracetamol',
    'quantity': 1,
    'status': 'pending',
  };

  test('patient orders read delivery_town, and its absence', () {
    expect(PatientOrderModel.fromJson({...base, 'delivery_town': 'Otukpo'}).deliveryTown, 'Otukpo');
    expect(PatientOrderModel.fromJson(base).deliveryTown, isNull);
    expect(PatientOrderModel.fromJson({...base, 'delivery_town': null}).deliveryTown, isNull);
  });

  test('pharmacist orders read the town and still have no address field', () {
    final order = PharmacistOrderModel.fromJson({
      ...base,
      'delivery_town': 'Gboko',
      // Even if a server sent one by mistake, the model has nowhere to keep it.
      'delivery_address': '12 Secret Street',
    });

    expect(order.deliveryTown, 'Gboko');
    expect(order.toString().contains('Secret'), isFalse);
  });

  test('checkout orders keep the pharmacy spelling of the town', () {
    final order = CheckoutOrder.fromJson({
      'id': 7,
      'status': 'pending',
      'delivery_address': '12 Admiralty Way',
      'delivery_town': 'Otukpo',
      'items': <Object>[],
    });
    expect(order.deliveryTown, 'Otukpo');
    expect(CheckoutOrder.fromJson({'id': 8}).deliveryTown, isNull);
  });

  test('courier jobs carry the town through copyWith', () {
    const job = CourierJob(
      id: 1,
      summary: 'a',
      status: 'ready_for_delivery',
      deliveryTown: 'Otukpo',
    );
    expect(job.copyWith(status: 'out_for_delivery').deliveryTown, 'Otukpo');
  });
}
