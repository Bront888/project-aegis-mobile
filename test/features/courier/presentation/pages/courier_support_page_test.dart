import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_support_page.dart';

void main() {
  testWidgets('renders courier support options', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CourierSupportPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Courier support'), findsOneWidget);
    expect(find.text('Delivery issue'), findsOneWidget);
    expect(find.text('Verification'), findsOneWidget);
    expect(find.text('Account support'), findsOneWidget);
    expect(find.text('General help'), findsOneWidget);
  });
}
