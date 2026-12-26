enum CategoryType {
  expense,
  income;

  static CategoryType fromDatabaseValue(String value) {
    return CategoryType.values.firstWhere(
      (type) => type.name == value,
      orElse: () => throw FormatException('Unknown category type: $value'),
    );
  }
}
