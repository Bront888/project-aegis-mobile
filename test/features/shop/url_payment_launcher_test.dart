import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/shop/data/url_payment_launcher.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';
import 'package:url_launcher/url_launcher.dart';

class _FakeLaunch {
  _FakeLaunch({this.result = true, this.error});

  final bool result;
  final Object? error;
  final opened = <(Uri, LaunchMode)>[];

  Future<bool> call(Uri url, LaunchMode mode) async {
    opened.add((url, mode));
    if (error != null) throw error!;
    return result;
  }
}

PaymentSession _session(String address) => PaymentSession(Uri.parse(address));

void main() {
  test('opens a Paystack page in the system browser', () async {
    final launch = _FakeLaunch();
    final launcher = UrlPaymentLauncher(launch: launch.call);

    final opened = await launcher.open(
      _session('https://checkout.paystack.com/abc'),
    );

    expect(opened, isTrue);
    expect(launch.opened.single.$1.host, 'checkout.paystack.com');
    expect(launch.opened.single.$2, LaunchMode.externalApplication);
  });

  test('never opens another host', () async {
    final launch = _FakeLaunch();
    final launcher = UrlPaymentLauncher(launch: launch.call);

    for (final address in [
      'https://pay.evil.example/abc',
      'https://paystack.com.evil.example/abc',
      'https://user:pass@checkout.paystack.com/abc',
    ]) {
      expect(await launcher.open(_session(address)), isFalse, reason: address);
    }
    expect(launch.opened, isEmpty);
  });

  test('never opens http or a custom scheme', () async {
    final launch = _FakeLaunch();
    final launcher = UrlPaymentLauncher(launch: launch.call);

    expect(
      await launcher.open(_session('http://checkout.paystack.com/abc')),
      isFalse,
    );
    expect(
      await launcher.open(_session('paystack://checkout.paystack.com/abc')),
      isFalse,
    );
    expect(launch.opened, isEmpty);
  });

  test(
    'a launch that fails or throws reports false, so the person can retry',
    () async {
      final refused = UrlPaymentLauncher(
        launch: _FakeLaunch(result: false).call,
      );
      final throwing = UrlPaymentLauncher(
        launch: _FakeLaunch(error: Exception('no browser')).call,
      );
      final session = _session('https://checkout.paystack.com/abc');

      expect(await refused.open(session), isFalse);
      expect(await throwing.open(session), isFalse);
    },
  );

  test('the shop opens payments with the real launcher by default', () {
    expect(ShopDependencies().payment, isA<UrlPaymentLauncher>());
  });
}
