import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/contract_repository_impl.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/partner_contract.dart';

DioException _error(int? status, {Object? data, DioExceptionType? type}) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: type ?? DioExceptionType.badResponse,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: options, statusCode: status, data: data),
  );
}

void main() {
  group('PartnerContract', () {
    test('parses the server answer', () {
      final contract = PartnerContract.fromJson({
        'contract_id': 4,
        'version': 2,
        'text': 'Clause 1',
      });
      expect(contract.id, 4);
      expect(contract.version, '2');
      expect(contract.text, 'Clause 1');
      expect(contract.isDraft, isFalse);
    });

    test('rejects an answer with no usable text', () {
      expect(
        () => PartnerContract.fromJson({'contract_id': 4, 'version': 1, 'text': '  '}),
        throwsFormatException,
      );
      expect(
        () => PartnerContract.fromJson({'version': 1, 'text': 'x'}),
        throwsFormatException,
      );
    });

    test('recognises the draft placeholder', () {
      const draft = PartnerContract(
        id: 1,
        version: '0',
        text: '  draft, not for signing. Placeholder',
      );
      expect(draft.isDraft, isTrue);
    });
  });

  group('ContractSignature', () {
    test('reads the time and version, tolerating missing fields', () {
      final signed = ContractSignature.fromJson({
        'signed_at': '2026-11-02T10:00:00Z',
        'version': 3,
      });
      expect(signed.version, '3');
      expect(signed.signedAt, isNotNull);

      final bare = ContractSignature.fromJson({});
      expect(bare.signedAt, isNull);
      expect(bare.version, isNull);
    });
  });

  group('error mapping', () {
    ContractProblem sign(DioException e) =>
        ContractRepositoryImpl.problemFor(e, reading: false);

    test('a wrong name is a name mismatch', () {
      expect(sign(_error(422)), ContractProblem.nameMismatch);
    });

    test('the live 409 wordings map to the right problem', () {
      expect(
        sign(_error(409, data: {'detail': 'This contract version is no longer current'})),
        ContractProblem.contractChanged,
      );
      expect(
        sign(_error(409, data: {'detail': 'This contract is a draft and cannot be signed'})),
        ContractProblem.draft,
      );
      expect(
        sign(_error(409, data: {'detail': 'Application is not pending'})),
        ContractProblem.other,
      );
      expect(sign(_error(403)), ContractProblem.other);
    });

    test('a 409 that is not "already signed" means the contract changed', () {
      expect(
        sign(_error(409, data: {'detail': 'Contract is not active'})),
        ContractProblem.contractChanged,
      );
    });

    test('"already signed" is recognised', () {
      expect(
        ContractRepositoryImpl.isAlreadySigned(
          _error(409, data: {'detail': 'Already signed this version'}),
        ),
        isTrue,
      );
      expect(
        ContractRepositoryImpl.isAlreadySigned(
          _error(409, data: {'detail': 'Contract is not active'}),
        ),
        isFalse,
      );
      expect(
        ContractRepositoryImpl.isAlreadySigned(
          _error(422, data: {'detail': 'already'}),
        ),
        isFalse,
      );
    });

    test('reading a missing contract is "not ready"', () {
      expect(
        ContractRepositoryImpl.problemFor(_error(404), reading: true),
        ContractProblem.notReady,
      );
    });

    test('throttling and network failures', () {
      expect(sign(_error(429)), ContractProblem.rateLimited);
      expect(
        sign(_error(null, type: DioExceptionType.connectionError)),
        ContractProblem.offline,
      );
      expect(sign(_error(500)), ContractProblem.other);
    });
  });
}
