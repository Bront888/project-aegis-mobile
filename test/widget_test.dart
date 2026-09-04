import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/app.dart';

void main() {
  testWidgets('OSBRONT app renders', (WidgetTester tester) async {
    await tester.pumpWidget(const AegisApp());
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('OSBRONT'), findsNothing);
  });
}
