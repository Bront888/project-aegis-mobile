import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/courier/data/repositories/courier_balance_repository_impl.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_balance.dart';
import 'package:project_aegis_mobile/features/patient/data/models/patient_order_model.dart';

class _Reply implements HttpClientAdapter {
  _Reply(this.body);
  final String body;
  String? path;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    path = o.path;
    return ResponseBody.fromString(body, 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _order(Object? code) => {
      'id': 1,
      'medicine_name': 'Paracetamol',
      'quantity': 2,
      'status': 'out_for_delivery',
      'delivery_code': code,
    };

void main() {
  group('patient order delivery code', () {
    test('a 4-digit code is read', () {
      expect(PatientOrderModel.fromJson(_order('4821')).deliveryCode, '4821');
    });

    test('null, short, long or non-digit values are ignored', () {
      for (final bad in [null, '', '123', '12345', 'abcd', 4821]) {
        expect(PatientOrderModel.fromJson(_order(bad)).deliveryCode, isNull, reason: '$bad');
      }
    });

    test('the failed reason is read', () {
      final o = PatientOrderModel.fromJson({
        ..._order(null),
        'status': 'delivery_failed',
        'delivery_failed_reason': 'no_answer',
      });
      expect(o.deliveryFailedReason, 'no_answer');
    });
  });

  group('courier balance', () {
    test('reads the three fields from GET /courier/balance', () async {
      final a = _Reply('{"balance_kobo":125000,"earned_this_month_kobo":80000,"next_payout_date":"2026-11-28"}');
      final repo = CourierBalanceRepositoryImpl(ApiClient(
          client: Dio(BaseOptions(baseUrl: 'https://example.test'))..httpClientAdapter = a));
      final b = await repo.getBalance();
      expect(a.path, '/courier/balance');
      expect((b.balanceKobo, b.earnedThisMonthKobo), (125000, 80000));
      expect(b.nextPayoutDate?.day, 28);
    });

    test('a malformed answer is refused', () {
      expect(() => CourierBalance.fromJson({'balance_kobo': '1'}), throwsFormatException);
    });
  });
}
