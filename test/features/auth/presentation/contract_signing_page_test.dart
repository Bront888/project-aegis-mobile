import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/partner_contract.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/contract_repository.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/contract_signing_page.dart';

const _user = AuthenticatedUser(
  id: 7,
  fullName: 'Ada Obi',
  email: 'ada@example.com',
  phoneNumber: '08000000000',
  role: UserRole.pharmacist,
  accessToken: 'token',
  tokenType: 'bearer',
);

class _FakeContracts implements ContractRepository {
  _FakeContracts({this.text, this.signFailure});

  final String? text;
  ContractException? signFailure;
  final signed = <({int id, String name})>[];
  String? requestedRole;

  @override
  Future<PartnerContract> getCurrent(String role) async {
    requestedRole = role;
    return PartnerContract(
      id: 9,
      version: '2',
      text: text ?? List.generate(60, (i) => 'Clause $i of the contract.').join('\n\n'),
    );
  }

  @override
  Future<ContractSignature> sign({
    required int contractId,
    required String signedName,
  }) async {
    final failure = signFailure;
    if (failure != null) {
      signFailure = null;
      throw failure;
    }
    signed.add((id: contractId, name: signedName));
    return const ContractSignature();
  }
}

Widget _host(
  _FakeContracts repository, {
  VoidCallback? onSigned,
  bool allowDraft = false,
}) =>
    MaterialApp(
      home: ContractSigningPage(
        user: _user,
        repository: repository,
        onSigned: onSigned ?? () {},
        onLogout: () {},
        allowDraft: allowDraft,
      ),
    );

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder get _signButton => find.widgetWithText(FilledButton, 'Sign contract');

bool _enabled(WidgetTester tester) =>
    tester.widget<FilledButton>(_signButton).onPressed != null;

Future<void> _readToEnd(WidgetTester tester) async {
  await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -20000));
  await tester.pump();
}

Future<void> _fillAndAgree(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextField), name);
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pump();
}

void main() {
  testWidgets('Sign stays disabled until the text is read, named and agreed',
      (tester) async {
    _tall(tester);
    final repository = _FakeContracts();
    await tester.pumpWidget(_host(repository, allowDraft: true));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Read to the end to continue.'), findsOneWidget);
    expect(_enabled(tester), isFalse);

    await _readToEnd(tester);
    expect(find.text('Thank you. You can sign below.'), findsOneWidget);
    expect(_enabled(tester), isFalse);

    await _fillAndAgree(tester, 'Ada Obi');
    expect(_enabled(tester), isTrue);
    expect(repository.requestedRole, 'pharmacist');
  });

  testWidgets('signing sends the contract that was shown and calls onSigned',
      (tester) async {
    _tall(tester);
    final repository = _FakeContracts();
    var signedCalls = 0;
    await tester.pumpWidget(
      _host(repository, onSigned: () => signedCalls++, allowDraft: true),
    );
    await tester.pump(const Duration(seconds: 1));
    await _readToEnd(tester);
    await _fillAndAgree(tester, '  Ada Obi ');

    await tester.tap(_signButton);
    await tester.pump();
    await tester.pump();

    expect(repository.signed, hasLength(1));
    expect(repository.signed.single.id, 9);
    expect(signedCalls, 1);
  });

  testWidgets('a name mismatch shows a plain message and keeps the form',
      (tester) async {
    _tall(tester);
    final repository = _FakeContracts(
      signFailure: const ContractException(ContractProblem.nameMismatch),
    );
    var signedCalls = 0;
    await tester.pumpWidget(
      _host(repository, onSigned: () => signedCalls++, allowDraft: true),
    );
    await tester.pump(const Duration(seconds: 1));
    await _readToEnd(tester);
    await _fillAndAgree(tester, 'Someone Else');

    await tester.tap(_signButton);
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('doesn’t match the name on your account'), findsOneWidget);
    expect(signedCalls, 0);
    expect(_enabled(tester), isTrue);
  });

  testWidgets('a draft contract cannot be signed in a production build',
      (tester) async {
    _tall(tester);
    final repository = _FakeContracts(
      text: '${PartnerContract.draftMarker}. Placeholder.',
    );
    await tester.pumpWidget(_host(repository));
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('This is a draft and cannot be signed yet'), findsOneWidget);
    await _fillAndAgree(tester, 'Ada Obi');
    expect(_enabled(tester), isFalse);
    expect(repository.signed, isEmpty);
  });

  testWidgets('a draft can be signed on a staging build', (tester) async {
    _tall(tester);
    final repository = _FakeContracts(
      text: '${PartnerContract.draftMarker}. Placeholder.',
    );
    await tester.pumpWidget(_host(repository, allowDraft: true));
    await tester.pump(const Duration(seconds: 1));

    // Short text needs no scrolling, so it counts as read. That check runs
    // after the first frame with the text and rebuilds on the next one.
    await tester.pump();
    expect(find.text('Thank you. You can sign below.'), findsOneWidget);
    await _fillAndAgree(tester, 'Ada Obi');
    expect(_enabled(tester), isTrue);
  });
}
