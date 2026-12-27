import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/accounts.dart';
import 'tables/categories.dart';
import 'tables/transactions.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Accounts, Categories, Transactions])
class AppDatabase extends _$AppDatabase {
  AppDatabase._shared()
    : _isShared = true,
      super(driftDatabase(name: 'moneta'));

  static AppDatabase? _sharedInstance;

  factory AppDatabase() {
    return _sharedInstance ??= AppDatabase._shared();
  }

  // Используется для тестирования с отдельной временной базой данных.
  AppDatabase.forTesting(super.executor) : _isShared = false;

  final bool _isShared;

  static Future<void> closeSharedInstance() async {
    final instance = _sharedInstance;
    _sharedInstance = null;

    if (instance != null) {
      await instance._closeShared();
    }
  }

  Future<void> _closeShared() async {
    await super.close();
  }

  @override
  Future<void> close() async {
    // Экраны не должны закрывать общую базу данных.
    // Её жизненным циклом управляет MonetaApp.
    if (_isShared) return;

    await super.close();
  }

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
