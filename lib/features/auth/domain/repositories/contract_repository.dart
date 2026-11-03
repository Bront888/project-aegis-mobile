import '../entities/partner_contract.dart';

abstract class ContractRepository {
  /// The active contract for [role] (`pharmacist` or `courier`).
  /// Throws [ContractException].
  Future<PartnerContract> getCurrent(String role);

  /// Records the signature for the signed-in account. Only the typed name and
  /// the agreement are sent; the server decides everything else.
  /// Throws [ContractException].
  Future<ContractSignature> sign({
    required int contractId,
    required String signedName,
  });
}
