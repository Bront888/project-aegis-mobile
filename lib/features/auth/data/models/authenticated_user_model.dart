import '../../domain/entities/authenticated_user.dart';

class AuthenticatedUserModel extends AuthenticatedUser {
  const AuthenticatedUserModel({
    required super.id,
    required super.fullName,
    required super.email,
    required super.phoneNumber,
    required super.role,
    required super.accessToken,
    required super.tokenType,
    super.dateOfBirth,
    super.residentialAddress,
    super.profilePicture,
    this.refreshToken,
  });

  /// Kept on the model only, so it can be handed to secure storage at login
  /// and is not part of the [AuthenticatedUser] the screens hold.
  final String? refreshToken;

  factory AuthenticatedUserModel.fromJson(Map<String, dynamic> json) {
    final dateOfBirth = json['date_of_birth'] as String?;
    return AuthenticatedUserModel(
      id: json['id'] as int,
      fullName: json['full_name'] as String,
      // An account made with a phone number may have no email yet.
      email: json['email'] as String? ?? '',
      phoneNumber:
          (json['phone_number'] ?? json['phone']) as String? ?? '',
      role: UserRole.values.firstWhere(
        (role) => role.name == json['role'],
      ),
      accessToken: json['access_token'] as String,
      tokenType: json['token_type'] as String,
      dateOfBirth:
          dateOfBirth == null ? null : DateTime.tryParse(dateOfBirth),
      residentialAddress: json['residential_address'] as String?,
      profilePicture: json['profile_picture'] as String?,
      refreshToken: json['refresh_token'] as String?,
    );
  }
}
