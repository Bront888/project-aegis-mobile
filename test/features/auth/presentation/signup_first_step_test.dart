import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/courier_signup_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/pharmacist_signup_page.dart';

const _uploads = MockDocumentUploadRepository(delay: Duration.zero);

Future<void> _open(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: page));
  await tester.pump();
}

void main() {
  // Regression: a multi-line field on step 1 used the Enter key for new lines
  // with a single-line keyboard, which throws and shows a red error box.
  testWidgets('pharmacist step 1 builds without an error', (tester) async {
    await _open(tester, const PharmacistSignupPage(uploads: _uploads));
    expect(tester.takeException(), isNull);
    expect(find.text('Personal Details'), findsWidgets);
  });

  testWidgets('courier step 1 builds without an error', (tester) async {
    await _open(tester, const CourierSignupPage(uploads: _uploads));
    expect(tester.takeException(), isNull);
  });
}
