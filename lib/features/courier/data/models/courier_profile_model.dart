import '../../domain/entities/courier_profile.dart';

class CourierProfileModel extends CourierProfile {
  const CourierProfileModel({
    required super.userId,
    required super.fullName,
    required super.email,
    required super.phoneNumber,
    super.dateOfBirth,
    super.residentialAddress,
    super.profilePicture,
    required super.governmentIdType,
    required super.vehicleType,
    required super.vehicleRegistrationNumber,
    required super.driverLicenseNumber,
    required super.driverLicenseExpiryDate,
    required super.deliveryCoverageArea,
    required super.emergencyContactName,
    required super.emergencyContactRelationship,
    required super.emergencyContactPhone,
    required super.verificationStatus,
  });

  factory CourierProfileModel.fromJson(Map<String, dynamic> json) {
    return CourierProfileModel(
      userId: json['user_id'] as int,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      phoneNumber: json['phone_number'] as String,
      dateOfBirth: json['date_of_birth'] as String?,
      residentialAddress: json['residential_address'] as String?,
      profilePicture: json['profile_picture'] as String?,
      governmentIdType: json['government_id_type'] as String,
      vehicleType: json['vehicle_type'] as String,
      vehicleRegistrationNumber: json['vehicle_registration_number'] as String,
      driverLicenseNumber: json['driver_license_number'] as String,
      driverLicenseExpiryDate: json['driver_license_expiry_date'] as String,
      deliveryCoverageArea: json['delivery_coverage_area'] as String,
      emergencyContactName: json['emergency_contact_name'] as String,
      emergencyContactRelationship: json['emergency_contact_relationship'] as String,
      emergencyContactPhone: json['emergency_contact_phone'] as String,
      verificationStatus: json['verification_status'] as String,
    );
  }
}
