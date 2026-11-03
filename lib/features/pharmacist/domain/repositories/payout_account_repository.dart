import '../entities/payout_account.dart';

class PayoutRejected implements Exception {
  const PayoutRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Resolving is rate-limited on the server (so it cannot be used to look up
/// strangers' names), so the app resolves only when the pharmacist asks.
abstract class PayoutAccountRepository {
  Future<List<Bank>> banks();

  /// Returns the account holder's name as the bank gives it.
  Future<String> resolve({
    required String bankCode,
    required String accountNumber,
  });

  /// Returns null when no account has been set up yet.
  Future<PayoutAccount?> current();

  /// The server resolves the name again itself, so no name is sent.
  Future<PayoutAccount> save({
    required String bankCode,
    required String accountNumber,
    required String accountHolder,
    required String settlementSchedule,
  });
}
