import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/tracking_ports.dart';

/// Shares the rider's position while one delivery is under way.
///
/// - Starts only when told to ([start]) for an order that is out for delivery.
/// - At most one point every [interval] (the server allows one per 10 s).
/// - Keeps nothing: the latest point is sent and dropped, no history.
/// - Stops by itself when the server says the delivery is over (409), when
///   [stop] is called, and when the controller is disposed.
/// - [isSharing] drives the clear "Sharing your location" indicator.
class LocationSharingController extends ChangeNotifier {
  LocationSharingController({
    required this.location,
    required this.reporter,
    this.interval = const Duration(seconds: 15),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LocationPort location;
  final LocationReportRepository reporter;
  final Duration interval;
  final DateTime Function() _clock;

  Timer? _timer;
  int? _orderId;
  bool _sending = false;
  bool _disposed = false;
  bool _noSignal = false;

  /// True while a delivery is being shared.
  bool get isSharing => _orderId != null;

  /// True when sharing is on but the phone gave no usable position (location
  /// off, permission missing). The indicator then says so.
  bool get hasNoSignal => _noSignal;

  /// Starts sharing for [orderId]. Asking again for the same order does
  /// nothing; a different order replaces the old one.
  void start(int orderId) {
    if (_orderId == orderId) return;
    _timer?.cancel();
    _orderId = orderId;
    _noSignal = false;
    _timer = Timer.periodic(interval, (_) => tick());
    _notify();
    unawaited(tick());
  }

  /// Stops sharing and forgets the order.
  void stop() {
    _timer?.cancel();
    _timer = null;
    final wasSharing = _orderId != null;
    _orderId = null;
    _noSignal = false;
    if (wasSharing) _notify();
  }

  /// One read-and-send. Public so tests (and a manual "refresh") can drive it.
  Future<void> tick() async {
    final orderId = _orderId;
    if (orderId == null || _sending) return;
    _sending = true;
    try {
      final fix = await location.current();
      if (_orderId != orderId) return;
      if (fix == null || !fix.isSendable(_clock())) {
        _setNoSignal(true);
        return;
      }
      await reporter.send(orderId: orderId, fix: fix);
      _setNoSignal(false);
    } on DeliveryNotActive {
      stop();
    } catch (_) {
      // A failed send is not worth stopping for: try again at the next tick.
      // Nothing about the position is logged.
    } finally {
      _sending = false;
    }
  }

  void _setNoSignal(bool value) {
    if (_noSignal == value) return;
    _noSignal = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _orderId = null;
    super.dispose();
  }
}
