import '../../database/app_database.dart';

class CsvExportService {
  CsvExportService(this.database);

  final AppDatabase database;

  Future<String> exportTransactions() async {
    final accounts = await database.select(database.accounts).get();
    final categories = await database.select(database.categories).get();
    final transactions = await database.select(database.transactions).get();

    final accountById = {for (final account in accounts) account.id: account};
    final categoryById = {
      for (final category in categories) category.id: category,
    };

    final rows = <List<String>>[
      [
        'id',
        'type',
        'date',
        'account',
        'account_currency',
        'source_account',
        'source_currency',
        'destination_account',
        'destination_currency',
        'category',
        'amount_minor',
        'destination_amount_minor',
        'fee_amount_minor',
        'comment',
      ],
    ];

    for (final transaction in transactions) {
      final account = transaction.accountId == null
          ? null
          : accountById[transaction.accountId];
      final source = transaction.sourceAccountId == null
          ? null
          : accountById[transaction.sourceAccountId];
      final destination = transaction.destinationAccountId == null
          ? null
          : accountById[transaction.destinationAccountId];
      final category = transaction.categoryId == null
          ? null
          : categoryById[transaction.categoryId];

      rows.add([
        transaction.id,
        transaction.type,
        transaction.occurredAt.toIso8601String(),
        account?.name ?? '',
        account?.currencyCode ?? '',
        source?.name ?? '',
        source?.currencyCode ?? '',
        destination?.name ?? '',
        destination?.currencyCode ?? '',
        category?.name ?? '',
        transaction.amountMinor.toString(),
        transaction.destinationAmountMinor?.toString() ?? '',
        transaction.feeAmountMinor.toString(),
        transaction.comment ?? '',
      ]);
    }

    return '\uFEFF${rows.map(_encodeRow).join('\r\n')}';
  }

  String _encodeRow(List<String> values) {
    return values.map(_escapeField).join(',');
  }

  String _escapeField(String value) {
    var normalized = value;

    // Отрицательное целое число — допустимое числовое значение,
    // в том числе сумма корректировки баланса.
    final isNegativeInteger = RegExp(r'^-[0-9]+$').hasMatch(normalized);

    // Защита от выполнения формул при открытии CSV
    // в табличных редакторах.
    if (!isNegativeInteger && RegExp(r'^[\s]*[=+\-@]').hasMatch(normalized)) {
      normalized = "'$normalized";
    }

    final escaped = normalized.replaceAll('"', '""');

    if (escaped.contains(',') ||
        escaped.contains('"') ||
        escaped.contains('\n') ||
        escaped.contains('\r')) {
      return '"$escaped"';
    }

    return escaped;
  }
}
