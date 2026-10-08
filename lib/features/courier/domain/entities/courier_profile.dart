class CourierProfile {
  const CourierProfile({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    this.dateOfBirth,
    this.residentialAddress,
    this.profilePicture,
    required this.governmentIdType,
    required this.vehicleType,
    required this.vehicleRegistrationNumber,
    required this.driverLicenseNumber,
    required this.driverLicenseExpiryDate,
    required this.deliveryCoverageArea,
    required this.emergencyContactName,
    required this.emergencyContactRelationship,
    required this.emergencyContactPhone,
    required this.verificationStatus,
  });

  final int userId;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String? dateOfBirth;
  final String? residentialAddress;
  final String? profilePicture;
  final String governmentIdType;
  final String vehicleType;
  final String vehicleRegistrationNumber;
  final String driverLicenseNumber;
  final String driverLicenseExpiryDate;
  final String deliveryCoverageArea;
  final String emergencyContactName;
  final String emergencyContactRelationship;
  final String emergencyContactPhone;
  final String verificationStatus;
}
