import '../entities/courier_job.dart';

/// Thrown by repositories that are not wired to a live job board yet.
class CourierJobsUnavailable implements Exception {
  const CourierJobsUnavailable();
}

/// Thrown when a job was taken or changed by someone else in the meantime.
class CourierJobGone implements Exception {
  const CourierJobGone();
}

/// The delivery code was wrong or missing (400).
class WrongDeliveryCode implements Exception {
  const WrongDeliveryCode();
}

/// Too many wrong tries; an admin must unlock the order (409).
class DeliveryCodeLocked implements Exception {
  const DeliveryCodeLocked();
}

/// Why a delivery failed. The wire value is what the server expects.
enum FailureReason {
  noAnswer('no_answer', 'The patient did not answer'),
  notHome('not_home', 'Nobody was home'),
  refused('refused', 'The patient refused the delivery'),
  wrongAddress('wrong_address', 'The address is wrong');

  const FailureReason(this.wire, this.label);
  final String wire;
  final String label;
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

  /// `POST /orders/{id}/complete-delivery`. The 4-digit [deliveryCode] comes
  /// from the patient and is required for checkout orders.
  Future<void> completeDelivery(int orderId, {required String deliveryCode});

  /// `POST /orders/{id}/delivery-failed`. [calledPatient] must be true.
  Future<void> reportFailed(
    int orderId, {
    required FailureReason reason,
    required bool calledPatient,
    String? note,
  });
}
