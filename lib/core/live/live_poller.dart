import 'dart:async';

import 'package:flutter/widgets.dart';

/// Keeps a piece of data fresh by calling [fetch] on a timer.
///
/// - The first load has no data yet: show a skeleton ([isInitialLoading]).
/// - Later refreshes keep the old data on screen and swap it in quietly.
/// - A failed refresh keeps the last good data and sets [error], so the screen
///   can show a "could not refresh" hint instead of going blank.
/// - Polling pauses while the app is in the background and resumes (with an
///   immediate refresh) when it returns.
/// - After failures the wait grows (up to [maxBackoff]) so a sleeping server
///   is not hammered.
///
/// The backend chose polling over a stream (contract update #1), so screens
/// depend on this class only. Swapping in a stream later changes nothing in
/// the UI.
class LivePoller<T> extends ChangeNotifier with WidgetsBindingObserver {
  LivePoller({
    required this.fetch,
    this.interval = const Duration(seconds: 10),
    this.maxBackoff = const Duration(seconds: 60),
  });

  final Future<T> Function() fetch;
  final Duration interval;
  final Duration maxBackoff;

  T? _data;
  bool _hasData = false;
  Object? _error;
  DateTime? _updatedAt;
  bool _started = false;
  bool _paused = false;
  bool _disposed = false;
  int _failures = 0;
  Timer? _timer;
  Future<void>? _inFlight;

  /// The latest good data, or null before the first successful load.
  T? get data => _data;

  bool get hasData => _hasData;

  /// The last error, cleared by the next successful load.
  Object? get error => _error;

  DateTime? get updatedAt => _updatedAt;

  /// True until the first load finishes (success or failure).
  bool get isInitialLoading => _started && !_hasData && _error == null;

  /// True when there is nothing to show and the first load failed.
  bool get hasBlockingError => !_hasData && _error != null;

  /// True when old data is on screen but the latest refresh failed.
  bool get isStale => _hasData && _error != null;

  bool get isRunning => _started && !_paused;

  /// Begins loading now and keeps refreshing. Safe to call twice.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    _paused = false;
    WidgetsBinding.instance.addObserver(this);
    notifyListeners();
    unawaited(refresh());
  }

  /// Stops polling. Data stays available.
  void stop() {
    if (!_started) return;
    _started = false;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  /// Loads now. Calls made while a load is running share that load.
  Future<void> refresh() {
    if (_disposed) return Future<void>.value();
    _timer?.cancel();
    _timer = null;

    final running = _inFlight;
    if (running != null) return running;

    final future = _load();
    _inFlight = future;
    // Clear after completion, never inside _load: a fetch that fails
    // synchronously would otherwise clear the marker before it was set and
    // leave a finished future stuck here forever.
    unawaited(
      future.whenComplete(() {
        if (identical(_inFlight, future)) _inFlight = null;
      }),
    );
    return future;
  }

  /// Retries after a blocking error: shows the skeleton again.
  Future<void> retry() {
    _error = null;
    _failures = 0;
    notifyListeners();
    return refresh();
  }

  Future<void> _load() async {
    try {
      final result = await fetch();
      if (_disposed) return;
      _data = result;
      _hasData = true;
      _error = null;
      _failures = 0;
      _updatedAt = DateTime.now();
    } catch (error) {
      if (_disposed) return;
      _error = error;
      _failures++;
    }
    if (_disposed) return;
    notifyListeners();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    if (!_started || _paused || _disposed) return;

    var delay = interval;
    if (_failures > 0) {
      final factor = 1 << (_failures > 6 ? 6 : _failures);
      delay = interval * factor;
      if (delay > maxBackoff) delay = maxBackoff;
    }
    _timer = Timer(delay, () => unawaited(refresh()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_started || _disposed) return;
    if (state == AppLifecycleState.resumed) {
      if (_paused) {
        _paused = false;
        unawaited(refresh());
      }
    } else {
      _paused = true;
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
