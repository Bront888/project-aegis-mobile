import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';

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
  static const _profilePictureKey = 'auth.profile_picture';
  static const _refreshTokenKey = 'auth.refresh_token';

  Future<void> saveSession({
    required int userId,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String role,
    required String accessToken,
    required String tokenType,
    String? profilePicture,
    String? refreshToken,
  }) async {
    final writes = <Future<void>>[
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _tokenTypeKey, value: tokenType),
      _storage.write(key: _userIdKey, value: userId.toString()),
      _storage.write(key: _fullNameKey, value: fullName),
      _storage.write(key: _emailKey, value: email),
      _storage.write(key: _phoneNumberKey, value: phoneNumber),
      _storage.write(key: _roleKey, value: role),
    ];
    if (profilePicture != null) {
      writes.add(
        _storage.write(key: _profilePictureKey, value: profilePicture),
      );
    }
    if (refreshToken != null && refreshToken.isNotEmpty) {
      writes.add(_storage.write(key: _refreshTokenKey, value: refreshToken));
    }
    await Future.wait(writes);
  }

  /// The refresh token is deliberately not part of [AuthenticatedUser], so it
  /// never travels through widgets, routes or debug output. Only the network
  /// layer reads it, through this method.
  Future<String?> readRefreshToken() async {
    final value = await _storage.read(key: _refreshTokenKey);
    return value == null || value.isEmpty ? null : value;
  }

  /// Stores the tokens from `POST /auth/refresh`. The refresh token rotates,
  /// so the new one must replace the old one before anything is retried.
  Future<void> saveRotatedTokens({
    required String accessToken,
    required String refreshToken,
    required String tokenType,
  }) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _tokenTypeKey, value: tokenType),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
    ]);
  }

  Future<AuthenticatedUser?> readSession() async {
    final values = await Future.wait([
      _storage.read(key: _accessTokenKey),
      _storage.read(key: _tokenTypeKey),
      _storage.read(key: _userIdKey),
      _storage.read(key: _fullNameKey),
      _storage.read(key: _emailKey),
      _storage.read(key: _phoneNumberKey),
      _storage.read(key: _roleKey),
      _storage.read(key: _profilePictureKey),
    ]);

    final accessToken = values[0];
    final tokenType = values[1];
    final userId = values[2];
    final fullName = values[3];
    final email = values[4];
    final phoneNumber = values[5];
    final role = values[6];
    final profilePicture = values[7];

    if ([
      accessToken,
      tokenType,
      userId,
      fullName,
      email,
      phoneNumber,
      role,
    ].any((value) => value == null || value.isEmpty)) {
      return null;
    }

    final parsedUserId = int.tryParse(userId!);
    if (parsedUserId == null) {
      await clearSession();
      return null;
    }

    final parsedRole =
        UserRole.values.where((item) => item.name == role).firstOrNull;
    if (parsedRole == null) {
      await clearSession();
      return null;
    }

    return AuthenticatedUser(
      id: parsedUserId,
      fullName: fullName!,
      email: email!,
      phoneNumber: phoneNumber!,
      role: parsedRole,
      accessToken: accessToken!,
      tokenType: tokenType!,
      profilePicture: profilePicture,
    );
  }

  Future<void> clearSession() async {
    await _storage.deleteAll();
  }
}
