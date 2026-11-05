import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/osbront_action_card.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/press_scale.dart';

Widget _host(Widget child, {bool reduceMotion = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: Center(child: child)),
      ),
    );

double _scale(WidgetTester tester) =>
    tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

void main() {
  testWidgets('shrinks while pressed and returns on release', (tester) async {
    await tester.pumpWidget(_host(const PressScale(child: SizedBox(width: 80, height: 80))));
    expect(_scale(tester), 1);

    final gesture = await tester.startGesture(tester.getCenter(find.byType(PressScale)));
    await tester.pump();
    expect(_scale(tester), 0.97);

    await gesture.up();
    await tester.pump();
    expect(_scale(tester), 1);
  });

  testWidgets('returns to full size when the touch is cancelled', (tester) async {
    await tester.pumpWidget(_host(const PressScale(child: SizedBox(width: 80, height: 80))));

    final gesture = await tester.startGesture(tester.getCenter(find.byType(PressScale)));
    await tester.pump();
    await gesture.cancel();
    await tester.pump();

    expect(_scale(tester), 1);
  });

  testWidgets('does not animate when reduce motion is on', (tester) async {
    await tester.pumpWidget(
      _host(const PressScale(child: SizedBox(width: 80, height: 80)), reduceMotion: true),
    );

    expect(find.byType(AnimatedScale), findsNothing);
  });

  testWidgets('the action card still taps through', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        SizedBox(
          width: 160,
          child: OsbrontActionCard(
            icon: Icons.add,
            title: 'Add',
            onTap: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add'));
    expect(taps, 1);
  });
}
