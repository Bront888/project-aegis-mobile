import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/core/live/live_poller.dart';

void main() {
  const interval = Duration(seconds: 10);

  testWidgets('loads once, then refreshes on the interval', (tester) async {
    var calls = 0;
    final poller = LivePoller<int>(
      fetch: () async => ++calls,
      interval: interval,
    );

    poller.start();
    expect(poller.isInitialLoading, isTrue);
    await tester.pump();

    expect(poller.hasData, isTrue);
    expect(poller.data, 1);
    expect(poller.isInitialLoading, isFalse);

    await tester.pump(interval);
    expect(poller.data, 2);
    await tester.pump(interval);
    expect(poller.data, 3);

    poller.dispose();
  });

  testWidgets('keeps the last data when a refresh fails, then recovers', (
    tester,
  ) async {
    var calls = 0;
    var fail = false;
    final poller = LivePoller<int>(
      fetch: () async {
        calls++;
        if (fail) throw StateError('offline');
        return calls;
      },
      interval: interval,
    );

    poller.start();
    await tester.pump();
    expect(poller.data, 1);

    fail = true;
    await tester.pump(interval);
    expect(poller.data, 1, reason: 'old data stays on screen');
    expect(poller.isStale, isTrue);
    expect(poller.hasBlockingError, isFalse);

    fail = false;
    await tester.pump(interval * 2); // one failure doubles the wait
    expect(poller.isStale, isFalse);
    expect(poller.error, isNull);
    expect(poller.data, calls);

    poller.dispose();
  });

  testWidgets('a failed first load is a blocking error, retry loads again', (
    tester,
  ) async {
    var fail = true;
    final poller = LivePoller<String>(
      fetch: () async {
        if (fail) throw StateError('server asleep');
        return 'ok';
      },
      interval: interval,
    );

    poller.start();
    await tester.pump();
    expect(poller.hasBlockingError, isTrue);
    expect(poller.isInitialLoading, isFalse);

    fail = false;
    final retried = poller.retry();
    expect(poller.isInitialLoading, isTrue, reason: 'skeleton shows again');
    await tester.pump();
    await retried;
    expect(poller.data, 'ok');
    expect(poller.hasBlockingError, isFalse);

    poller.dispose();
  });

  testWidgets('waits longer after failures', (tester) async {
    var calls = 0;
    final poller = LivePoller<int>(
      fetch: () async {
        calls++;
        throw StateError('down');
      },
      interval: interval,
    );

    poller.start();
    await tester.pump();
    expect(calls, 1);

    await tester.pump(const Duration(seconds: 19));
    expect(calls, 1, reason: 'first retry waits 2x the interval');
    await tester.pump(const Duration(seconds: 1));
    expect(calls, 2);

    poller.dispose();
  });

  testWidgets('pauses in the background and refreshes on return', (
    tester,
  ) async {
    var calls = 0;
    final poller = LivePoller<int>(
      fetch: () async => ++calls,
      interval: interval,
    );

    poller.start();
    await tester.pump();
    expect(calls, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(interval * 3);
    expect(calls, 1, reason: 'no polling while backgrounded');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(calls, 2, reason: 'refreshes as soon as the app returns');

    poller.dispose();
  });

  testWidgets('a fetch that throws synchronously does not wedge the poller', (
    tester,
  ) async {
    var calls = 0;
    final poller = LivePoller<int>(
      fetch: () {
        calls++;
        throw StateError('sync failure');
      },
      interval: interval,
    );

    poller.start();
    await tester.pump();
    await poller.refresh();
    await poller.refresh();

    expect(calls, greaterThanOrEqualTo(3));
    expect(poller.hasBlockingError, isTrue);

    poller.dispose();
  });

  testWidgets('concurrent refresh calls share one request', (tester) async {
    var calls = 0;
    final poller = LivePoller<int>(
      fetch: () async {
        calls++;
        await Future<void>.delayed(const Duration(seconds: 1));
        return calls;
      },
      interval: interval,
    );

    poller.start();
    final a = poller.refresh();
    final b = poller.refresh();
    await tester.pump(const Duration(seconds: 1));
    await Future.wait([a, b]);

    expect(calls, 1);

    poller.dispose();
  });

  testWidgets('stops polling after dispose', (tester) async {
    var calls = 0;
    final poller = LivePoller<int>(
      fetch: () async => ++calls,
      interval: interval,
    );

    poller.start();
    await tester.pump();
    poller.dispose();

    await tester.pump(interval * 3);
    expect(calls, 1);
  });
}
