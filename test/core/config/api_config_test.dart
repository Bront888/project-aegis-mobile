import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/staging_badge.dart';
import 'package:project_aegis_mobile/core/config/api_config.dart';

const _staging = 'https://osbront-staging-backend.onrender.com';

void main() {
  group('ApiConfig.resolve', () {
    test('no define means production', () {
      expect(
        ApiConfig.resolve('', staging: false),
        ApiConfig.productionBaseUrl,
      );
      expect(ApiConfig.baseUrl, ApiConfig.productionBaseUrl);
    });

    test('a staging build can point at staging', () {
      expect(ApiConfig.resolve(_staging, staging: true), _staging);
      expect(ApiConfig.resolve('$_staging/', staging: true), _staging);
    });

    test('only https addresses are accepted', () {
      for (final bad in [
        'http://osbront-staging-backend.onrender.com',
        'ftp://osbront-staging-backend.onrender.com',
        'osbront-staging-backend.onrender.com',
        'https://user:pass@osbront-staging-backend.onrender.com',
        'https://osbront-staging-backend.onrender.com?x=1',
        'https://',
      ]) {
        expect(
          () => ApiConfig.resolve(bad, staging: false),
          throwsStateError,
          reason: bad,
        );
      }
    });

    test('a staging build never quietly talks to production', () {
      expect(() => ApiConfig.resolve('', staging: true), throwsStateError);
      expect(
        () => ApiConfig.resolve(ApiConfig.productionBaseUrl, staging: true),
        throwsStateError,
      );
    });
  });

  group('StagingBadge', () {
    Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('shows on staging builds', (tester) async {
      await tester.pumpWidget(host(const StagingBadge(visible: true)));
      expect(find.text('Staging'), findsOneWidget);
    });

    testWidgets('is hidden by default (production builds)', (tester) async {
      await tester.pumpWidget(host(const StagingBadge()));
      expect(find.text('Staging'), findsNothing);
    });
  });
}
