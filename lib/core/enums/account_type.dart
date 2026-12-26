enum AccountType {
  card,
  cash,
  savings,
  other;

  static AccountType fromDatabaseValue(String value) {
    return AccountType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => throw FormatException('Unknown account type: $value'),
    );
  }
}
