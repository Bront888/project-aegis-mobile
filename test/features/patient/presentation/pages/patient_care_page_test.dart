import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/patient/domain/entities/patient_care_update.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_care_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_care_page.dart';

void main() {
  testWidgets('renders patient care empty state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientCarePage(repository: _FakeCareRepository()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Care & follow-up'), findsOneWidget);
    expect(find.text('Your care journey'), findsOneWidget);
    expect(
      find.text('Care plans, follow-ups, and health updates will appear here.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Refresh care updates'), findsOneWidget);
  });

  testWidgets('renders care updates from the repository', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientCarePage(
          repository: _FakeCareRepository(
            updates: const [
              PatientCareUpdate(
                id: 1,
                title: 'Follow-up',
                message: 'Your pharmacist shared a follow-up note.',
                createdAt: DateTime(2026, 1, 2),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Follow-up'), findsOneWidget);
    expect(
      find.text('Your pharmacist shared a follow-up note.'),
      findsOneWidget,
    );
  });
}

class _FakeCareRepository implements PatientCareRepository {
  _FakeCareRepository({this.updates = const []});

  final List<PatientCareUpdate> updates;

  @override
  Future<List<PatientCareUpdate>> getUpdates() async => updates;
}
