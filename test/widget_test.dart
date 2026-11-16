import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/app.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/launch_splash.dart';

void main() {
  testWidgets('OSBRONT app opens on the branded splash', (tester) async {
    await tester.pumpWidget(const AegisApp());
    await tester.pump();

    expect(find.byType(LaunchSplash), findsOneWidget);
    expect(find.text('Getting things ready'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    // Tear down and let the minimum-splash delay run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
