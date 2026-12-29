import 'package:drift/drift.dart';

import '../../../core/enums/transaction_type.dart';
import '../../../database/app_database.dart';

class OperationEntry {
  const OperationEntry({
    required this.transaction,
    required this.account,
    required this.category,
  });

  final Transaction transaction;
  final Account account;
  final Category? category;

  String get currencyCode => account.currencyCode;

  String get categoryName => category?.name ?? 'Без категории';

  int get categoryColor => category?.colorValue ?? 0xFF77818C;
}

class OperationsRepository {
  const OperationsRepository(this.database);

  final AppDatabase database;

  Future<List<OperationEntry>> getOperations({
    required TransactionType type,
  }) async {
    if (type != TransactionType.expense && type != TransactionType.income) {
      throw ArgumentError(
        'Only income and expense transactions are shown in statistics.',
      );
    }

    final transactions =
        await (database.select(database.transactions)
              ..where((item) => item.type.equals(type.name))
              ..orderBy([
                (item) => OrderingTerm.desc(item.occurredAt),
                (item) => OrderingTerm.desc(item.createdAt),
              ]))
            .get();

    if (transactions.isEmpty) return [];

    final accounts = await database.select(database.accounts).get();
    final categories = await database.select(database.categories).get();

    final accountsById = {for (final account in accounts) account.id: account};

    final categoriesById = {
      for (final category in categories) category.id: category,
    };

    final result = <OperationEntry>[];

    for (final transaction in transactions) {
      final accountId = transaction.accountId;

      if (accountId == null) continue;

      final account = accountsById[accountId];

      if (account == null) continue;

      result.add(
        OperationEntry(
          transaction: transaction,
          account: account,
          category: transaction.categoryId == null
              ? null
              : categoriesById[transaction.categoryId],
        ),
      );
    }

    return result;
  }
}
