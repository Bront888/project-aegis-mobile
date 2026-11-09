/// A delivery a courier can take or is carrying out.
class CourierJob {
  const CourierJob({
    required this.id,
    required this.summary,
    required this.status,
    this.pharmacyName,
    this.deliveryAddress,
    this.earningKobo,
    this.isEmergency = false,
    this.deliveryTown,
  });

  /// The order id.
  final int id;

  /// What is being delivered, for example `Paracetamol 500mg x2`.
  final String summary;

  /// Order status: `ready_for_delivery` or `out_for_delivery`.
  final String status;
  final String? pharmacyName;
  final String? deliveryAddress;
  final int? earningKobo;

  /// Emergency jobs are listed first.
  final bool isEmergency;

  /// The town to deliver to (roadmap #8).
  final String? deliveryTown;

  bool get isStarted => status == 'out_for_delivery';

  CourierJob copyWith({String? status}) => CourierJob(
        id: id,
        summary: summary,
        status: status ?? this.status,
        pharmacyName: pharmacyName,
        deliveryAddress: deliveryAddress,
        earningKobo: earningKobo,
        isEmergency: isEmergency,
        deliveryTown: deliveryTown,
      );
}

/// What the job board shows: jobs anyone can take, and the courier's own.
class CourierJobsSnapshot {
  const CourierJobsSnapshot({
    this.available = const <CourierJob>[],
    this.active = const <CourierJob>[],
  });

  final List<CourierJob> available;
  final List<CourierJob> active;

  bool get isEmpty => available.isEmpty && active.isEmpty;

  /// The same jobs with emergency ones first. Order is otherwise unchanged.
  CourierJobsSnapshot get emergencyFirst => CourierJobsSnapshot(
        available: _emergencyFirst(available),
        active: _emergencyFirst(active),
      );

  static List<CourierJob> _emergencyFirst(List<CourierJob> jobs) => [
        ...jobs.where((job) => job.isEmergency),
        ...jobs.where((job) => !job.isEmergency),
      ];
}
