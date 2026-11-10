import 'package:flutter/foundation.dart';

import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_error_message.dart';
import '../../domain/entities/courier_job.dart';
import '../../domain/repositories/courier_jobs_repository.dart';

/// Live job board plus the accept / start / complete actions.
///
/// Every action returns null on success or a short message to show the
/// courier. The board refreshes right after each action.
class CourierJobsController extends ChangeNotifier {
  CourierJobsController(
    CourierJobsRepository repository, {
    Duration interval = const Duration(seconds: 10),
    this.onDeliveryFinished,
  })  : _repository = repository,
        poller = LivePoller<CourierJobsSnapshot>(
          fetch: repository.getJobs,
          interval: interval,
        ) {
    poller.addListener(notifyListeners);
  }

  final CourierJobsRepository _repository;

  /// Called the moment a delivery is completed, before the board refreshes, so
  /// location sharing can stop at once (contract update #9, B).
  final VoidCallback? onDeliveryFinished;
  final LivePoller<CourierJobsSnapshot> poller;
  final Set<int> _busy = <int>{};
  bool _disposed = false;

  void start() => poller.start();

  CourierJobsSnapshot get snapshot =>
      (poller.data ?? const CourierJobsSnapshot()).emergencyFirst;

  /// True while the app has no job endpoints to talk to.
  bool get notConnected => poller.error is CourierJobsUnavailable;

  bool isBusy(int orderId) => _busy.contains(orderId);

  Future<String?> accept(int orderId) =>
      _run(orderId, () => _repository.acceptJob(orderId));

  Future<String?> startDelivery(int orderId) =>
      _run(orderId, () => _repository.startDelivery(orderId));

  Future<String?> complete(int orderId, String deliveryCode) =>
      _run(orderId, () async {
        await _repository.completeDelivery(orderId, deliveryCode: deliveryCode);
        onDeliveryFinished?.call();
      });

  Future<String?> reportFailed(
    int orderId, {
    required FailureReason reason,
    required bool calledPatient,
    String? note,
  }) =>
      _run(orderId, () async {
        await _repository.reportFailed(
          orderId,
          reason: reason,
          calledPatient: calledPatient,
          note: note,
        );
        onDeliveryFinished?.call();
      });

  Future<String?> _run(int orderId, Future<void> Function() action) async {
    if (_busy.contains(orderId)) return null;
    _busy.add(orderId);
    notifyListeners();

    String? failure;
    try {
      await action();
    } on CourierJobsUnavailable {
      failure = 'Deliveries are not connected yet.';
    } on WrongDeliveryCode {
      failure = 'That code is not right. Ask the patient to check it.';
    } on DeliveryCodeLocked {
      failure = 'Too many wrong tries. Contact OSBRONT.';
    } on CourierJobGone {
      failure = 'That job is no longer available.';
    } catch (error) {
      failure = apiErrorMessage(error);
    }

    _busy.remove(orderId);
    if (_disposed) return failure;

    // Refresh either way: after a success to show the new state, after a
    // failure so a stale card (for example a job someone else took) goes away.
    await poller.refresh();
    if (!_disposed) notifyListeners();
    return failure;
  }

  @override
  void dispose() {
    _disposed = true;
    poller.removeListener(notifyListeners);
    poller.dispose();
    super.dispose();
  }
}
