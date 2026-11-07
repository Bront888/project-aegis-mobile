import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/auth/data/models/login_request_model.dart';
import 'package:project_aegis_mobile/features/auth/data/models/authenticated_user_model.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/phone_verification_repository_impl.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/phone_verification_repository.dart';

class _Recorder implements HttpClientAdapter {
  _Recorder(this.status);

  final int status;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      '{"message":"ok"}',
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

PhoneVerificationRepositoryImpl _repo(_Recorder adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
    ..httpClientAdapter = adapter;
  return PhoneVerificationRepositoryImpl(ApiClient(client: dio));
}

void main() {
  group('login request', () {
    test('phone sign-in sends the phone and no email', () {
      final json = const LoginRequestModel(
        phone: '+2348031234567',
        password: 'pw-12345',
        role: 'patient',
      ).toJson();

      expect(json, {
        'phone': '+2348031234567',
        'password': 'pw-12345',
        'role': 'patient',
      });
      expect(json.containsKey('email'), isFalse);
    });

    test('email sign-in is unchanged and sends no phone', () {
      final json = const LoginRequestModel(
        email: 'a@b.co',
        password: 'pw-12345',
        role: 'patient',
      ).toJson();

      expect(json, {'email': 'a@b.co', 'password': 'pw-12345', 'role': 'patient'});
    });
  });

  test('an account made with a phone number can have no email', () {
    final user = AuthenticatedUserModel.fromJson({
      'id': 1,
      'full_name': 'Ada',
      'email': null,
      'phone': '+2348031234567',
      'role': 'patient',
      'access_token': 't',
      'token_type': 'bearer',
    });

    expect(user.email, '');
    expect(user.phoneNumber, '+2348031234567');
  });

  group('phone verification', () {
    test('send-code posts the number and purpose in the body only', () async {
      final adapter = _Recorder(200);
      await _repo(adapter).sendCode(
        phone: '+2348031234567',
        purpose: PhoneCodePurpose.reset,
      );

      final request = adapter.requests.single;
      expect(request.path, '/auth/phone/send-code');
      expect(request.queryParameters, isEmpty);
      expect(request.data, {'phone': '+2348031234567', 'purpose': 'reset'});
    });

    test('verify posts the trimmed code in the body only', () async {
      final adapter = _Recorder(200);
      await _repo(adapter).verify(phone: '+2348031234567', code: ' 123456 ');

      final request = adapter.requests.single;
      expect(request.path, '/auth/phone/verify');
      expect(request.uri.toString().contains('123456'), isFalse);
      expect(request.data, {'phone': '+2348031234567', 'code': '123456'});
    });

    test('a wrong or expired code is reported plainly', () async {
      expect(
        _repo(_Recorder(400)).verify(phone: '+2348031234567', code: '000000'),
        throwsA(isA<PhoneCodeRejectedException>()),
      );
    });

    test('throttling is reported on both calls', () async {
      expect(
        _repo(_Recorder(429)).sendCode(
          phone: '+2348031234567',
          purpose: PhoneCodePurpose.verify,
        ),
        throwsA(isA<PhoneRateLimitedException>()),
      );
      expect(
        _repo(_Recorder(429)).verify(phone: '+2348031234567', code: '123456'),
        throwsA(isA<PhoneRateLimitedException>()),
      );
    });
  });
}
