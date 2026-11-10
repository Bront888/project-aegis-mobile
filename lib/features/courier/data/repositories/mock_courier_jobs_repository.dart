import '../../domain/entities/courier_job.dart';
import '../../domain/repositories/courier_jobs_repository.dart';

/// In-memory job board for demos and tests. Never used unless a build asks
/// for it with `--dart-define=OSBRONT_MOCK_JOBS=true`.
class MockCourierJobsRepository implements CourierJobsRepository {
  MockCourierJobsRepository({
    this.delay = const Duration(milliseconds: 350),
    List<CourierJob>? available,
    List<CourierJob>? active,
  })  : _available = List<CourierJob>.of(available ?? _seed),
        _active = List<CourierJob>.of(active ?? const <CourierJob>[]);

  static const _seed = <CourierJob>[
    CourierJob(
      id: 101,
      summary: 'Paracetamol 500mg x2, Vitamin C',
      status: 'ready_for_delivery',
      pharmacyName: 'Greenfield Pharmacy',
      deliveryAddress: '12 Admiralty Way, Lekki',
      earningKobo: 150000,
    ),
    CourierJob(
      id: 102,
      summary: 'Amoxicillin 500mg',
      status: 'ready_for_delivery',
      pharmacyName: 'HealthPlus Yaba',
      deliveryAddress: '4 Herbert Macaulay Way, Yaba',
      earningKobo: 120000,
    ),
    CourierJob(
      id: 103,
      summary: 'Insulin pen, glucose strips',
      status: 'ready_for_delivery',
      pharmacyName: 'Greenfield Pharmacy',
      deliveryAddress: '27 Awolowo Road, Ikoyi',
      earningKobo: 180000,
    ),
  ];

  final Duration delay;
  final List<CourierJob> _available;
  final List<CourierJob> _active;

  Future<void> _wait() => Future<void>.delayed(delay);

  @override
  Future<CourierJobsSnapshot> getJobs() async {
    await _wait();
    return CourierJobsSnapshot(
      available: List<CourierJob>.unmodifiable(_available),
      active: List<CourierJob>.unmodifiable(_active),
    );
  }

  @override
  Future<void> acceptJob(int orderId) async {
    await _wait();
    final index = _available.indexWhere((job) => job.id == orderId);
    if (index < 0) throw const CourierJobGone();
    _active.add(_available.removeAt(index));
  }

  @override
  Future<void> startDelivery(int orderId) async {
    await _wait();
    final index = _active.indexWhere((job) => job.id == orderId);
    if (index < 0) throw const CourierJobGone();
    _active[index] = _active[index].copyWith(status: 'out_for_delivery');
  }

  @override
  Future<void> completeDelivery(
    int orderId, {
    required String deliveryCode,
  }) async {
    await _wait();
    final index = _active.indexWhere((job) => job.id == orderId);
    if (index < 0) throw const CourierJobGone();
    if (_locked) throw const DeliveryCodeLocked();
    if (deliveryCode != demoDeliveryCode) {
      if (++_wrongTries >= 5) _locked = true;
      throw const WrongDeliveryCode();
    }
    _active.removeAt(index);
  }

  @override
  Future<void> reportFailed(
    int orderId, {
    required FailureReason reason,
    required bool calledPatient,
    String? note,
  }) async {
    await _wait();
    if (!calledPatient) throw const WrongDeliveryCode();
    final index = _active.indexWhere((job) => job.id == orderId);
    if (index < 0) throw const CourierJobGone();
    _active.removeAt(index);
  }

  /// Demo code for the sample jobs.
  static const demoDeliveryCode = '1234';
  int _wrongTries = 0;
  bool _locked = false;
}
