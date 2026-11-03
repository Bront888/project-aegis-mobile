import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/password_recovery_repository_impl.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/password_recovery_repository.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this.status, [this.body = '{"message":"ok"}']);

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

PasswordRecoveryRepositoryImpl _repo(_Recorder adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter;
  return PasswordRecoveryRepositoryImpl(ApiClient(client: dio));
}

void main() {
  test('requestReset posts only the trimmed email, in the body', () async {
    final adapter = _Recorder(200);
    await _repo(adapter).requestReset(email: '  ada@example.com ');

    final request = adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.path, '/auth/forgot-password');
    expect(request.queryParameters, isEmpty);
    expect(request.data, {'email': 'ada@example.com'});
  });

  test('requestReset reports throttling', () async {
    expect(
      _repo(_Recorder(429)).requestReset(email: 'a@b.co'),
      throwsA(isA<ResetRateLimitedException>()),
    );
  });

  test('requestReset lets other failures through', () async {
    expect(
      _repo(_Recorder(500)).requestReset(email: 'a@b.co'),
      throwsA(isA<DioException>()),
    );
  });

  test('resetPassword sends email, code and new password in the body only',
      () async {
    final adapter = _Recorder(200);
    await _repo(adapter).resetPassword(
      email: ' ada@example.com',
      code: ' 123456 ',
      newPassword: 'correct horse battery',
    );

    final request = adapter.requests.single;
    expect(request.path, '/auth/reset-password');
    // Nothing secret may travel in the address.
    expect(request.queryParameters, isEmpty);
    expect(request.uri.toString().contains('123456'), isFalse);
    expect(request.uri.toString().contains('correct'), isFalse);
    expect(
      jsonDecode(jsonEncode(request.data)),
      {
        'email': 'ada@example.com',
        'code': '123456',
        'new_password': 'correct horse battery',
      },
    );
  });

  test('a 400 means the code is wrong, expired or locked', () async {
    expect(
      _repo(_Recorder(400, '{"detail":"Invalid or expired code"}')).resetPassword(
        email: 'a@b.co',
        code: '000000',
        newPassword: 'longenough1',
      ),
      throwsA(isA<InvalidResetCodeException>()),
    );
  });

  test('a 429 on reset is reported as throttling', () async {
    expect(
      _repo(_Recorder(429)).resetPassword(
        email: 'a@b.co',
        code: '123456',
        newPassword: 'longenough1',
      ),
      throwsA(isA<ResetRateLimitedException>()),
    );
  });
}
