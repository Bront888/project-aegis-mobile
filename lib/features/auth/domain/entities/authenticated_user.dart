enum UserRole {
  patient,
  pharmacist,
  courier,
  admin,
}

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    required this.accessToken,
    required this.tokenType,
    this.dateOfBirth,
    this.residentialAddress,
    this.profilePicture,
  });

  final int id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final UserRole role;
  final String accessToken;
  final String tokenType;
  final DateTime? dateOfBirth;
  final String? residentialAddress;
  final String? profilePicture;
}
