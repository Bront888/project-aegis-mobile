import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/features/auth/data/repositories/mock_password_recovery_repository.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/password_recovery_repository.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/forgot_password_page.dart';

void main() {
  const repository = MockPasswordRecoveryRepository(delay: Duration.zero);

  Future<void> openPage(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ForgotPasswordPage(repository: repository)),
    );
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    final finder = find.widgetWithText(FilledButton, label);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('asks for a valid email before sending a code', (tester) async {
    await openPage(tester);

    await tapButton(tester, 'Send code');
    expect(find.text('Enter your email address'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'not-an-email');
    await tapButton(tester, 'Send code');
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Check your email'), findsNothing);
  });

  testWidgets('full recovery: code, new password, success', (tester) async {
    await openPage(tester);

    await tester.enterText(find.byType(TextFormField), 'ada@example.com');
    await tapButton(tester, 'Send code');
    expect(find.text('Check your email'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), MockPasswordRecoveryRepository.validCode);
    await tester.enterText(fields.at(1), 'NewPassw0rd!');
    await tester.enterText(fields.at(2), 'NewPassw0rd!');
    await tapButton(tester, 'Reset password');

    expect(find.text('Password updated'), findsOneWidget);
  });

  testWidgets('rejects a wrong code and mismatched passwords', (tester) async {
    await openPage(tester);

    await tester.enterText(find.byType(TextFormField), 'ada@example.com');
    await tapButton(tester, 'Send code');

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '000000');
    await tester.enterText(fields.at(1), 'NewPassw0rd!');
    await tester.enterText(fields.at(2), 'different');
    await tapButton(tester, 'Reset password');
    expect(find.text('Passwords do not match'), findsOneWidget);

    await tester.enterText(fields.at(2), 'NewPassw0rd!');
    await tapButton(tester, 'Reset password');
    expect(find.text('That code is incorrect or has expired.'), findsOneWidget);
    expect(find.text('Password updated'), findsNothing);
  });

  testWidgets('being throttled shows a plain message and stays on the email step',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ForgotPasswordPage(repository: _ThrottledRecovery()),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'ada@example.com');
    await tapButton(tester, 'Send code');

    expect(find.text('Too many attempts. Please try again later.'), findsOneWidget);
    expect(find.text('Check your email'), findsNothing);
  });
}

class _ThrottledRecovery implements PasswordRecoveryRepository {
  const _ThrottledRecovery();

  @override
  Future<void> requestReset({required String email}) =>
      Future<void>.error(const ResetRateLimitedException());

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      Future<void>.error(const ResetRateLimitedException());
}
