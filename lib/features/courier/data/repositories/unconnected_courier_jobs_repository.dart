import '../../domain/entities/courier_job.dart';
import '../../domain/repositories/courier_jobs_repository.dart';

/// Used in real builds until the job endpoints are in the API contract. Every
/// call reports "not connected" so the screen can say so honestly, instead of
/// showing made-up jobs to a real courier.
class UnconnectedCourierJobsRepository implements CourierJobsRepository {
  const UnconnectedCourierJobsRepository();

  @override
  Future<CourierJobsSnapshot> getJobs() async =>
      throw const CourierJobsUnavailable();

  @override
  Future<void> acceptJob(int orderId) async =>
      throw const CourierJobsUnavailable();

  @override
  Future<void> startDelivery(int orderId) async =>
      throw const CourierJobsUnavailable();

  @override
  Future<void> completeDelivery(
    int orderId, {
    required String deliveryCode,
  }) async =>
      throw const CourierJobsUnavailable();

  @override
  Future<void> reportFailed(
    int orderId, {
    required FailureReason reason,
    required bool calledPatient,
    String? note,
  }) async =>
      throw const CourierJobsUnavailable();
}
