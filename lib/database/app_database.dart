import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/accounts.dart';
import 'tables/categories.dart';
import 'tables/transactions.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Categories, Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'moneta'));

  // Используется для тестирования с временной базой данных.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      // Здесь будут находиться будущие миграции.
      // При изменении структуры базы увеличиваем schemaVersion.
    },
    beforeOpen: (details) async {
      // Включаем контроль внешних ключей SQLite.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
