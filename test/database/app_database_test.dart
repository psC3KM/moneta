import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'package:moneta/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('Database opens successfully', () async {
    final accounts = await database.select(database.accounts).get();

    final categories = await database.select(database.categories).get();

    final transactions = await database.select(database.transactions).get();

    expect(accounts, isEmpty);
    expect(categories, isEmpty);
    expect(transactions, isEmpty);
  });

  test('Database schema version is 1', () {
    expect(database.schemaVersion, 1);
  });
}
