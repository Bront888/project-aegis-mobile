import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  SecureStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessTokenKey = 'auth.access_token';
  static const _tokenTypeKey = 'auth.token_type';
  static const _userIdKey = 'auth.user_id';
  static const _fullNameKey = 'auth.full_name';
  static const _emailKey = 'auth.email';
  static const _phoneNumberKey = 'auth.phone_number';
  static const _roleKey = 'auth.role';

  Future<void> saveSession({
    required int userId,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String role,
    required String accessToken,
    required String tokenType,
  }) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _tokenTypeKey, value: tokenType),
      _storage.write(key: _userIdKey, value: userId.toString()),
      _storage.write(key: _fullNameKey, value: fullName),
      _storage.write(key: _emailKey, value: email),
      _storage.write(key: _phoneNumberKey, value: phoneNumber),
      _storage.write(key: _roleKey, value: role),
    ]);
  }

  Future<void> clearSession() async {
    await _storage.deleteAll();
  }
}
