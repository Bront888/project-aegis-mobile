import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/network/api_error_message.dart';

DioException _error({int? status, Object? data, DioExceptionType? type}) {
  final request = RequestOptions(path: '/x');
  return DioException(
    requestOptions: request,
    type: type ?? DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: request, statusCode: status, data: data),
  );
}

void main() {
  _paymentRequiredTests();

  test('recognises the verification-required 403', () {
    final error = _error(status: 403, data: {'detail': verificationRequiredDetail});
    expect(isVerificationRequired(error), isTrue);
    expect(apiErrorMessage(error), 'Your account is still being reviewed.');
  });

  test('other 403s are not treated as verification', () {
    final error = _error(status: 403, data: {'detail': 'Forbidden'});
    expect(isVerificationRequired(error), isFalse);
    expect(apiErrorMessage(error), 'Forbidden');
  });

  test('maps throttling, server and network errors', () {
    expect(apiErrorMessage(_error(status: 429)), contains('Too many'));
    expect(apiErrorMessage(_error(status: 503)), contains('temporarily unavailable'));
    expect(
      apiErrorMessage(_error(type: DioExceptionType.connectionTimeout)),
      contains('Unable to reach'),
    );
  });

  test('non-Dio errors use the fallback', () {
    expect(apiErrorMessage(StateError('x'), fallback: 'Oops'), 'Oops');
  });
}

void _paymentRequiredTests() {
  group('isPaymentRequired', () {
    DioException conflict(Object? data, {int status = 409}) {
      final options = RequestOptions(path: '/orders/1/transition');
      return DioException(
        requestOptions: options,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: status,
          data: data,
        ),
      );
    }

    test('recognises the 409 Payment required answer', () {
      expect(isPaymentRequired(conflict({'detail': 'Payment required'})), isTrue);
    });

    test('ignores other 409s and other statuses', () {
      expect(isPaymentRequired(conflict({'detail': 'Not enough stock'})), isFalse);
      expect(
        isPaymentRequired(conflict({'detail': 'Payment required'}, status: 400)),
        isFalse,
      );
      expect(isPaymentRequired(conflict(null)), isFalse);
      expect(isPaymentRequired(Exception('x')), isFalse);
    });
  });
}
