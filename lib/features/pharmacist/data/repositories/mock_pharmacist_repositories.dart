import '../../domain/entities/inventory_item.dart';
import '../../domain/entities/payout_account.dart';
import '../../domain/repositories/payout_account_repository.dart';
import '../../domain/repositories/pharmacist_inventory_repository.dart';

// Stand-ins for contract update #2/#3 endpoints, which are PLANNED, not live.

class MockPharmacistInventoryRepository
    implements PharmacistInventoryRepository {
  MockPharmacistInventoryRepository({
    this.delay = const Duration(milliseconds: 500),
  });

  final Duration delay;

  final Map<int, InventoryItem> _items = {
    1: const InventoryItem(
      medicineId: 1,
      name: 'Paracetamol',
      strength: '500 mg',
      priceKobo: 120000,
      stockQuantity: 80,
      isAvailable: true,
    ),
    3: const InventoryItem(
      medicineId: 3,
      name: 'Ibuprofen',
      strength: '400 mg',
      priceKobo: 190000,
      stockQuantity: 5,
      isAvailable: true,
    ),
    4: const InventoryItem(
      medicineId: 4,
      name: 'Amoxicillin',
      strength: '500 mg',
      priceKobo: 450000,
      stockQuantity: 0,
      isAvailable: false,
    ),
  };

  @override
  Future<List<InventoryItem>> list() async {
    await Future<void>.delayed(delay);
    return _items.values.toList(growable: false);
  }

  @override
  Future<InventoryItem> save({
    required int medicineId,
    required int priceKobo,
    required int stockQuantity,
    required bool isAvailable,
  }) async {
    await Future<void>.delayed(delay);
    if (priceKobo <= 0) {
      throw const InventoryRejected('Set a price above zero.');
    }
    if (stockQuantity < 0) {
      throw const InventoryRejected('Stock cannot be negative.');
    }
    final existing = _items[medicineId];
    final saved = InventoryItem(
      medicineId: medicineId,
      name: existing?.name ?? 'Medicine $medicineId',
      strength: existing?.strength,
      priceKobo: priceKobo,
      stockQuantity: stockQuantity,
      isAvailable: isAvailable,
    );
    _items[medicineId] = saved;
    return saved;
  }

  @override
  Future<void> remove(int medicineId) async {
    await Future<void>.delayed(delay);
    _items.remove(medicineId);
  }
}

class MockPayoutAccountRepository implements PayoutAccountRepository {
  MockPayoutAccountRepository({this.delay = const Duration(milliseconds: 500)});

  final Duration delay;
  PayoutAccount? _account;

  @override
  Future<List<Bank>> banks() async {
    await Future<void>.delayed(delay);
    return const [
      Bank(code: '044', name: 'Access Bank'),
      Bank(code: '058', name: 'Guaranty Trust Bank'),
      Bank(code: '057', name: 'Zenith Bank'),
      Bank(code: '033', name: 'United Bank for Africa'),
      Bank(code: '232', name: 'Sterling Bank'),
      Bank(code: '50211', name: 'Kuda Microfinance Bank'),
    ];
  }

  @override
  Future<String> resolve({
    required String bankCode,
    required String accountNumber,
  }) async {
    await Future<void>.delayed(delay);
    if (accountNumber.length != 10) {
      throw const PayoutRejected('A Nigerian account number has 10 digits.');
    }
    if (accountNumber.startsWith('0000')) {
      throw const PayoutRejected(
        'That account could not be found at this bank.',
      );
    }
    return 'OSBRONT DEMO PHARMACY LTD';
  }

  @override
  Future<PayoutAccount?> current() async {
    await Future<void>.delayed(delay);
    return _account;
  }

  @override
  Future<PayoutAccount> save({
    required String bankCode,
    required String accountNumber,
    required String accountHolder,
    required String settlementSchedule,
  }) async {
    final name = await resolve(
      bankCode: bankCode,
      accountNumber: accountNumber,
    );
    final banksList = await banks();
    final bank = banksList.firstWhere(
      (b) => b.code == bankCode,
      orElse: () => throw const PayoutRejected('Choose your bank.'),
    );
    // The first account is active; any later change waits for an admin.
    final isFirst = _account == null;
    return _account = PayoutAccount(
      bankName: bank.name,
      accountName: name,
      accountLast4: accountNumber.substring(accountNumber.length - 4),
      accountHolder: accountHolder,
      settlementSchedule: settlementSchedule,
      status: isFirst ? 'active' : 'pending_approval',
    );
  }
}
