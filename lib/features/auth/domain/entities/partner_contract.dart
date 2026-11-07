/// The partner contract a pharmacist or courier signs before approval
/// (contract update #4). The text is shown exactly as the server sent it.
class PartnerContract {
  const PartnerContract({
    required this.id,
    required this.version,
    required this.text,
  });

  factory PartnerContract.fromJson(Map<String, dynamic> json) {
    final id = json['contract_id'];
    final text = json['text'];
    if (id is! num || text is! String || text.trim().isEmpty) {
      throw const FormatException('Invalid contract response');
    }
    return PartnerContract(
      id: id.toInt(),
      version: '${json['version'] ?? ''}',
      text: text,
    );
  }

  static const draftMarker = 'DRAFT, NOT FOR SIGNING';

  final int id;
  final String version;
  final String text;

  /// The placeholder used until a lawyer has reviewed the real wording.
  bool get isDraft => text.trimLeft().toUpperCase().startsWith(draftMarker);
}

/// What the server returns after a signature is recorded.
class ContractSignature {
  const ContractSignature({this.signedAt, this.version});

  factory ContractSignature.fromJson(Map<String, dynamic> json) {
    final raw = json['signed_at'];
    return ContractSignature(
      signedAt: raw is String ? DateTime.tryParse(raw)?.toLocal() : null,
      version: json['version'] == null ? null : '${json['version']}',
    );
  }

  final DateTime? signedAt;
  final String? version;
}

enum ContractProblem {
  /// No active contract for this role yet.
  notReady,

  /// The typed name does not match the registered name.
  nameMismatch,

  /// The contract that was shown is no longer the active one.
  contractChanged,

  /// The server still marks this contract version as a draft (production
  /// refuses to let anyone sign it).
  draft,

  rateLimited,
  offline,
  other,
}

class ContractException implements Exception {
  const ContractException(this.problem);

  final ContractProblem problem;

  @override
  String toString() => 'ContractException($problem)';
}
