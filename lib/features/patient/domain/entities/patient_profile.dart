class PatientProfile {
  const PatientProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.dateOfBirth,
    this.residentialAddress,
    this.profilePicture,
  });

  final int id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final DateTime? dateOfBirth;
  final String? residentialAddress;
  final String? profilePicture;
}
