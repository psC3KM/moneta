import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moneta/database/app_database.dart';
import 'package:moneta/services/backup/csv_export_service.dart';

void main() {
  late AppDatabase database;
  late CsvExportService service;

  setUp(() async {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    service = CsvExportService(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('exports expenses, income and transfers to CSV', () async {
    final now = DateTime(2026, 12, 27, 12);

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'account-rub',
            name: 'Основной, счёт',
            type: 'card',
            currencyCode: 'RUB',
            initialBalanceMinor: 100000,
            createdAt: now,
          ),
        );

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'account-usd',
            name: 'Долларовый счёт',
            type: 'card',
            currencyCode: 'USD',
            initialBalanceMinor: 0,
            createdAt: now,
          ),
        );

    await database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'category-expense',
            name: 'Продукты',
            type: 'expense',
            iconCode: 'shopping_cart',
            colorValue: 0xFF4CAF50,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'category-income',
            name: 'Зарплата',
            type: 'income',
            iconCode: 'wallet',
            colorValue: 0xFF2196F3,
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'expense-1',
            type: 'expense',
            accountId: const Value('account-rub'),
            categoryId: const Value('category-expense'),
            amountMinor: 15000,
            occurredAt: now,
            comment: const Value('Покупка, с "кавычками"\nВторая строка'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'income-1',
            type: 'income',
            accountId: const Value('account-rub'),
            categoryId: const Value('category-income'),
            amountMinor: 250000,
            occurredAt: now,
            comment: const Value('Зарплата'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'transfer-1',
            type: 'transfer',
            accountId: const Value(null),
            sourceAccountId: const Value('account-rub'),
            destinationAccountId: const Value('account-usd'),
            categoryId: const Value(null),
            amountMinor: 10000,
            destinationAmountMinor: const Value(125),
            feeAmountMinor: const Value(100),
            occurredAt: now,
            comment: const Value('Обмен валюты'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final csv = await service.exportTransactions();

    expect(csv.startsWith('\uFEFF'), isTrue);

    expect(
      csv,
      contains(
        'id,type,date,account,account_currency,source_account,'
        'source_currency,destination_account,destination_currency,'
        'category,amount_minor,destination_amount_minor,'
        'fee_amount_minor,comment',
      ),
    );

    expect(csv, contains('expense-1,expense,'));
    expect(csv, contains('income-1,income,'));
    expect(csv, contains('transfer-1,transfer,'));

    expect(csv, contains('"Основной, счёт"'));
    expect(csv, contains('Долларовый счёт'));
    expect(csv, contains('Продукты'));
    expect(csv, contains('Зарплата'));

    expect(csv, contains('"Покупка, с ""кавычками""\nВторая строка"'));

    expect(csv, contains('RUB'));
    expect(csv, contains('USD'));
    expect(csv, contains('Обмен валюты'));
    expect(csv, contains(',10000,125,100,'));
  });

  test('exports a negative adjustment as a numeric value', () async {
    final now = DateTime(2026, 12, 28, 12);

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
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'adjustment-1',
            type: 'adjustment',
            accountId: const Value('account-1'),
            categoryId: const Value(null),
            amountMinor: -5000,
            feeAmountMinor: const Value(0),
            destinationAmountMinor: const Value(null),
            occurredAt: now,
            createdAt: now,
            updatedAt: now,
          ),
        );

    final csv = await service.exportTransactions();

    expect(csv, contains('adjustment-1,adjustment,'));
    expect(csv, contains(',-5000,,0,'));
    expect(csv, isNot(contains(",'-5000")));
  });

  test('protects formula-like comments in CSV', () async {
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
            id: 'expense-formula',
            type: 'expense',
            accountId: const Value('account-1'),
            categoryId: const Value('category-1'),
            amountMinor: 1000,
            occurredAt: now,
            comment: const Value('=HYPERLINK("https://example.com")'),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final csv = await service.exportTransactions();

    expect(csv, contains('"\'=HYPERLINK(""https://example.com"")"'));
  });
}
