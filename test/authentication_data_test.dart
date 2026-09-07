import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/auth/data/models/authenticated_user_model.dart';
import 'package:project_aegis_mobile/features/auth/data/models/login_request_model.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';

void main() {
  group('LoginRequestModel', () {
    test('serializes the backend login contract', () {
      const request = LoginRequestModel(
        email: 'patient@example.com',
        password: 'secret-password',
        role: 'patient',
      );

      expect(request.toJson(), {
        'email': 'patient@example.com',
        'password': 'secret-password',
        'role': 'patient',
      });
    });
  });

  group('AuthenticatedUserModel', () {
    test('parses every supported backend role', () {
      for (final role in UserRole.values) {
        final user = AuthenticatedUserModel.fromJson({
          'id': 42,
          'full_name': 'Test User',
          'email': 'test@example.com',
          'phone_number': '08000000000',
          'role': role.name,
          'access_token': 'access-token',
          'token_type': 'bearer',
        });

        expect(user.id, 42);
        expect(user.fullName, 'Test User');
        expect(user.email, 'test@example.com');
        expect(user.phoneNumber, '08000000000');
        expect(user.role, role);
        expect(user.accessToken, 'access-token');
        expect(user.tokenType, 'bearer');
      }
    });

    test('preserves the authenticated user contract', () {
      final user = AuthenticatedUserModel.fromJson({
        'id': 7,
        'full_name': 'Pharmacist User',
        'email': 'pharmacist@example.com',
        'phone_number': '08111111111',
        'role': 'pharmacist',
        'access_token': 'jwt-token',
        'token_type': 'bearer',
      });

      expect(user, isA<AuthenticatedUser>());
      expect(user.role, UserRole.pharmacist);
    });
  });
}
