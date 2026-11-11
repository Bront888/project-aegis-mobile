import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/update/app_update.dart';

class _Source implements MinVersionSource {
  _Source(this.min);
  final String? min;
  @override
  Future<String?> minimumFor(String platform) async => min;
}

Future<void> _pump(WidgetTester t, String? min, String current) async {
  await t.pumpWidget(
    MaterialApp(
      home: UpdateGate(
        source: _Source(min),
        currentVersion: () async => current,
        platform: 'android',
        storeUrl: Uri.parse('https://play.google.com/store/apps/details?id=x'),
        child: const Text('App'),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('compares versions', () {
    expect(isOlder('1.0.0', '1.0.1'), isTrue);
    expect(isOlder('1.2.0+7', '1.10.0'), isTrue);
    expect(isOlder('2.0', '1.9.9'), isFalse);
    expect(isOlder('1.0.0', '1.0.0'), isFalse);
  });

  testWidgets('an old version must update', (t) async {
    await _pump(t, '1.1.0', '1.0.0');
    expect(find.text('Update to continue'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('App'), findsNothing);
  });

  testWidgets('a current version goes straight in', (t) async {
    await _pump(t, '1.0.0', '1.0.0');
    expect(find.text('App'), findsOneWidget);
  });

  testWidgets('no minimum known: never blocks', (t) async {
    await _pump(t, null, '0.0.1');
    expect(find.text('App'), findsOneWidget);
  });
}
