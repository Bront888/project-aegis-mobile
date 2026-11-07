import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/tracking/domain/tracking.dart';
import 'package:project_aegis_mobile/features/tracking/domain/tracking_ports.dart';
import 'package:project_aegis_mobile/features/tracking/presentation/location_sharing_controller.dart';

final _now = DateTime.utc(2026, 11, 7, 12);

class _Location implements LocationPort {
  _Location(this.fix);
  LocationFix? fix;
  int reads = 0;

  @override
  Future<LocationFix?> current() async {
    reads++;
    return fix;
  }
}

class _Reporter implements LocationReportRepository {
  final sent = <(int, LocationFix)>[];
  Object? failWith;

  @override
  Future<void> send({required int orderId, required LocationFix fix}) async {
    if (failWith != null) throw failWith!;
    sent.add((orderId, fix));
  }
}

LocationFix _fix([DateTime? at]) =>
    LocationFix(lat: 7.19, lng: 8.13, accuracyM: 10, recordedAt: at ?? _now);

LocationSharingController _controller(_Location l, _Reporter r) =>
    LocationSharingController(
      location: l,
      reporter: r,
      interval: const Duration(hours: 1),
      clock: () => _now,
    );

void main() {
  test('nothing is read or sent before sharing starts', () async {
    final location = _Location(_fix());
    final reporter = _Reporter();
    final c = _controller(location, reporter);
    addTearDown(c.dispose);

    await c.tick();

    expect(c.isSharing, isFalse);
    expect(location.reads, 0);
    expect(reporter.sent, isEmpty);
  });

  test('start sends the current position for that order', () async {
    final reporter = _Reporter();
    final c = _controller(_Location(_fix()), reporter);
    addTearDown(c.dispose);

    c.start(42);
    await Future<void>.delayed(Duration.zero);

    expect(c.isSharing, isTrue);
    expect(reporter.sent.single.$1, 42);
  });

  test('starting the same order again does not restart it', () async {
    final location = _Location(_fix());
    final c = _controller(location, _Reporter());
    addTearDown(c.dispose);

    c.start(42);
    await Future<void>.delayed(Duration.zero);
    c.start(42);
    await Future<void>.delayed(Duration.zero);

    expect(location.reads, 1);
  });

  test('stop ends sharing and later ticks send nothing', () async {
    final reporter = _Reporter();
    final c = _controller(_Location(_fix()), reporter);
    addTearDown(c.dispose);

    c.start(1);
    await Future<void>.delayed(Duration.zero);
    c.stop();
    await c.tick();

    expect(c.isSharing, isFalse);
    expect(reporter.sent, hasLength(1));
  });

  test('a server 409 stops sharing by itself', () async {
    final reporter = _Reporter()..failWith = const DeliveryNotActive();
    final c = _controller(_Location(_fix()), reporter);
    addTearDown(c.dispose);

    c.start(1);
    await Future<void>.delayed(Duration.zero);

    expect(c.isSharing, isFalse);
  });

  test('no position shows "no signal" and sends nothing', () async {
    final reporter = _Reporter();
    final c = _controller(_Location(null), reporter);
    addTearDown(c.dispose);

    c.start(1);
    await Future<void>.delayed(Duration.zero);

    expect(c.isSharing, isTrue);
    expect(c.hasNoSignal, isTrue);
    expect(reporter.sent, isEmpty);
  });

  test('a stale position is not sent, and the signal comes back with a fresh one', () async {
    final location = _Location(_fix(_now.subtract(const Duration(minutes: 6))));
    final reporter = _Reporter();
    final c = _controller(location, reporter);
    addTearDown(c.dispose);

    c.start(1);
    await Future<void>.delayed(Duration.zero);
    expect(c.hasNoSignal, isTrue);
    expect(reporter.sent, isEmpty);

    location.fix = _fix();
    await c.tick();
    expect(c.hasNoSignal, isFalse);
    expect(reporter.sent, hasLength(1));
  });

  test('a failed send keeps sharing on for the next try', () async {
    final reporter = _Reporter()..failWith = Exception('offline');
    final c = _controller(_Location(_fix()), reporter);
    addTearDown(c.dispose);

    c.start(1);
    await Future<void>.delayed(Duration.zero);

    expect(c.isSharing, isTrue);
  });

  test('switching to another order sends for the new one', () async {
    final reporter = _Reporter();
    final c = _controller(_Location(_fix()), reporter);
    addTearDown(c.dispose);

    c.start(1);
    await Future<void>.delayed(Duration.zero);
    c.start(2);
    await Future<void>.delayed(Duration.zero);

    expect(reporter.sent.map((s) => s.$1), [1, 2]);
  });
}
