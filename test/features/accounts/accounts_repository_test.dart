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
    String name = 'Test account',
    String currencyCode = 'RUB',
    int initialBalanceMinor = 10000,
    bool includeInTotal = true,
  }) {
    return accountsRepository.createAccount(
      name: name,
      type: AccountType.card,
      currencyCode: currencyCode,
      initialBalanceMinor: initialBalanceMinor,
      includeInTotal: includeInTotal,
    );
  }

  test('New account has its initial balance', () async {
    final accountId = await createAccount(initialBalanceMinor: 25000);

    final balance = await accountsRepository.calculateBalance(accountId);

    expect(balance, 25000);
  });

  test('Income increases account balance', () async {
    final accountId = await createAccount(initialBalanceMinor: 10000);

    final categoryId = await categoriesRepository.createCategory(
      name: 'Salary',
      type: CategoryType.income,
      iconCode: 'salary',
      colorValue: 0xFF00AA00,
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

  test('Expense decreases account balance', () async {
    final accountId = await createAccount(initialBalanceMinor: 10000);

    final categoryId = await categoriesRepository.createCategory(
      name: 'Food',
      type: CategoryType.expense,
      iconCode: 'food',
      colorValue: 0xFFFF0000,
    );

    await transactionsRepository.createExpense(
      accountId: accountId,
      categoryId: categoryId,
      amountMinor: 3000,
      occurredAt: DateTime(2026, 12, 27),
    );

    final balance = await accountsRepository.calculateBalance(accountId);

    expect(balance, 7000);
  });

  test('Balances are grouped by currency', () async {
    final rubAccountId = await createAccount(
      name: 'Ruble account',
      currencyCode: 'RUB',
      initialBalanceMinor: 10000,
    );

    await createAccount(
      name: 'Second ruble account',
      currencyCode: 'RUB',
      initialBalanceMinor: 5000,
    );

    await createAccount(
      name: 'Dollar account',
      currencyCode: 'USD',
      initialBalanceMinor: 2000,
    );

    final totals = await accountsRepository.getTotalBalancesByCurrency();

    expect(totals['RUB'], 15000);
    expect(totals['USD'], 2000);
    expect(totals.length, 2);

    expect(await accountsRepository.calculateBalance(rubAccountId), 10000);
  });

  test('Accounts excluded from total are not counted', () async {
    await createAccount(name: 'Included account', initialBalanceMinor: 10000);

    await createAccount(
      name: 'Excluded account',
      initialBalanceMinor: 5000,
      includeInTotal: false,
    );

    final totals = await accountsRepository.getTotalBalancesByCurrency();

    expect(totals['RUB'], 10000);
  });

  test('Archived accounts remain included in total balances', () async {
    await createAccount(name: 'Active account', initialBalanceMinor: 10000);

    final archivedAccountId = await createAccount(
      name: 'Archived account',
      initialBalanceMinor: 5000,
    );

    await accountsRepository.archiveAccount(archivedAccountId);

    final totals = await accountsRepository.getTotalBalancesByCurrency();
    final activeAccounts = await accountsRepository.getActiveAccounts();

    expect(totals['RUB'], 15000);
    expect(activeAccounts.length, 1);
    expect(activeAccounts.single.account.name, 'Active account');
  });

  test('Archived account can be restored', () async {
    final accountId = await createAccount();

    await accountsRepository.archiveAccount(accountId);

    var activeAccounts = await accountsRepository.getActiveAccounts();
    var archivedAccounts = await accountsRepository.getArchivedAccounts();

    expect(activeAccounts, isEmpty);
    expect(archivedAccounts.length, 1);

    await accountsRepository.unarchiveAccount(accountId);

    activeAccounts = await accountsRepository.getActiveAccounts();
    archivedAccounts = await accountsRepository.getArchivedAccounts();

    expect(activeAccounts.length, 1);
    expect(archivedAccounts, isEmpty);
  });
}
