import 'package:drift/drift.dart';

import 'accounts.dart';
import 'categories.dart';

class Transactions extends Table {
  TextColumn get id => text()();

  TextColumn get type => text()();

  // Обычные доходы и расходы.
  @ReferenceName('accountTransactions')
  TextColumn get accountId => text().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
  )();

  // Переводы со счёта.
  @ReferenceName('outgoingTransfers')
  TextColumn get sourceAccountId => text().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
  )();

  // Переводы на счёт.
  @ReferenceName('incomingTransfers')
  TextColumn get destinationAccountId => text().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.restrict,
  )();

  // Категория дохода или расхода.

  TextColumn get categoryId => text().nullable().references(
    Categories,
    #id,
    onDelete: KeyAction.restrict,
  )();

  // Сумма операции или сумма списания при переводе.
  IntColumn get amountMinor => integer()();

  // Сумма зачисления при переводе.
  IntColumn get destinationAmountMinor => integer().nullable()();

  // Комиссия перевода со счёта отправления.
  IntColumn get feeAmountMinor => integer().withDefault(const Constant(0))();

  DateTimeColumn get occurredAt => dateTime()();

  TextColumn get comment => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
