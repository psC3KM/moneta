import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'package:moneta/core/enums/account_type.dart';
import 'package:moneta/core/enums/category_type.dart';
import 'package:moneta/database/app_database.dart';
import 'package:moneta/features/accounts/repositories/accounts_repository.dart';
import 'package:moneta/features/categories/repositories/categories_repository.dart';
import 'package:moneta/features/transactions/repositories/transactions_repository.dart';

void main() {
  late AppDatabase database;
  late AccountsRepository accountsRepository;
  late CategoriesRepository categoriesRepository;
  late TransactionsRepository transactionsRepository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());

    accountsRepository = AccountsRepository(database);
    categoriesRepository = CategoriesRepository(database);
    transactionsRepository = TransactionsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> createAccount({
    required String name,
    String currencyCode = 'RUB',
    int initialBalanceMinor = 10000,
  }) {
    return accountsRepository.createAccount(
      name: name,
      type: AccountType.card,
      currencyCode: currencyCode,
      initialBalanceMinor: initialBalanceMinor,
    );
  }

  Future<String> createCategory({
    required String name,
    required CategoryType type,
  }) {
    return categoriesRepository.createCategory(
      name: name,
      type: type,
      iconCode: 'test',
      colorValue: 0xFF00AA00,
    );
  }

  test('Expense is saved and decreases balance', () async {
    final accountId = await createAccount(name: 'Main account');

    final categoryId = await createCategory(
      name: 'Food',
      type: CategoryType.expense,
    );

    final transactionId = await transactionsRepository.createExpense(
      accountId: accountId,
      categoryId: categoryId,
      amountMinor: 2500,
      occurredAt: DateTime(2026, 12, 27),
      comment: 'Lunch',
    );

    final balance = await accountsRepository.calculateBalance(accountId);

    final history = await transactionsRepository.getTransactionsForAccount(
      accountId,
    );

    expect(transactionId, isNotEmpty);
    expect(balance, 7500);
    expect(history.length, 1);
    expect(history.first.amountMinor, 2500);
    expect(history.first.comment, 'Lunch');
  });

  test('Income is saved and increases balance', () async {
    final accountId = await createAccount(name: 'Main account');

    final categoryId = await createCategory(
      name: 'Salary',
      type: CategoryType.income,
    );

    await transactionsRepository.createIncome(
      accountId: accountId,
      categoryId: categoryId,
      amountMinor: 5000,
      occurredAt: DateTime(2026, 12, 27),
    );

    final balance = await accountsRepository.calculateBalance(accountId);

    expect(balance, 15000);
  });

  test('Transfer changes both account balances correctly', () async {
    final sourceId = await createAccount(
      name: 'Source',
      initialBalanceMinor: 10000,
    );

    final destinationId = await createAccount(
      name: 'Destination',
      initialBalanceMinor: 2000,
    );

    await transactionsRepository.createTransfer(
      sourceAccountId: sourceId,
      destinationAccountId: destinationId,
      amountMinor: 3000,
      destinationAmountMinor: 3000,
      occurredAt: DateTime(2026, 12, 27),
    );

    final sourceBalance = await accountsRepository.calculateBalance(sourceId);

    final destinationBalance = await accountsRepository.calculateBalance(
      destinationId,
    );

    expect(sourceBalance, 7000);
    expect(destinationBalance, 5000);
  });

  test('Transfer fee is deducted from source account', () async {
    final sourceId = await createAccount(
      name: 'Source',
      initialBalanceMinor: 10000,
    );

    final destinationId = await createAccount(
      name: 'Destination',
      initialBalanceMinor: 2000,
    );

    await transactionsRepository.createTransfer(
      sourceAccountId: sourceId,
      destinationAccountId: destinationId,
      amountMinor: 3000,
      destinationAmountMinor: 3000,
      feeAmountMinor: 100,
      occurredAt: DateTime(2026, 12, 27),
    );

    final sourceBalance = await accountsRepository.calculateBalance(sourceId);

    final destinationBalance = await accountsRepository.calculateBalance(
      destinationId,
    );

    expect(sourceBalance, 6900);
    expect(destinationBalance, 5000);
  });

  test('Transfer between different currencies uses separate amounts', () async {
    final rubAccountId = await createAccount(
      name: 'Ruble account',
      currencyCode: 'RUB',
      initialBalanceMinor: 10000,
    );

    final dollarAccountId = await createAccount(
      name: 'Dollar account',
      currencyCode: 'USD',
      initialBalanceMinor: 0,
    );

    await transactionsRepository.createTransfer(
      sourceAccountId: rubAccountId,
      destinationAccountId: dollarAccountId,
      amountMinor: 5000,
      destinationAmountMinor: 1000,
      occurredAt: DateTime(2026, 12, 27),
    );

    final rubBalance = await accountsRepository.calculateBalance(rubAccountId);

    final dollarBalance = await accountsRepository.calculateBalance(
      dollarAccountId,
    );

    expect(rubBalance, 5000);
    expect(dollarBalance, 1000);
  });

  test(
    'Transfer between same currency cannot have different amounts',
    () async {
      final sourceId = await createAccount(name: 'Source');
      final destinationId = await createAccount(name: 'Destination');

      await expectLater(
        transactionsRepository.createTransfer(
          sourceAccountId: sourceId,
          destinationAccountId: destinationId,
          amountMinor: 3000,
          destinationAmountMinor: 2500,
          occurredAt: DateTime(2026, 12, 27),
        ),
        throwsA(isA<ArgumentError>()),
      );
    },
  );

  test('Transfer cannot use the same account twice', () async {
    final accountId = await createAccount(name: 'Main account');

    await expectLater(
      transactionsRepository.createTransfer(
        sourceAccountId: accountId,
        destinationAccountId: accountId,
        amountMinor: 1000,
        destinationAmountMinor: 1000,
        occurredAt: DateTime(2026, 12, 27),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('Transaction cannot use category of another type', () async {
    final accountId = await createAccount(name: 'Main account');

    final incomeCategoryId = await createCategory(
      name: 'Salary',
      type: CategoryType.income,
    );

    await expectLater(
      transactionsRepository.createExpense(
        accountId: accountId,
        categoryId: incomeCategoryId,
        amountMinor: 1000,
        occurredAt: DateTime(2026, 12, 27),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('Transaction amount must be positive', () async {
    final accountId = await createAccount(name: 'Main account');

    final categoryId = await createCategory(
      name: 'Food',
      type: CategoryType.expense,
    );

    await expectLater(
      transactionsRepository.createExpense(
        accountId: accountId,
        categoryId: categoryId,
        amountMinor: 0,
        occurredAt: DateTime(2026, 12, 27),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('Archived account cannot be used for new transactions', () async {
    final accountId = await createAccount(name: 'Main account');

    final categoryId = await createCategory(
      name: 'Food',
      type: CategoryType.expense,
    );

    await accountsRepository.archiveAccount(accountId);

    await expectLater(
      transactionsRepository.createExpense(
        accountId: accountId,
        categoryId: categoryId,
        amountMinor: 1000,
        occurredAt: DateTime(2026, 12, 27),
      ),
      throwsA(isA<StateError>()),
    );
  });

  test('Deleting transfer removes it from both account histories', () async {
    final sourceId = await createAccount(name: 'Source');
    final destinationId = await createAccount(name: 'Destination');

    final transferId = await transactionsRepository.createTransfer(
      sourceAccountId: sourceId,
      destinationAccountId: destinationId,
      amountMinor: 2000,
      destinationAmountMinor: 2000,
      occurredAt: DateTime(2026, 12, 27),
    );

    await transactionsRepository.deleteTransaction(transferId);

    final sourceHistory = await transactionsRepository
        .getTransactionsForAccount(sourceId);

    final destinationHistory = await transactionsRepository
        .getTransactionsForAccount(destinationId);

    expect(sourceHistory, isEmpty);
    expect(destinationHistory, isEmpty);

    expect(await accountsRepository.calculateBalance(sourceId), 10000);

    expect(await accountsRepository.calculateBalance(destinationId), 10000);
  });
}
