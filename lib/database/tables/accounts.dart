import 'package:drift/drift.dart';

class Accounts extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();

  TextColumn get type => text()();

  TextColumn get currencyCode => text().withLength(min: 3, max: 12)();

  IntColumn get initialBalanceMinor => integer()();

  BoolColumn get includeInTotal =>
      boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();

  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  DateTimeColumn get archivedAt => dateTime().nullable()();

  IntColumn get activeSortOrder => integer().withDefault(const Constant(0))();

  IntColumn get archivedSortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}
