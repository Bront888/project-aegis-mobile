import '../entities/pharmacy.dart';

abstract class PatientPharmacyRepository {
  Future<List<Pharmacy>> getPharmacies();
}
