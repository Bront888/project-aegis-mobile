import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';

Widget _host(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(disableAnimations: disableAnimations),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  testWidgets('SkeletonList shows placeholder rows and no spinner', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const SkeletonList(itemCount: 3)));

    expect(find.byType(SkeletonListRow), findsNWidgets(3));
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('presets build without layout errors', (tester) async {
    for (final preset in <Widget>[
      const SkeletonDetail(),
      const SkeletonHome(),
      const SingleChildScrollView(child: SkeletonRows(count: 2)),
    ]) {
      await tester.pumpWidget(_host(preset));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('is announced as loading to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_host(const SkeletonList(itemCount: 2)));

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('stops animating when reduce motion is on', (tester) async {
    await tester.pumpWidget(
      _host(const SkeletonList(itemCount: 2), disableAnimations: true),
    );
    // With no running animation, the tree settles instead of timing out.
    await tester.pumpAndSettle();
    expect(find.byType(SkeletonListRow), findsNWidgets(2));
  });
}
