import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moneta/core/enums/account_type.dart';
import 'package:moneta/database/app_database.dart';
import 'package:moneta/features/accounts/repositories/accounts_repository.dart';
import 'package:moneta/features/transactions/repositories/transactions_repository.dart';

void main() {
  late AppDatabase database;
  late AccountsRepository accountsRepository;
  late TransactionsRepository transactionsRepository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());

    accountsRepository = AccountsRepository(database);
    transactionsRepository = TransactionsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> createAccount({int initialBalanceMinor = 260000}) {
    return accountsRepository.createAccount(
      name: 'Основной счёт',
      type: AccountType.card,
      currencyCode: 'RUB',
      initialBalanceMinor: initialBalanceMinor,
    );
  }

  test('Positive adjustment increases account balance', () async {
    final accountId = await createAccount();

    final transactionId = await transactionsRepository.createBalanceAdjustment(
      accountId: accountId,
      amountMinor: 1240000,
      occurredAt: DateTime(2026, 12, 28),
    );

    final balance = await accountsRepository.calculateBalance(accountId);
    final history = await transactionsRepository.getTransactionsForAccount(
      accountId,
    );

    expect(transactionId, isNotEmpty);
    expect(balance, 1500000);
    expect(history.length, 1);
    expect(history.first.type, 'adjustment');
    expect(history.first.amountMinor, 1240000);
    expect(history.first.categoryId, isNull);
  });

  test('Negative adjustment decreases account balance', () async {
    final accountId = await createAccount();

    await transactionsRepository.createBalanceAdjustment(
      accountId: accountId,
      amountMinor: -40000,
      occurredAt: DateTime(2026, 12, 28),
    );

    final balance = await accountsRepository.calculateBalance(accountId);

    expect(balance, 220000);
  });

  test('Multiple adjustments are accumulated', () async {
    final accountId = await createAccount();

    await transactionsRepository.createBalanceAdjustment(
      accountId: accountId,
      amountMinor: 100000,
      occurredAt: DateTime(2026, 12, 28),
    );

    await transactionsRepository.createBalanceAdjustment(
      accountId: accountId,
      amountMinor: -30000,
      occurredAt: DateTime(2026, 12, 28, 12),
    );

    final balance = await accountsRepository.calculateBalance(accountId);

    expect(balance, 330000);
  });

  test('Zero adjustment is rejected', () async {
    final accountId = await createAccount();

    await expectLater(
      transactionsRepository.createBalanceAdjustment(
        accountId: accountId,
        amountMinor: 0,
        occurredAt: DateTime(2026, 12, 28),
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('Adjustment cannot be created for archived account', () async {
    final accountId = await createAccount();

    await accountsRepository.archiveAccount(accountId);

    await expectLater(
      transactionsRepository.createBalanceAdjustment(
        accountId: accountId,
        amountMinor: 10000,
        occurredAt: DateTime(2026, 12, 28),
      ),
      throwsA(isA<StateError>()),
    );
  });
}
