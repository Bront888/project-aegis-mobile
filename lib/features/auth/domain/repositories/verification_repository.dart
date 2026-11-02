import '../entities/verification_status.dart';

abstract class VerificationRepository {
  Future<VerificationStatus> getStatus();
}
