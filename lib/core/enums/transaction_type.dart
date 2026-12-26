enum TransactionType {
  expense,
  income,
  transfer;

  static TransactionType fromDatabaseValue(String value) {
    return TransactionType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => throw FormatException('Unknown transaction type: $value'),
    );
  }
}
