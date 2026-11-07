import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_phone_verification_repository.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/phone_verification_repository.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/phone_code_page.dart';

class _Spy implements PhoneVerificationRepository {
  int sent = 0;
  bool throttled = false;

  @override
  Future<void> sendCode({
    required String phone,
    required PhoneCodePurpose purpose,
  }) async {
    sent++;
    if (throttled) throw const PhoneRateLimitedException();
  }

  @override
  Future<void> verify({required String phone, required String code}) =>
      const MockPhoneVerificationRepository().verify(phone: phone, code: code);
}

Widget _host(
  PhoneVerificationRepository repo, {
  VoidCallback? onVerified,
  DateTime Function()? clock,
}) =>
    MaterialApp(
      home: PhoneCodePage(
        phone: '+2348031234567',
        repository: repo,
        onVerified: onVerified ?? () {},
        clock: clock ?? DateTime.now,
      ),
    );

void main() {
  testWidgets('shows the number masked, never in full', (tester) async {
    await tester.pumpWidget(_host(_Spy()));

    expect(find.textContaining('567'), findsWidgets);
    expect(find.textContaining('8031234'), findsNothing);
  });

  testWidgets('a short code is rejected before anything is sent', (tester) async {
    var verified = false;
    await tester.pumpWidget(_host(_Spy(), onVerified: () => verified = true));

    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('Verify'));
    await tester.pump();

    expect(find.text('Enter the 6-digit code.'), findsOneWidget);
    expect(verified, isFalse);
  });

  testWidgets('a wrong code shows a plain message', (tester) async {
    await tester.pumpWidget(_host(_Spy()));

    await tester.enterText(find.byType(TextField), '000000');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.textContaining('wrong or has expired'), findsOneWidget);
  });

  testWidgets('the right code calls onVerified and clears the field', (tester) async {
    var verified = false;
    await tester.pumpWidget(_host(_Spy(), onVerified: () => verified = true));

    await tester.enterText(find.byType(TextField), '123456');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(verified, isTrue);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('a new code cannot be asked for right away', (tester) async {
    final spy = _Spy();
    final now = DateTime(2026, 11, 7, 12);
    await tester.pumpWidget(_host(spy, clock: () => now));

    await tester.tap(find.text('Send a new code'));
    await tester.pump();

    expect(spy.sent, 0);
    expect(find.text('Please wait a moment before asking again.'), findsOneWidget);
  });

  testWidgets('after the wait a new code is sent with a neutral message', (tester) async {
    final spy = _Spy();
    var now = DateTime(2026, 11, 7, 12);
    await tester.pumpWidget(_host(spy, clock: () => now));

    now = now.add(const Duration(seconds: 61));
    await tester.tap(find.text('Send a new code'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(spy.sent, 1);
    expect(find.textContaining('If this number can receive texts'), findsOneWidget);
  });
}
