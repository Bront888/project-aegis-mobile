import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/repositories/mock_pharmacist_repositories.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/inventory_item.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/payout_account.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/payout_account_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_inventory_repository.dart';

void main() {
  group('PayoutAccount', () {
    test('keeps only the last four digits and masks the rest', () {
      final account = PayoutAccount.fromJson({
        'bank_name': 'Access Bank',
        'account_name': 'OSBRONT DEMO PHARMACY LTD',
        'account_last4': '4321',
        'account_holder': 'business',
        'settlement_schedule': 'auto',
        'status': 'active',
      });

      expect(account.accountLast4, '4321');
      expect(account.maskedNumber, '•••• •••• 4321');
      expect(account.maskedNumber, isNot(contains('0123')));
      expect(account.isActive, isTrue);
    });

    test('an unknown status is treated as waiting for approval', () {
      final account = PayoutAccount.fromJson({'bank_name': 'Zenith Bank'});
      expect(account.status, 'pending_approval');
      expect(account.isActive, isFalse);
    });
  });

  group('MockPayoutAccountRepository', () {
    final repository = MockPayoutAccountRepository(delay: Duration.zero);

    test('refuses an account number that is not ten digits', () {
      expect(
        () => repository.resolve(bankCode: '044', accountNumber: '123'),
        throwsA(isA<PayoutRejected>()),
      );
    });

    test('the first account is active and later changes wait for approval', () async {
      final repository = MockPayoutAccountRepository(delay: Duration.zero);

      final first = await repository.save(
        bankCode: '044',
        accountNumber: '0123456789',
        accountHolder: 'business',
        settlementSchedule: 'auto',
      );
      expect(first.isActive, isTrue);
      expect(first.accountLast4, '6789');

      final second = await repository.save(
        bankCode: '058',
        accountNumber: '9876543210',
        accountHolder: 'business',
        settlementSchedule: 'weekly',
      );
      expect(second.isActive, isFalse);
      expect(second.status, 'pending_approval');
    });

    test('a saved account never carries the full number', () async {
      final repository = MockPayoutAccountRepository(delay: Duration.zero);
      final saved = await repository.save(
        bankCode: '044',
        accountNumber: '0123456789',
        accountHolder: 'business',
        settlementSchedule: 'auto',
      );

      expect(saved.accountLast4.length, 4);
      expect(saved.maskedNumber.contains('0123456789'), isFalse);
    });
  });

  group('MockPharmacistInventoryRepository', () {
    test('refuses a price of zero or less', () {
      final repository = MockPharmacistInventoryRepository(delay: Duration.zero);
      expect(
        () => repository.save(
          medicineId: 1,
          priceKobo: 0,
          stockQuantity: 5,
          isAvailable: true,
        ),
        throwsA(isA<InventoryRejected>()),
      );
    });

    test('saving keeps the medicine name and returns the new values', () async {
      final repository = MockPharmacistInventoryRepository(delay: Duration.zero);
      final before = await repository.list();
      final item = before.firstWhere((i) => i.medicineId == 1);

      final saved = await repository.save(
        medicineId: 1,
        priceKobo: 150000,
        stockQuantity: 12,
        isAvailable: false,
      );

      expect(saved.name, item.name);
      expect(saved.priceKobo, 150000);
      expect(saved.stockQuantity, 12);
      expect(saved.isAvailable, isFalse);
    });

    test('an item with no stock reports itself as out of stock', () {
      const item = InventoryItem(
        medicineId: 9,
        name: 'Test',
        priceKobo: 1000,
        stockQuantity: 0,
        isAvailable: false,
      );
      expect(item.isOutOfStock, isTrue);
    });
  });
}
