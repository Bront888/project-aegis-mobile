import '../entities/patient_care_update.dart';

abstract class PatientCareRepository {
  Future<List<PatientCareUpdate>> getUpdates();
}
