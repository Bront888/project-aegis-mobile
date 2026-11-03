/// A pharmacy's Paystack payout destination, as the server returns it: masked,
/// with the account number reduced to its last four digits.
class PayoutAccount {
  const PayoutAccount({
    required this.bankName,
    required this.accountName,
    required this.accountLast4,
    required this.accountHolder,
    required this.settlementSchedule,
    required this.status,
  });

  factory PayoutAccount.fromJson(Map<String, dynamic> json) => PayoutAccount(
    bankName: json['bank_name'] as String? ?? '',
    accountName: json['account_name'] as String? ?? '',
    accountLast4: json['account_last4'] as String? ?? '',
    accountHolder: json['account_holder'] as String? ?? 'business',
    settlementSchedule: json['settlement_schedule'] as String? ?? 'auto',
    // Unknown counts as waiting for approval, which is the safe reading.
    status: json['status'] as String? ?? 'pending_approval',
  );

  final String bankName;
  final String accountName;

  /// The last four digits only. The full number is never returned or stored.
  final String accountLast4;

  /// `business` or `personal`.
  final String accountHolder;

  /// `auto`, `weekly` or `monthly`.
  final String settlementSchedule;

  /// `active` or `pending_approval`.
  final String status;

  bool get isActive => status == 'active';

  String get maskedNumber => '•••• •••• $accountLast4';
}

class Bank {
  const Bank({required this.code, required this.name});

  factory Bank.fromJson(Map<String, dynamic> json) =>
      Bank(code: json['code'] as String, name: json['name'] as String);

  final String code;
  final String name;
}
