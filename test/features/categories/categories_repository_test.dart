import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:moneta/core/enums/category_type.dart';
import 'package:moneta/database/app_database.dart';
import 'package:moneta/features/categories/repositories/categories_repository.dart';

void main() {
  late AppDatabase database;
  late CategoriesRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = CategoriesRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('Creates default categories on an empty database', () async {
    await repository.ensureDefaultCategories();

    final categories = await repository.getCategories(includeArchived: true);

    final expenses = categories
        .where((category) => category.type == CategoryType.expense.name)
        .toList();

    final incomes = categories
        .where((category) => category.type == CategoryType.income.name)
        .toList();

    expect(categories.length, 12);
    expect(expenses.length, 8);
    expect(incomes.length, 4);
  });

  test('Does not duplicate default categories', () async {
    await repository.ensureDefaultCategories();
    await repository.ensureDefaultCategories();

    final categories = await repository.getCategories(includeArchived: true);

    expect(categories.length, 12);
  });

  test('Does not overwrite existing user categories', () async {
    await repository.createCategory(
      name: 'My category',
      type: CategoryType.expense,
      iconCode: 'category',
      colorValue: 0xFF789B78,
    );

    await repository.ensureDefaultCategories();

    final categories = await repository.getCategories(includeArchived: true);

    expect(categories.length, 1);
    expect(categories.single.name, 'My category');
  });
}
