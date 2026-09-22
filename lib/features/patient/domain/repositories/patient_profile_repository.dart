import '../entities/patient_profile.dart';

abstract class PatientProfileRepository {
  Future<PatientProfile> getProfile();

  Future<PatientProfile> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? residentialAddress,
    String? profilePicture,
  });
}
