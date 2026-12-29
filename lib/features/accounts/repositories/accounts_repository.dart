import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/enums/account_type.dart';
import '../../../database/app_database.dart';

class AccountWithBalance {
  final Account account;
  final int balanceMinor;

  const AccountWithBalance({required this.account, required this.balanceMinor});
}

class AccountsRepository {
  final AppDatabase database;
  final Uuid _uuid = const Uuid();

  AccountsRepository(this.database);

  Future<String> createAccount({
    required String name,
    required AccountType type,
    required String currencyCode,
    required int initialBalanceMinor,
    bool includeInTotal = true,
  }) async {
    final normalizedName = name.trim();
    final normalizedCurrency = currencyCode.trim().toUpperCase();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Account name cannot be empty.');
    }

    if (!RegExp(r'^[A-Z]{3}$').hasMatch(normalizedCurrency)) {
      throw ArgumentError('Invalid currency code.');
    }

    final id = _uuid.v4();

    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            name: normalizedName,
            type: type.name,
            currencyCode: normalizedCurrency,
            initialBalanceMinor: initialBalanceMinor,
            includeInTotal: Value(includeInTotal),
            createdAt: DateTime.now(),
          ),
        );

    return id;
  }

  Future<List<AccountWithBalance>> getActiveAccounts() async {
    final accounts =
        await (database.select(database.accounts)
              ..where((account) => account.isArchived.equals(false))
              ..orderBy([(account) => OrderingTerm.asc(account.name)]))
            .get();

    final result = <AccountWithBalance>[];

    for (final account in accounts) {
      result.add(
        AccountWithBalance(
          account: account,
          balanceMinor: await calculateBalance(account.id),
        ),
      );
    }

    return result;
  }

  Future<List<AccountWithBalance>> getArchivedAccounts() async {
    final accounts =
        await (database.select(database.accounts)
              ..where((account) => account.isArchived.equals(true))
              ..orderBy([(account) => OrderingTerm.asc(account.name)]))
            .get();

    final result = <AccountWithBalance>[];

    for (final account in accounts) {
      result.add(
        AccountWithBalance(
          account: account,
          balanceMinor: await calculateBalance(account.id),
        ),
      );
    }

    return result;
  }

  Future<Account?> getAccountById(String id) {
    return (database.select(
      database.accounts,
    )..where((account) => account.id.equals(id))).getSingleOrNull();
  }

  /// Returns true if the account is referenced by at least one transaction.
  ///
  /// Checks regular transactions, outgoing transfers, incoming transfers,
  /// and balance adjustments.
  Future<bool> hasTransactions(String accountId) async {
    final transactions =
        await (database.select(database.transactions)..where(
              (transaction) =>
                  transaction.accountId.equals(accountId) |
                  transaction.sourceAccountId.equals(accountId) |
                  transaction.destinationAccountId.equals(accountId),
            ))
            .get();

    return transactions.isNotEmpty;
  }

  /// Deletes an account only if it has no associated transactions.
  ///
  /// The check and deletion are performed in one database transaction.
  /// Accounts with transaction history must be archived instead.
  Future<void> deleteAccount(String id) async {
    await database.transaction(() async {
      final account = await getAccountById(id);

      if (account == null) {
        throw StateError('Account not found: $id');
      }

      final hasRelatedTransactions = await hasTransactions(id);

      if (hasRelatedTransactions) {
        throw StateError(
          'Cannot delete an account that has transactions. '
          'Archive it instead.',
        );
      }

      await (database.delete(
        database.accounts,
      )..where((account) => account.id.equals(id))).go();
    });
  }

  Future<int> calculateBalance(String accountId) async {
    final account = await getAccountById(accountId);

    if (account == null) {
      throw StateError('Account not found: $accountId');
    }

    final transactions =
        await (database.select(database.transactions)..where(
              (transaction) =>
                  transaction.accountId.equals(accountId) |
                  transaction.sourceAccountId.equals(accountId) |
                  transaction.destinationAccountId.equals(accountId),
            ))
            .get();

    var balance = account.initialBalanceMinor;

    for (final transaction in transactions) {
      if (transaction.accountId == accountId) {
        switch (transaction.type) {
          case 'income':
            balance += transaction.amountMinor;
          case 'expense':
            balance -= transaction.amountMinor;
          case 'adjustment':
            balance += transaction.amountMinor;
        }
      }

      if (transaction.sourceAccountId == accountId) {
        balance -= transaction.amountMinor;
        balance -= transaction.feeAmountMinor;
      }

      if (transaction.destinationAccountId == accountId) {
        balance +=
            transaction.destinationAmountMinor ?? transaction.amountMinor;
      }
    }

    return balance;
  }

  Future<Map<String, int>> getTotalBalancesByCurrency() async {
    final accounts = await (database.select(
      database.accounts,
    )..where((account) => account.includeInTotal.equals(true))).get();

    final totals = <String, int>{};

    for (final account in accounts) {
      final balance = await calculateBalance(account.id);

      totals.update(
        account.currencyCode,
        (current) => current + balance,
        ifAbsent: () => balance,
      );
    }

    return totals;
  }

  Future<void> updateAccount({
    required String id,
    required String name,
    required AccountType type,
    required bool includeInTotal,
  }) async {
    final normalizedName = name.trim();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Account name cannot be empty.');
    }

    final account = await getAccountById(id);

    if (account == null) {
      throw StateError('Account not found: $id');
    }

    await (database.update(
      database.accounts,
    )..where((item) => item.id.equals(id))).write(
      AccountsCompanion(
        name: Value(normalizedName),
        type: Value(type.name),
        includeInTotal: Value(includeInTotal),
      ),
    );
  }

  Future<void> archiveAccount(String id) async {
    final account = await getAccountById(id);

    if (account == null) {
      throw StateError('Account not found: $id');
    }

    if (account.isArchived) return;

    await (database.update(
      database.accounts,
    )..where((item) => item.id.equals(id))).write(
      AccountsCompanion(
        isArchived: const Value(true),
        archivedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> unarchiveAccount(String id) async {
    final account = await getAccountById(id);

    if (account == null) {
      throw StateError('Account not found: $id');
    }

    if (!account.isArchived) return;

    await (database.update(
      database.accounts,
    )..where((item) => item.id.equals(id))).write(
      const AccountsCompanion(
        isArchived: Value(false),
        archivedAt: Value(null),
      ),
    );
  }
}
