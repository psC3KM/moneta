import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import 'package:moneta/core/enums/account_type.dart';
import 'package:moneta/database/app_database.dart';
import 'package:moneta/features/accounts/repositories/accounts_repository.dart';

void main() {
  late AppDatabase database;
  late AccountsRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = AccountsRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  Future<String> createAccount(String name) {
    return repository.createAccount(
      name: name,
      type: AccountType.card,
      currencyCode: 'RUB',
      initialBalanceMinor: 10000,
    );
  }

  Future<List<String>> activeIds() async {
    final accounts = await repository.getActiveAccounts();
    return accounts.map((item) => item.account.id).toList();
  }

  Future<List<String>> archivedIds() async {
    final accounts = await repository.getArchivedAccounts();
    return accounts.map((item) => item.account.id).toList();
  }

  test('New accounts are appended to the active list', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');

    expect(await activeIds(), [first, second, third]);
  });

  test('Active accounts can be reordered', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');

    await repository.reorderAccounts([third, first, second], archived: false);

    expect(await activeIds(), [third, first, second]);
  });

  test('Archived accounts have an independent order', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');
    final fourth = await createAccount('Fourth');

    await repository.archiveAccount(second);
    await repository.archiveAccount(fourth);

    await repository.reorderAccounts([third, first], archived: false);

    await repository.reorderAccounts([fourth, second], archived: true);

    expect(await activeIds(), [third, first]);
    expect(await archivedIds(), [fourth, second]);
  });

  test('Archiving removes an account and compacts active positions', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');

    await repository.archiveAccount(second);

    expect(await activeIds(), [first, third]);
    expect(await archivedIds(), [second]);

    final firstAccount = await repository.getAccountById(first);
    final thirdAccount = await repository.getAccountById(third);

    expect(firstAccount!.activeSortOrder, 0);
    expect(thirdAccount!.activeSortOrder, 1);
  });

  test('Restoring an account returns it to its saved position', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');

    await repository.archiveAccount(second);
    await repository.unarchiveAccount(second);

    expect(await activeIds(), [first, second, third]);
    expect(await archivedIds(), isEmpty);
  });

  test(
    'Restoring after active reorder shifts accounts without collisions',
    () async {
      final first = await createAccount('First');
      final second = await createAccount('Second');
      final third = await createAccount('Third');
      final fourth = await createAccount('Fourth');

      await repository.archiveAccount(second);

      await repository.reorderAccounts([fourth, third, first], archived: false);

      await repository.unarchiveAccount(second);

      expect(await activeIds(), [fourth, second, third, first]);

      final accounts =
          await (database.select(database.accounts)
                ..where((account) => account.isArchived.equals(false))
                ..orderBy([
                  (account) => OrderingTerm.asc(account.activeSortOrder),
                ]))
              .get();

      expect(accounts.map((account) => account.activeSortOrder).toList(), [
        0,
        1,
        2,
        3,
      ]);
    },
  );

  test('Deleting an account compacts active positions', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');

    await repository.deleteAccount(second);

    expect(await activeIds(), [first, third]);

    final thirdAccount = await repository.getAccountById(third);
    expect(thirdAccount!.activeSortOrder, 1);
  });

  test('Deleting an archived account compacts archived positions', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');
    final third = await createAccount('Third');

    await repository.archiveAccount(first);
    await repository.archiveAccount(second);
    await repository.archiveAccount(third);

    await repository.deleteAccount(second);

    expect(await archivedIds(), [first, third]);

    final thirdAccount = await repository.getAccountById(third);
    expect(thirdAccount!.archivedSortOrder, 1);
  });

  test('Reordering rejects incomplete or duplicate account IDs', () async {
    final first = await createAccount('First');
    final second = await createAccount('Second');

    await expectLater(
      repository.reorderAccounts([first], archived: false),
      throwsA(isA<ArgumentError>()),
    );

    await expectLater(
      repository.reorderAccounts([first, first], archived: false),
      throwsA(isA<ArgumentError>()),
    );

    expect(await activeIds(), [first, second]);
  });
}
