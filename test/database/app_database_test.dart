import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'package:moneta/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('Database opens successfully', () async {
    final accounts = await database.select(database.accounts).get();
    final categories = await database.select(database.categories).get();
    final transactions = await database.select(database.transactions).get();

    expect(accounts, isEmpty);
    expect(categories, isEmpty);
    expect(transactions, isEmpty);
  });

  test('Database schema version is 2', () {
    expect(database.schemaVersion, 2);
  });

  test('Migrates existing accounts from schema version 1 to 2', () async {
    final legacyExecutor = NativeDatabase.memory(
      setup: (db) {
        db.execute('''
          CREATE TABLE accounts (
            id TEXT NOT NULL,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            currency_code TEXT NOT NULL
              CHECK (length(currency_code) BETWEEN 3 AND 12),
            initial_balance_minor INTEGER NOT NULL,
            include_in_total INTEGER NOT NULL DEFAULT 1
              CHECK (include_in_total IN (0, 1)),
            created_at INTEGER NOT NULL,
            is_archived INTEGER NOT NULL DEFAULT 0
              CHECK (is_archived IN (0, 1)),
            archived_at INTEGER NULL,
            PRIMARY KEY (id)
          )
        ''');

        db.execute('''
          INSERT INTO accounts (
            id,
            name,
            type,
            currency_code,
            initial_balance_minor,
            include_in_total,
            created_at,
            is_archived,
            archived_at
          ) VALUES
            ('active_z', 'Zebra', 'card', 'RUB', 50000, 1, 0, 0, NULL),
            ('active_a', 'Alpha', 'card', 'RUB', 10000, 1, 0, 0, NULL),
            ('archived_c', 'Charlie', 'card', 'RUB', 30000, 1, 0, 1, 1000),
            ('archived_b', 'Bravo', 'card', 'RUB', 20000, 0, 0, 1, 1000)
        ''');

        db.execute('PRAGMA user_version = 1');
      },
    );

    // Закрываем базу, созданную в setUp, прежде чем открыть базу миграции.
    await database.close();

    // Переиспользуем общую переменную, чтобы tearDown закрыл именно её.
    database = AppDatabase.forTesting(legacyExecutor);

    final accounts = await database.select(database.accounts).get();

    expect(accounts, hasLength(4));

    final activeAccounts =
        accounts.where((account) => !account.isArchived).toList()
          ..sort((a, b) => a.activeSortOrder.compareTo(b.activeSortOrder));

    final archivedAccounts =
        accounts.where((account) => account.isArchived).toList()
          ..sort((a, b) => a.archivedSortOrder.compareTo(b.archivedSortOrder));

    expect(activeAccounts.map((account) => account.id).toList(), [
      'active_a',
      'active_z',
    ]);

    expect(activeAccounts.map((account) => account.activeSortOrder).toList(), [
      0,
      1,
    ]);

    expect(archivedAccounts.map((account) => account.id).toList(), [
      'archived_b',
      'archived_c',
    ]);

    expect(
      archivedAccounts.map((account) => account.archivedSortOrder).toList(),
      [0, 1],
    );

    final activeAlpha = activeAccounts.first;
    expect(activeAlpha.initialBalanceMinor, 10000);
    expect(activeAlpha.isArchived, isFalse);
    expect(activeAlpha.includeInTotal, isTrue);

    final archivedBravo = archivedAccounts.first;
    expect(archivedBravo.initialBalanceMinor, 20000);
    expect(archivedBravo.isArchived, isTrue);
    expect(archivedBravo.includeInTotal, isFalse);
    expect(archivedBravo.archivedAt, isNotNull);
  });
}
