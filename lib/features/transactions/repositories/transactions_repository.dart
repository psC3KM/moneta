import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/enums/category_type.dart';
import '../../../core/enums/transaction_type.dart';
import '../../../database/app_database.dart';

class TransactionsRepository {
  final AppDatabase database;
  final Uuid _uuid = const Uuid();

  TransactionsRepository(this.database);

  Future<String> createExpense({
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    String? comment,
  }) {
    return _createSimpleTransaction(
      type: TransactionType.expense,
      accountId: accountId,
      categoryId: categoryId,
      amountMinor: amountMinor,
      occurredAt: occurredAt,
      comment: comment,
    );
  }

  Future<String> createIncome({
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    String? comment,
  }) {
    return _createSimpleTransaction(
      type: TransactionType.income,
      accountId: accountId,
      categoryId: categoryId,
      amountMinor: amountMinor,
      occurredAt: occurredAt,
      comment: comment,
    );
  }

  Future<String> _createSimpleTransaction({
    required TransactionType type,
    required String accountId,
    required String categoryId,
    required int amountMinor,
    required DateTime occurredAt,
    String? comment,
  }) async {
    if (amountMinor <= 0) {
      throw ArgumentError('Transaction amount must be greater than zero.');
    }

    await _requireActiveAccount(accountId);

    await _requireActiveCategory(
      categoryId,
      type == TransactionType.expense
          ? CategoryType.expense
          : CategoryType.income,
    );

    final id = _uuid.v4();
    final now = DateTime.now();

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            type: type.name,
            accountId: Value(accountId),
            categoryId: Value(categoryId),
            amountMinor: amountMinor,
            occurredAt: occurredAt,
            comment: Value(_normalizeComment(comment)),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  Future<String> createTransfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required int amountMinor,
    required int destinationAmountMinor,
    int feeAmountMinor = 0,
    required DateTime occurredAt,
    String? comment,
  }) async {
    if (sourceAccountId == destinationAccountId) {
      throw ArgumentError('Source and destination accounts must differ.');
    }

    if (amountMinor <= 0 || destinationAmountMinor <= 0) {
      throw ArgumentError('Transfer amounts must be greater than zero.');
    }

    if (feeAmountMinor < 0) {
      throw ArgumentError('Transfer fee cannot be negative.');
    }

    final sourceAccount = await _requireActiveAccount(sourceAccountId);
    final destinationAccount = await _requireActiveAccount(
      destinationAccountId,
    );

    if (sourceAccount.currencyCode == destinationAccount.currencyCode &&
        amountMinor != destinationAmountMinor) {
      throw ArgumentError(
        'Transfer amounts must match when currencies are identical.',
      );
    }

    final id = _uuid.v4();
    final now = DateTime.now();

    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: id,
            type: TransactionType.transfer.name,
            accountId: const Value(null),
            sourceAccountId: Value(sourceAccountId),
            destinationAccountId: Value(destinationAccountId),
            categoryId: const Value(null),
            amountMinor: amountMinor,
            destinationAmountMinor: Value(destinationAmountMinor),
            feeAmountMinor: Value(feeAmountMinor),
            occurredAt: occurredAt,
            comment: Value(_normalizeComment(comment)),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  Future<Account> _requireActiveAccount(String accountId) async {
    final account = await (database.select(
      database.accounts,
    )..where((item) => item.id.equals(accountId))).getSingleOrNull();

    if (account == null) {
      throw StateError('Account not found: $accountId');
    }

    if (account.isArchived) {
      throw StateError('Archived accounts cannot be used.');
    }

    return account;
  }

  Future<Category> _requireActiveCategory(
    String categoryId,
    CategoryType expectedType,
  ) async {
    final category = await (database.select(
      database.categories,
    )..where((item) => item.id.equals(categoryId))).getSingleOrNull();

    if (category == null) {
      throw StateError('Category not found: $categoryId');
    }

    if (category.isArchived) {
      throw StateError('Archived categories cannot be used.');
    }

    if (category.type != expectedType.name) {
      throw ArgumentError('Category type does not match transaction type.');
    }

    return category;
  }

  String? _normalizeComment(String? comment) {
    final normalized = comment?.trim();

    if (normalized == null || normalized.isEmpty) {
      return null;
    }

    return normalized;
  }

  Future<List<Transaction>> getTransactionsForAccount(String accountId) {
    return (database.select(database.transactions)
          ..where(
            (transaction) =>
                transaction.accountId.equals(accountId) |
                transaction.sourceAccountId.equals(accountId) |
                transaction.destinationAccountId.equals(accountId),
          )
          ..orderBy([
            (transaction) => OrderingTerm.desc(transaction.occurredAt),
          ]))
        .get();
  }

  Future<void> deleteTransaction(String id) async {
    final transaction = await (database.select(
      database.transactions,
    )..where((item) => item.id.equals(id))).getSingleOrNull();

    if (transaction == null) {
      throw StateError('Transaction not found: $id');
    }

    await (database.delete(
      database.transactions,
    )..where((item) => item.id.equals(id))).go();
  }
}
