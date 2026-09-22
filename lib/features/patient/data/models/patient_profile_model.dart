import '../../domain/entities/patient_profile.dart';

class PatientProfileModel extends PatientProfile {
  const PatientProfileModel({
    required super.id,
    required super.fullName,
    required super.email,
    required super.phoneNumber,
    super.dateOfBirth,
    super.residentialAddress,
    super.profilePicture,
  });

  factory PatientProfileModel.fromJson(Map<String, dynamic> json) {
    final dateOfBirth = json['date_of_birth'] as String?;
    return PatientProfileModel(
      id: json['id'] as int,
      fullName: json['full_name'] as String,
      email: json['email'] as String,
      phoneNumber: json['phone_number'] as String,
      dateOfBirth:
          dateOfBirth == null ? null : DateTime.tryParse(dateOfBirth),
      residentialAddress: json['residential_address'] as String?,
      profilePicture: json['profile_picture'] as String?,
    );
  }
}
