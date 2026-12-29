enum TransactionType {
  expense,
  income,
  transfer,
  adjustment;

  static TransactionType fromDatabaseValue(String value) {
    return TransactionType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => throw FormatException('Unknown transaction type: $value'),
    );
  }
}
