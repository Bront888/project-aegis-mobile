import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/state_views.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_care_update.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_care_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_care_page.dart';

PatientCareUpdate _update(int id, String title) => PatientCareUpdate(
      id: id,
      title: title,
      message: 'Message $id',
      createdAt: DateTime(2026, 1, 2),
    );

class _Care implements PatientCareRepository {
  _Care(this.script);

  final List<List<PatientCareUpdate>?> script;
  int calls = 0;

  @override
  Future<List<PatientCareUpdate>> getUpdates() async {
    final step = script[calls < script.length ? calls : script.length - 1];
    calls++;
    if (step == null) throw Exception('offline');
    return step;
  }
}

Future<void> _open(WidgetTester tester, _Care repository) async {
  await tester.pumpWidget(
    MaterialApp(home: PatientCarePage(repository: repository)),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('a failure is an error with retry, not the empty message',
      (tester) async {
    await _open(tester, _Care([null]));

    expect(find.text('We couldn’t load your care updates'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Your care journey'), findsNothing);
  });

  testWidgets('a new update appears while the page is open', (tester) async {
    await _open(
      tester,
      _Care([
        [_update(1, 'First note')],
        [_update(2, 'Second note'), _update(1, 'First note')],
      ]),
    );
    expect(find.text('Second note'), findsNothing);

    await tester.pump(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Second note'), findsOneWidget);
    expect(find.text('First note'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the updates and shows the banner',
      (tester) async {
    await _open(
      tester,
      _Care([
        [_update(1, 'First note')],
        null,
      ]),
    );

    await tester.pump(const Duration(seconds: 61));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('First note'), findsOneWidget);
    expect(find.byType(StaleBanner), findsOneWidget);
  });
}
