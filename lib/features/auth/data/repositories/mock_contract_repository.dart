import '../../domain/entities/partner_contract.dart';
import '../../domain/repositories/contract_repository.dart';

/// Stand-in for demos and tests. Contract update #4 is PLANNED, not live, and
/// the text below is a marked placeholder, not legal wording.
class MockContractRepository implements ContractRepository {
  MockContractRepository({
    this.delay = const Duration(milliseconds: 500),
    this.registeredName = 'Ada Obi',
  });

  final Duration delay;
  final String registeredName;

  static final String _text = [
    '${PartnerContract.draftMarker}.',
    'This is placeholder text so the signing screen can be reviewed. '
        'The real partner contract will be written or reviewed by a lawyer.',
    for (var i = 1; i <= 12; i++)
      'Clause $i. Placeholder clause $i. It has no legal effect.',
  ].join('\n\n');

  @override
  Future<PartnerContract> getCurrent(String role) async {
    await Future<void>.delayed(delay);
    return PartnerContract(id: 1, version: '0-draft', text: _text);
  }

  @override
  Future<ContractSignature> sign({
    required int contractId,
    required String signedName,
  }) async {
    await Future<void>.delayed(delay);
    if (signedName.trim().toLowerCase() != registeredName.toLowerCase()) {
      throw const ContractException(ContractProblem.nameMismatch);
    }
    return ContractSignature(signedAt: DateTime.now(), version: '0-draft');
  }
}
