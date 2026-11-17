import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/login_role_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/role_intro_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/signup_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/widgets/signup_navigation.dart';
import 'package:project_aegis_mobile/features/auth/presentation/widgets/signup_progress_indicator.dart';
import 'package:project_aegis_mobile/features/auth/presentation/widgets/signup_step.dart';
import 'package:project_aegis_mobile/features/auth/presentation/widgets/signup_trust_note.dart';
import 'package:project_aegis_mobile/features/guest/presentation/pages/guest_entry_page.dart';
import 'package:project_aegis_mobile/features/guest/presentation/pages/guest_home_page.dart';
import 'package:project_aegis_mobile/features/guest/presentation/widgets/authentication_required_dialog.dart';

Widget _testApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: child,
  );
}

void main() {
  group('Guest entry UX', () {
    testWidgets('shows Get started and Continue as guest only', (tester) async {
      await tester.pumpWidget(_testApp(const GuestEntryPage()));

      expect(find.text('Your healthcare, within reach'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
      expect(find.text('Sign in'), findsNothing);
      expect(find.text('Create an account'), findsNothing);
    });

    testWidgets('Get started opens the role choice', (tester) async {
      await tester.pumpWidget(_testApp(const GuestEntryPage()));
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginRolePage), findsOneWidget);
    });

    testWidgets('continue as guest opens guest home', (tester) async {
      // Tall enough to lay out every home card (the list builds lazily).
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_testApp(const GuestEntryPage()));
      await tester.tap(find.text('Continue as guest'));
      await tester.pumpAndSettle();

      expect(find.byType(GuestHomePage), findsOneWidget);
      expect(find.textContaining(', Guest'), findsOneWidget);
      expect(find.text('Sign up to view pharmacies near you'), findsOneWidget);
      expect(find.text('Quick actions'), findsOneWidget);
      expect(find.text('Upload prescription'), findsOneWidget);
    });
  });

  group('Role selection', () {
    testWidgets('offers patient, pharmacist, and courier sign-in roles', (tester) async {
      await tester.pumpWidget(_testApp(const LoginRolePage()));

      expect(find.text('Continue as'), findsOneWidget);
      expect(find.text('Patient'), findsOneWidget);
      expect(find.text('Pharmacist'), findsOneWidget);
      expect(find.text('Courier'), findsOneWidget);
    });

    testWidgets('selecting patient opens the patient intro, then login',
        (tester) async {
      await tester.pumpWidget(_testApp(const LoginRolePage()));
      await tester.tap(find.text('Patient'));
      await tester.pumpAndSettle();

      expect(find.byType(RoleIntroPage), findsOneWidget);
      expect(find.text('Medicine, delivered to your door'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);

      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Sign in to your Patient account.'), findsOneWidget);
    });
  });

  group('Authentication gate', () {
    testWidgets('explains why authentication is required', (tester) async {
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AuthenticationRequiredDialog.show(
                context,
                onAuthenticated: () {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Create an account to continue'), findsOneWidget);
      expect(find.text('Continue browsing'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
      expect(find.textContaining('keep your order'), findsOneWidget);
    });

    testWidgets('gate sign-in opens patient login and preserves callback', (tester) async {
      var authenticated = false;
      await tester.pumpWidget(
        _testApp(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => AuthenticationRequiredDialog.show(
                context,
                onAuthenticated: () => authenticated = true,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Sign in to your Patient account.'), findsOneWidget);
      expect(authenticated, isFalse);
    });
  });

  group('Signup reusable UX', () {
    testWidgets('progress indicator exposes current step semantics', (tester) async {
      await tester.pumpWidget(
        _testApp(
          const Scaffold(
            body: SignupProgressIndicator(
              currentStep: 1,
              totalSteps: 5,
              currentTitle: 'KYC',
            ),
          ),
        ),
      );

      expect(find.text('Step 2 of 5'), findsOneWidget);
      expect(find.text('KYC'), findsOneWidget);
      final semantics = tester.getSemantics(find.byType(SignupProgressIndicator));
      expect(semantics.label, contains('Step 2 of 5, KYC, current step'));
    });

    testWidgets('step shell renders title, description, and content', (tester) async {
      await tester.pumpWidget(
        _testApp(
          const Scaffold(
            body: SignupStep(
              title: 'Personal Details',
              description: 'Tell us about yourself.',
              child: Text('Step content'),
            ),
          ),
        ),
      );

      expect(find.text('Personal Details'), findsOneWidget);
      expect(find.text('Tell us about yourself.'), findsOneWidget);
      expect(find.text('Step content'), findsOneWidget);
    });

    testWidgets('navigation disables actions while loading', (tester) async {
      await tester.pumpWidget(
        _testApp(
          Scaffold(
            body: SignupNavigation(
              onNext: () {},
              onBack: () {},
              isLoading: true,
            ),
          ),
        ),
      );

      final next = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(next.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('trust note renders sensitive-information explanation', (tester) async {
      await tester.pumpWidget(
        _testApp(
          const Scaffold(
            body: SignupTrustNote(
              text: 'We use these details to verify your identity.',
            ),
          ),
        ),
      );

      expect(find.text('We use these details to verify your identity.'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
    });
  });

  group('Patient signup', () {
    testWidgets('renders patient account creation form', (tester) async {
      await tester.pumpWidget(_testApp(const SignupPage(role: UserRole.patient)));

      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Email address'), findsOneWidget);
      expect(find.text('Phone number'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm password'), findsOneWidget);
    });

    testWidgets('blocks patient submission when required fields are empty', (tester) async {
      await tester.pumpWidget(_testApp(const SignupPage(role: UserRole.patient)));
      final submit = find.text('Create account');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();

      expect(find.text('Enter full name'), findsOneWidget);
      expect(find.text('Enter email address'), findsOneWidget);
      expect(find.text('Enter phone number'), findsOneWidget);
      expect(find.text('Enter password'), findsOneWidget);
    });
  });
}
