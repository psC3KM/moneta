import 'package:flutter_test/flutter_test.dart';
import 'package:moneta/services/backup/backup_validator.dart';

void main() {
  Map<String, dynamic> createValidBackup() {
    return {
      'format': 'moneta_backup',
      'schemaVersion': 2,
      'exportedAt': '2026-12-27T12:00:00.000',
      'appSettings': {'themeMode': 'system', 'selectedAppIcon': '07'},
      'accounts': [
        {
          'id': 'account-1',
          'name': 'Основной счёт',
          'type': 'card',
          'currencyCode': 'RUB',
          'initialBalanceMinor': 100000,
          'includeInTotal': true,
          'createdAt': '2026-12-27T12:00:00.000',
          'isArchived': false,
          'archivedAt': null,
          'activeSortOrder': 0,
          'archivedSortOrder': 0,
        },
      ],
      'categories': [
        {
          'id': 'category-1',
          'name': 'Продукты',
          'type': 'expense',
          'iconCode': 'shopping_cart',
          'colorValue': 4294967295,
          'isArchived': false,
          'createdAt': '2026-12-27T12:00:00.000',
          'updatedAt': '2026-12-27T12:00:00.000',
        },
      ],
      'transactions': [
        {
          'id': 'transaction-1',
          'type': 'expense',
          'accountId': 'account-1',
          'sourceAccountId': null,
          'destinationAccountId': null,
          'categoryId': 'category-1',
          'amountMinor': 15000,
          'destinationAmountMinor': null,
          'feeAmountMinor': 0,
          'occurredAt': '2026-12-27T12:00:00.000',
          'comment': 'Покупка',
          'createdAt': '2026-12-27T12:00:00.000',
          'updatedAt': '2026-12-27T12:00:00.000',
        },
      ],
    };
  }

  Map<String, dynamic> createLegacyBackup() {
    final backup = createValidBackup();

    backup['schemaVersion'] = 1;

    final settings = backup['appSettings'] as Map<String, dynamic>;
    settings.remove('selectedAppIcon');

    final accounts = backup['accounts'] as List<dynamic>;

    for (final raw in accounts) {
      final account = raw as Map<String, dynamic>;
      account.remove('activeSortOrder');
      account.remove('archivedSortOrder');
    }

    return backup;
  }

  Map<String, dynamic> createAdjustment({required int amountMinor}) {
    return {
      'id': 'adjustment-1',
      'type': 'adjustment',
      'accountId': 'account-1',
      'sourceAccountId': null,
      'destinationAccountId': null,
      'categoryId': null,
      'amountMinor': amountMinor,
      'destinationAmountMinor': null,
      'feeAmountMinor': 0,
      'occurredAt': '2026-12-28T12:00:00.000',
      'comment': null,
      'createdAt': '2026-12-28T12:00:00.000',
      'updatedAt': '2026-12-28T12:00:00.000',
    };
  }

  test('accepts a valid version 2 backup', () {
    expect(
      () => BackupValidator.validate(createValidBackup()),
      returnsNormally,
    );
  });

  test('accepts a legacy version 1 backup', () {
    expect(
      () => BackupValidator.validate(createLegacyBackup()),
      returnsNormally,
    );
  });

  test('rejects an unsupported schema version', () {
    final backup = createValidBackup()..['schemaVersion'] = 99;

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects an unknown application icon', () {
    final backup = createValidBackup();
    final settings = backup['appSettings'] as Map<String, dynamic>;

    settings['selectedAppIcon'] = '99';

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects a negative account sort order', () {
    final backup = createValidBackup();
    final accounts = backup['accounts'] as List<dynamic>;
    final account = accounts.first as Map<String, dynamic>;

    account['activeSortOrder'] = -1;

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects duplicate active account sort orders', () {
    final backup = createValidBackup();
    final accounts = backup['accounts'] as List<dynamic>;

    final secondAccount = Map<String, dynamic>.from(
      accounts.first as Map<String, dynamic>,
    );

    secondAccount
      ..['id'] = 'account-2'
      ..['name'] = 'Второй счёт';

    accounts.add(secondAccount);

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects a transaction with an unknown account', () {
    final backup = createValidBackup();
    final transactions = backup['transactions'] as List<dynamic>;
    final transaction = transactions.first as Map<String, dynamic>;

    transaction['accountId'] = 'missing-account';

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects a category with a mismatched transaction type', () {
    final backup = createValidBackup();
    final categories = backup['categories'] as List<dynamic>;
    final category = categories.first as Map<String, dynamic>;

    category['type'] = 'income';

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects duplicate account IDs', () {
    final backup = createValidBackup();
    final accounts = backup['accounts'] as List<dynamic>;

    accounts.add(Map<String, dynamic>.from(accounts.first as Map));

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects a transfer to the same account', () {
    final backup = createValidBackup();
    final transactions = backup['transactions'] as List<dynamic>;
    final transaction = transactions.first as Map<String, dynamic>;

    transaction
      ..['type'] = 'transfer'
      ..['accountId'] = null
      ..['categoryId'] = null
      ..['sourceAccountId'] = 'account-1'
      ..['destinationAccountId'] = 'account-1'
      ..['destinationAmountMinor'] = 15000;

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('accepts a positive balance adjustment', () {
    final backup = createValidBackup();
    final transactions = backup['transactions'] as List<dynamic>;

    transactions.add(createAdjustment(amountMinor: 1240000));

    expect(() => BackupValidator.validate(backup), returnsNormally);
  });

  test('accepts a negative balance adjustment', () {
    final backup = createValidBackup();
    final transactions = backup['transactions'] as List<dynamic>;

    transactions.add(createAdjustment(amountMinor: -40000));

    expect(() => BackupValidator.validate(backup), returnsNormally);
  });

  test('rejects a zero balance adjustment', () {
    final backup = createValidBackup();
    final transactions = backup['transactions'] as List<dynamic>;

    transactions.add(createAdjustment(amountMinor: 0));

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });

  test('rejects an adjustment with a category', () {
    final backup = createValidBackup();
    final transactions = backup['transactions'] as List<dynamic>;
    final adjustment = createAdjustment(amountMinor: 10000);

    adjustment['categoryId'] = 'category-1';
    transactions.add(adjustment);

    expect(() => BackupValidator.validate(backup), throwsFormatException);
  });
}
