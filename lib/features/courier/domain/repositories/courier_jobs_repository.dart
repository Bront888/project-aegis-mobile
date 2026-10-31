import '../entities/courier_job.dart';

/// Thrown by repositories that are not wired to a live job board yet.
class CourierJobsUnavailable implements Exception {
  const CourierJobsUnavailable();
}

/// Thrown when a job was taken or changed by someone else in the meantime.
class CourierJobGone implements Exception {
  const CourierJobGone();
}

/// The courier job board and delivery actions.
///
/// The backend lists these actions under `/orders` (accept, start delivery,
/// complete delivery) but the exact paths and response fields are not yet in
/// the API contract. Until they are, the app uses
/// [UnconnectedCourierJobsRepository] in real builds. Replace it with a Dio
/// implementation as soon as the contract names the endpoints.
abstract class CourierJobsRepository {
  Future<CourierJobsSnapshot> getJobs();

  Future<void> acceptJob(int orderId);

  Future<void> startDelivery(int orderId);

  Future<void> completeDelivery(int orderId);
}
