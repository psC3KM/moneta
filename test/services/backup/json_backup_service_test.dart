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

  test('creates and validates a backup of an empty database', () async {
    final content = await service.createBackup();

    final summary = service.validateBackup(content);

    expect(summary.accountsCount, 0);
    expect(summary.categoriesCount, 0);
    expect(summary.transactionsCount, 0);
  });

  test('restores accounts, categories and transactions', () async {
    final now = DateTime(2026, 12, 27, 12);

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'account-1',
            name: 'Основной счёт',
            type: 'card',
            currencyCode: 'RUB',
            initialBalanceMinor: 100000,
            createdAt: now,
          ),
        );

    await database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'category-1',
            name: 'Продукты',
            type: 'expense',
            iconCode: 'shopping_cart',
            colorValue: 0xFF4CAF50,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'transaction-1',
            type: 'expense',
            accountId: const Value('account-1'),
            categoryId: const Value('category-1'),
            amountMinor: 15000,
            occurredAt: now,
            comment: const Value('Покупка'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final content = await service.createBackup();

    await database.delete(database.transactions).go();
    await database.delete(database.categories).go();
    await database.delete(database.accounts).go();

    final summary = await service.restoreBackup(content);

    final accounts = await database.select(database.accounts).get();
    final categories = await database.select(database.categories).get();
    final transactions = await database.select(database.transactions).get();

    expect(summary.accountsCount, 1);
    expect(summary.categoriesCount, 1);
    expect(summary.transactionsCount, 1);

    expect(accounts.single.id, 'account-1');
    expect(accounts.single.initialBalanceMinor, 100000);

    expect(categories.single.id, 'category-1');
    expect(categories.single.name, 'Продукты');

    expect(transactions.single.id, 'transaction-1');
    expect(transactions.single.amountMinor, 15000);
    expect(transactions.single.comment, 'Покупка');
  });

  test('restores a negative balance adjustment', () async {
    final now = DateTime(2026, 12, 28, 12);

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'account-adjustment',
            name: 'Основной счёт',
            type: 'card',
            currencyCode: 'RUB',
            initialBalanceMinor: 100000,
            createdAt: now,
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'adjustment-1',
            type: 'adjustment',
            accountId: const Value('account-adjustment'),
            categoryId: const Value(null),
            amountMinor: -25000,
            destinationAmountMinor: const Value(null),
            feeAmountMinor: const Value(0),
            occurredAt: now,
            comment: const Value('Исправление остатка'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final content = await service.createBackup();

    await database.delete(database.transactions).go();
    await database.delete(database.accounts).go();

    final summary = await service.restoreBackup(content);

    final restored = await database.select(database.transactions).get();
    final restoredAccount = await database
        .select(database.accounts)
        .getSingle();

    expect(summary.transactionsCount, 1);
    expect(restored.single.type, 'adjustment');
    expect(restored.single.amountMinor, -25000);
    expect(restored.single.categoryId, null);
    expect(restored.single.comment, 'Исправление остатка');
    expect(restoredAccount.id, 'account-adjustment');
  });

  test('invalid backup does not modify existing database data', () async {
    final now = DateTime(2026, 12, 27, 12);

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'existing-account',
            name: 'Существующий счёт',
            type: 'card',
            currencyCode: 'RUB',
            initialBalanceMinor: 50000,
            createdAt: now,
          ),
        );

    const invalidBackup = '''
{
  "format": "moneta_backup",
  "schemaVersion": 999,
  "exportedAt": "2026-12-27T12:00:00.000",
  "appSettings": {"themeMode": "system"},
  "accounts": [],
  "categories": [],
  "transactions": []
}
''';

    await expectLater(
      service.restoreBackup(invalidBackup),
      throwsFormatException,
    );

    final accounts = await database.select(database.accounts).get();

    expect(accounts.length, 1);
    expect(accounts.single.id, 'existing-account');
  });
}
