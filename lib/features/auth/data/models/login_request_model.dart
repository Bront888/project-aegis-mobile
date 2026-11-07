class LoginRequestModel {
  const LoginRequestModel({
    this.email,
    this.phone,
    required this.password,
    required this.role,
  }) : assert(
          (email == null) != (phone == null),
          'Send exactly one of email or phone.',
        );

  final String? email;
  final String? phone;
  final String password;
  final String role;

  /// Exactly one of `email` / `phone` is sent, never both.
  Map<String, dynamic> toJson() {
    return {
      'email': ?email,
      'phone': ?phone,
      'password': password,
      'role': role,
    };
  }
}
