import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:material_ui/material_ui.dart';

import '../../database/app_database.dart';
import '../settings_service.dart';
import 'backup_validator.dart';

class BackupRestoreSummary {
  const BackupRestoreSummary({
    required this.accountsCount,
    required this.categoriesCount,
    required this.transactionsCount,
  });

  final int accountsCount;
  final int categoriesCount;
  final int transactionsCount;
}

class JsonBackupService {
  JsonBackupService(this.database);

  final AppDatabase database;

  Future<String> createBackup() async {
    final accounts = await database.select(database.accounts).get();
    final categories = await database.select(database.categories).get();
    final transactions = await database.select(database.transactions).get();
    final themeMode = await SettingsService.loadThemeMode();

    final backup = {
      'format': BackupValidator.backupFormat,
      'schemaVersion': BackupValidator.currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'appSettings': {'themeMode': themeMode.name},
      'accounts': accounts.map((item) {
        return {
          'id': item.id,
          'name': item.name,
          'type': item.type,
          'currencyCode': item.currencyCode,
          'initialBalanceMinor': item.initialBalanceMinor,
          'includeInTotal': item.includeInTotal,
          'createdAt': item.createdAt.toIso8601String(),
          'isArchived': item.isArchived,
          'archivedAt': item.archivedAt?.toIso8601String(),
        };
      }).toList(),
      'categories': categories.map((item) {
        return {
          'id': item.id,
          'name': item.name,
          'type': item.type,
          'iconCode': item.iconCode,
          'colorValue': item.colorValue,
          'isArchived': item.isArchived,
          'createdAt': item.createdAt.toIso8601String(),
          'updatedAt': item.updatedAt.toIso8601String(),
        };
      }).toList(),
      'transactions': transactions.map((item) {
        return {
          'id': item.id,
          'type': item.type,
          'accountId': item.accountId,
          'sourceAccountId': item.sourceAccountId,
          'destinationAccountId': item.destinationAccountId,
          'categoryId': item.categoryId,
          'amountMinor': item.amountMinor,
          'destinationAmountMinor': item.destinationAmountMinor,
          'feeAmountMinor': item.feeAmountMinor,
          'occurredAt': item.occurredAt.toIso8601String(),
          'comment': item.comment,
          'createdAt': item.createdAt.toIso8601String(),
          'updatedAt': item.updatedAt.toIso8601String(),
        };
      }).toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(backup);
  }

  BackupRestoreSummary validateBackup(String content) {
    final decoded = jsonDecode(content);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Корневой элемент резервной копии должен быть объектом.',
      );
    }

    BackupValidator.validate(decoded);

    return BackupRestoreSummary(
      accountsCount: (decoded['accounts'] as List).length,
      categoriesCount: (decoded['categories'] as List).length,
      transactionsCount: (decoded['transactions'] as List).length,
    );
  }

  Future<BackupRestoreSummary> restoreBackup(String content) async {
    final decoded = jsonDecode(content);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Корневой элемент резервной копии должен быть объектом.',
      );
    }

    BackupValidator.validate(decoded);

    final accounts = decoded['accounts'] as List<dynamic>;
    final categories = decoded['categories'] as List<dynamic>;
    final transactions = decoded['transactions'] as List<dynamic>;

    await database.transaction(() async {
      // Сначала удаляем операции, затем категории и счета:
      // так не нарушаются внешние ключи SQLite.
      await database.delete(database.transactions).go();
      await database.delete(database.categories).go();
      await database.delete(database.accounts).go();

      for (final raw in accounts) {
        final item = raw as Map<String, dynamic>;

        await database
            .into(database.accounts)
            .insert(
              AccountsCompanion.insert(
                id: item['id'] as String,
                name: item['name'] as String,
                type: item['type'] as String,
                currencyCode: item['currencyCode'] as String,
                initialBalanceMinor: item['initialBalanceMinor'] as int,
                includeInTotal: Value(item['includeInTotal'] as bool),
                createdAt: DateTime.parse(item['createdAt'] as String),
                isArchived: Value(item['isArchived'] as bool),
                archivedAt: Value(
                  item['archivedAt'] == null
                      ? null
                      : DateTime.parse(item['archivedAt'] as String),
                ),
              ),
            );
      }

      for (final raw in categories) {
        final item = raw as Map<String, dynamic>;

        await database
            .into(database.categories)
            .insert(
              CategoriesCompanion.insert(
                id: item['id'] as String,
                name: item['name'] as String,
                type: item['type'] as String,
                iconCode: item['iconCode'] as String,
                colorValue: item['colorValue'] as int,
                isArchived: Value(item['isArchived'] as bool),
                createdAt: DateTime.parse(item['createdAt'] as String),
                updatedAt: DateTime.parse(item['updatedAt'] as String),
              ),
            );
      }

      for (final raw in transactions) {
        final item = raw as Map<String, dynamic>;

        await database
            .into(database.transactions)
            .insert(
              TransactionsCompanion.insert(
                id: item['id'] as String,
                type: item['type'] as String,
                accountId: Value(item['accountId'] as String?),
                sourceAccountId: Value(item['sourceAccountId'] as String?),
                destinationAccountId: Value(
                  item['destinationAccountId'] as String?,
                ),
                categoryId: Value(item['categoryId'] as String?),
                amountMinor: item['amountMinor'] as int,
                destinationAmountMinor: Value(
                  item['destinationAmountMinor'] as int?,
                ),
                feeAmountMinor: Value(item['feeAmountMinor'] as int),
                occurredAt: DateTime.parse(item['occurredAt'] as String),
                comment: Value(item['comment'] as String?),
                createdAt: DateTime.parse(item['createdAt'] as String),
                updatedAt: DateTime.parse(item['updatedAt'] as String),
              ),
            );
      }
    });

    final settings = decoded['appSettings'] as Map<String, dynamic>;
    final themeModeName = settings['themeMode'] as String;
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == themeModeName,
    );

    await SettingsService.saveThemeMode(themeMode);

    return BackupRestoreSummary(
      accountsCount: accounts.length,
      categoriesCount: categories.length,
      transactionsCount: transactions.length,
    );
  }
}
