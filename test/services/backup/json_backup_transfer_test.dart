import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moneta/database/app_database.dart';
import 'package:moneta/services/backup/json_backup_service.dart';

void main() {
  late AppDatabase database;
  late JsonBackupService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});

    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = JsonBackupService(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('restores transfers between same and different currencies', () async {
    final now = DateTime(2026, 12, 27, 12);

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'rub-source',
            name: 'Рублёвый счёт отправления',
            type: 'card',
            currencyCode: 'RUB',
            initialBalanceMinor: 100000,
            createdAt: now,
            activeSortOrder: const Value(0),
          ),
        );

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'rub-destination',
            name: 'Рублёвый счёт получения',
            type: 'card',
            currencyCode: 'RUB',
            initialBalanceMinor: 0,
            createdAt: now,
            activeSortOrder: const Value(1),
          ),
        );

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'usd-destination',
            name: 'Долларовый счёт получения',
            type: 'card',
            currencyCode: 'USD',
            initialBalanceMinor: 0,
            createdAt: now,
            activeSortOrder: const Value(2),
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'same-currency-transfer',
            type: 'transfer',
            accountId: const Value(null),
            sourceAccountId: const Value('rub-source'),
            destinationAccountId: const Value('rub-destination'),
            categoryId: const Value(null),
            amountMinor: 25000,
            destinationAmountMinor: const Value(25000),
            feeAmountMinor: const Value(500),
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'different-currency-transfer',
            type: 'transfer',
            accountId: const Value(null),
            sourceAccountId: const Value('rub-source'),
            destinationAccountId: const Value('usd-destination'),
            categoryId: const Value(null),
            amountMinor: 10000,
            destinationAmountMinor: const Value(125),
            feeAmountMinor: const Value(100),
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    final backup = await service.createBackup();

    await database.delete(database.transactions).go();
    await database.delete(database.categories).go();
    await database.delete(database.accounts).go();

    final summary = await service.restoreBackup(backup);

    final restoredTransactions = await database
        .select(database.transactions)
        .get();

    final transfersById = {
      for (final transaction in restoredTransactions)
        transaction.id: transaction,
    };

    expect(summary.accountsCount, 3);
    expect(summary.transactionsCount, 2);

    final sameCurrency = transfersById['same-currency-transfer']!;
    expect(sameCurrency.type, 'transfer');
    expect(sameCurrency.sourceAccountId, 'rub-source');
    expect(sameCurrency.destinationAccountId, 'rub-destination');
    expect(sameCurrency.amountMinor, 25000);
    expect(sameCurrency.destinationAmountMinor, 25000);
    expect(sameCurrency.feeAmountMinor, 500);

    final differentCurrency = transfersById['different-currency-transfer']!;
    expect(differentCurrency.type, 'transfer');
    expect(differentCurrency.sourceAccountId, 'rub-source');
    expect(differentCurrency.destinationAccountId, 'usd-destination');
    expect(differentCurrency.amountMinor, 10000);
    expect(differentCurrency.destinationAmountMinor, 125);
    expect(differentCurrency.feeAmountMinor, 100);
  });
}
