import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/launch_splash.dart';

void main() {
  testWidgets('shows the name and no slow-start message at first',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LaunchSplash()));
    await tester.pump();

    expect(find.text('Getting things ready'), findsOneWidget);
    expect(find.textContaining('Waking things up'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shows a reassuring message when loading is slow',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LaunchSplash(slowAfter: Duration(seconds: 2)),
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(find.textContaining('Waking things up'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
