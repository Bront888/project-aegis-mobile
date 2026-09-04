import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/app.dart';

void main() {
  testWidgets('OSBRONT app renders', (WidgetTester tester) async {
    await tester.pumpWidget(const AegisApp());
    await tester.pumpAndSettle();

    expect(find.text('OSBRONT'), findsOneWidget);
    expect(find.text('Every Life Within Reach.'), findsOneWidget);
    expect(find.text('Sign in as'), findsOneWidget);
    expect(find.text('Patient'), findsOneWidget);
    expect(find.text('Pharmacist'), findsOneWidget);
    expect(find.text('Courier'), findsOneWidget);
  });
}
