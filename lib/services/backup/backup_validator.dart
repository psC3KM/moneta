
import '../../core/enums/account_type.dart';
import '../../core/enums/category_type.dart';
import '../../core/enums/transaction_type.dart';

class BackupValidator {
  BackupValidator._();

  static const int currentSchemaVersion = 2;
  static const int legacySchemaVersion = 1;
  static const String backupFormat = 'moneta_backup';

  static const List<String> supportedAppIconIds = [
    '01',
    '02',
    '03',
    '04',
    '05',
    '06',
    '07',
    '08',
  ];

  static void validate(Map<String, dynamic> data) {
    _require(
      data['format'] == backupFormat,
      'Неизвестный формат резервной копии.',
    );

    final schemaVersion = data['schemaVersion'];

    _require(
      schemaVersion == legacySchemaVersion ||
          schemaVersion == currentSchemaVersion,
      'Версия резервной копии не поддерживается.',
    );

    _parseDate(data['exportedAt'], 'exportedAt');

    final appSettings = _requireMap(data['appSettings'], 'appSettings');

    _require(
      ThemeModeValues.values.contains(appSettings['themeMode']),
      'Некорректная настройка темы.',
    );

    if (schemaVersion == currentSchemaVersion) {
      _require(
        supportedAppIconIds.contains(appSettings['selectedAppIcon']),
        'Некорректная настройка иконки приложения.',
      );
    }

    final accounts = _requireList(data['accounts'], 'accounts');
    final categories = _requireList(data['categories'], 'categories');
    final transactions = _requireList(data['transactions'], 'transactions');

    final accountIds = <String>{};
    final categoryIds = <String>{};
    final accountCurrencies = <String, String>{};
    final categoryTypes = <String, String>{};

    final activeSortOrders = <int>{};
    final archivedSortOrders = <int>{};

    for (var index = 0; index < accounts.length; index++) {
      final item = _requireMap(accounts[index], 'accounts[$index]');
      final id = _requireString(item['id'], 'accounts[$index].id');
      final name = _requireString(item['name'], 'accounts[$index].name');
      final type = _requireString(item['type'], 'accounts[$index].type');
      final currency = _requireString(
        item['currencyCode'],
        'accounts[$index].currencyCode',
      );

      _require(name.trim().isNotEmpty, 'Название счёта не может быть пустым.');

      _require(
        AccountType.values.any((value) => value.name == type),
        'Неизвестный тип счёта: $type',
      );

      _require(
        RegExp(r'^[A-Z]{3}$').hasMatch(currency),
        'Некорректный код валюты счёта: $currency',
      );

      _requireInt(
        item['initialBalanceMinor'],
        'accounts[$index].initialBalanceMinor',
      );

      _requireBool(item['includeInTotal'], 'accounts[$index].includeInTotal');

      final isArchived = _requireBool(
        item['isArchived'],
        'accounts[$index].isArchived',
      );

      _parseDate(item['createdAt'], 'accounts[$index].createdAt');

      final archivedAt = item['archivedAt'];

      if (archivedAt != null) {
        _parseDate(archivedAt, 'accounts[$index].archivedAt');
      }

      if (schemaVersion == currentSchemaVersion) {
        final activeSortOrder = _requireInt(
          item['activeSortOrder'],
          'accounts[$index].activeSortOrder',
        );

        final archivedSortOrder = _requireInt(
          item['archivedSortOrder'],
          'accounts[$index].archivedSortOrder',
        );

        _require(
          activeSortOrder >= 0,
          'Порядок активного счёта не может быть отрицательным.',
        );

        _require(
          archivedSortOrder >= 0,
          'Порядок архивного счёта не может быть отрицательным.',
        );

        if (isArchived) {
          _require(
            archivedSortOrders.add(archivedSortOrder),
            'Повторяется порядок архивных счетов.',
          );
        } else {
          _require(
            activeSortOrders.add(activeSortOrder),
            'Повторяется порядок активных счетов.',
          );
        }
      }

      _require(accountIds.add(id), 'Повторяется ID счёта: $id');

      accountCurrencies[id] = currency;
    }

    for (var index = 0; index < categories.length; index++) {
      final item = _requireMap(categories[index], 'categories[$index]');
      final id = _requireString(item['id'], 'categories[$index].id');
      final name = _requireString(item['name'], 'categories[$index].name');
      final type = _requireString(item['type'], 'categories[$index].type');
      final iconCode = _requireString(
        item['iconCode'],
        'categories[$index].iconCode',
      );

      _require(
        name.trim().isNotEmpty,
        'Название категории не может быть пустым.',
      );

      _require(iconCode.trim().isNotEmpty, 'У категории должна быть иконка.');

      _require(
        CategoryType.values.any((value) => value.name == type),
        'Неизвестный тип категории: $type',
      );

      _requireInt(item['colorValue'], 'categories[$index].colorValue');
      _requireBool(item['isArchived'], 'categories[$index].isArchived');

      _parseDate(item['createdAt'], 'categories[$index].createdAt');
      _parseDate(item['updatedAt'], 'categories[$index].updatedAt');

      _require(categoryIds.add(id), 'Повторяется ID категории: $id');

      categoryTypes[id] = type;
    }

    final transactionIds = <String>{};

    for (var index = 0; index < transactions.length; index++) {
      final item = _requireMap(
        transactions[index],
        'transactions[$index]',
      );

      final id = _requireString(item['id'], 'transactions[$index].id');
      final type = _requireString(item['type'], 'transactions[$index].type');

      final amount = _requireInt(
        item['amountMinor'],
        'transactions[$index].amountMinor',
      );

      final fee = _requireInt(
        item['feeAmountMinor'],
        'transactions[$index].feeAmountMinor',
      );

      _require(
        TransactionType.values.any((value) => value.name == type),
        'Неизвестный тип операции: $type',
      );

      _require(fee >= 0, 'Комиссия не может быть отрицательной.');

      _parseDate(item['occurredAt'], 'transactions[$index].occurredAt');
      _parseDate(item['createdAt'], 'transactions[$index].createdAt');
      _parseDate(item['updatedAt'], 'transactions[$index].updatedAt');

      final comment = item['comment'];

      _require(
        comment == null || comment is String,
        'Некорректный комментарий операции.',
      );

      final accountId = item['accountId'];
      final sourceAccountId = item['sourceAccountId'];
      final destinationAccountId = item['destinationAccountId'];
      final categoryId = item['categoryId'];
      final destinationAmount = item['destinationAmountMinor'];

      if (type == TransactionType.transfer.name) {
        _require(amount > 0, 'Сумма перевода должна быть больше нуля.');

        _require(
          accountId == null && categoryId == null,
          'У перевода не должно быть обычного счёта или категории.',
        );

        _require(
          sourceAccountId is String && accountIds.contains(sourceAccountId),
          'У перевода указан неизвестный счёт отправления.',
        );

        _require(
          destinationAccountId is String &&
              accountIds.contains(destinationAccountId),
          'У перевода указан неизвестный счёт получения.',
        );

        _require(
          sourceAccountId != destinationAccountId,
          'Счета перевода должны различаться.',
        );

        _require(
          destinationAmount is int && destinationAmount > 0,
          'Некорректная сумма получения перевода.',
        );

        final sourceCurrency = accountCurrencies[sourceAccountId];
        final destinationCurrency = accountCurrencies[destinationAccountId];

        if (sourceCurrency == destinationCurrency) {
          _require(
            amount == destinationAmount,
            'Суммы перевода в одной валюте должны совпадать.',
          );
        }
      } else if (type == TransactionType.adjustment.name) {
        _require(amount != 0, 'Сумма корректировки не может быть нулевой.');

        _require(
          accountId is String && accountIds.contains(accountId),
          'У корректировки указан неизвестный счёт.',
        );

        _require(
          categoryId == null,
          'У корректировки не должно быть категории.',
        );

        _require(
          sourceAccountId == null && destinationAccountId == null,
          'У корректировки не должно быть счетов перевода.',
        );

        _require(
          destinationAmount == null,
          'У корректировки не должно быть суммы получения.',
        );

        _require(fee == 0, 'У корректировки не может быть комиссии.');
      } else {
        _require(amount > 0, 'Сумма операции должна быть больше нуля.');

        _require(
          accountId is String && accountIds.contains(accountId),
          'У операции указан неизвестный счёт.',
        );

        _require(
          categoryId is String && categoryIds.contains(categoryId),
          'У операции указана неизвестная категория.',
        );

        _require(
          sourceAccountId == null && destinationAccountId == null,
          'У дохода или расхода не должно быть счетов перевода.',
        );

        _require(
          destinationAmount == null,
          'У дохода или расхода не должно быть суммы получения.',
        );

        _require(fee == 0, 'У дохода или расхода не может быть комиссии.');

        final expectedCategoryType = type == TransactionType.expense.name
            ? CategoryType.expense.name
            : CategoryType.income.name;

        _require(
          categoryTypes[categoryId] == expectedCategoryType,
          'Тип категории не соответствует типу операции.',
        );
      }

      _require(transactionIds.add(id), 'Повторяется ID операции: $id');
    }
  }

  static Map<String, dynamic> _requireMap(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;

    throw FormatException('Поле $field должно быть объектом.');
  }

  static List<dynamic> _requireList(Object? value, String field) {
    if (value is List<dynamic>) return value;

    throw FormatException('Поле $field должно быть массивом.');
  }

  static String _requireString(Object? value, String field) {
    if (value is String && value.trim().isNotEmpty) return value;

    throw FormatException('Поле $field должно быть непустой строкой.');
  }

  static int _requireInt(Object? value, String field) {
    if (value is int) return value;

    throw FormatException('Поле $field должно быть целым числом.');
  }

  static bool _requireBool(Object? value, String field) {
    if (value is bool) return value;

    throw FormatException('Поле $field должно иметь логическое значение.');
  }

  static DateTime _parseDate(Object? value, String field) {
    if (value is String) {
      final result = DateTime.tryParse(value);

      if (result != null) return result;
    }

    throw FormatException('Поле $field содержит некорректную дату.');
  }

  static void _require(bool condition, String message) {
    if (!condition) {
      throw FormatException(message);
    }
  }
}

class ThemeModeValues {
  ThemeModeValues._();

  static const values = ['system', 'light', 'dark'];
}
