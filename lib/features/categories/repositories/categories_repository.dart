import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/enums/category_type.dart';
import '../../../database/app_database.dart';

class CategoriesRepository {
  final AppDatabase database;
  final Uuid _uuid = const Uuid();

  CategoriesRepository(this.database);

  /// Создаёт стандартные категории, если таблица категорий пуста.
  ///
  /// Повторный вызов безопасен: существующие категории не изменяются.
  Future<void> ensureDefaultCategories() async {
    await database.transaction(() async {
      final existing = await database.select(database.categories).get();

      if (existing.isNotEmpty) return;

      const expenses = [
        ('Еда', 'restaurant', 0xFFD49A52),
        ('Транспорт', 'directions_car', 0xFF5C8DAD),
        ('Дом', 'home', 0xFF789B78),
        ('Здоровье', 'medical', 0xFFB87575),
        ('Развлечения', 'movie', 0xFF8D79B5),
        ('Подписки', 'subscriptions', 0xFF5D9B9A),
        ('Покупки', 'shopping', 0xFFCA789D),
        ('Другое', 'category', 0xFF77818C),
      ];

      const incomes = [
        ('Зарплата', 'work', 0xFF789B78),
        ('Подработка', 'payments', 0xFF5C8DAD),
        ('Возврат', 'card_giftcard', 0xFFD49A52),
        ('Другое', 'category', 0xFF77818C),
      ];

      final now = DateTime.now();
      final companions = <CategoriesCompanion>[];

      for (final item in expenses) {
        companions.add(
          CategoriesCompanion.insert(
            id: _uuid.v4(),
            name: item.$1,
            type: CategoryType.expense.name,
            iconCode: item.$2,
            colorValue: item.$3,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      for (final item in incomes) {
        companions.add(
          CategoriesCompanion.insert(
            id: _uuid.v4(),
            name: item.$1,
            type: CategoryType.income.name,
            iconCode: item.$2,
            colorValue: item.$3,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }

      await database.batch((batch) {
        batch.insertAll(database.categories, companions);
      });
    });
  }

  Future<String> createCategory({
    required String name,
    required CategoryType type,
    required String iconCode,
    required int colorValue,
  }) async {
    final normalizedName = name.trim();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }

    if (iconCode.trim().isEmpty) {
      throw ArgumentError('Category icon cannot be empty.');
    }

    final id = _uuid.v4();
    final now = DateTime.now();

    await database
        .into(database.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            name: normalizedName,
            type: type.name,
            iconCode: iconCode,
            colorValue: colorValue,
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  Future<List<Category>> getCategories({
    CategoryType? type,
    bool includeArchived = false,
  }) async {
    final query = database.select(database.categories);

    if (!includeArchived) {
      query.where((category) => category.isArchived.equals(false));
    }

    if (type != null) {
      query.where((category) => category.type.equals(type.name));
    }

    query.orderBy([(category) => OrderingTerm.asc(category.name)]);

    return query.get();
  }

  Future<Category?> getCategoryById(String id) {
    return (database.select(
      database.categories,
    )..where((category) => category.id.equals(id))).getSingleOrNull();
  }

  Future<void> updateCategory({
    required String id,
    required String name,
    required String iconCode,
    required int colorValue,
  }) async {
    final normalizedName = name.trim();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Category name cannot be empty.');
    }

    if (iconCode.trim().isEmpty) {
      throw ArgumentError('Category icon cannot be empty.');
    }

    final category = await getCategoryById(id);

    if (category == null) {
      throw StateError('Category not found: $id');
    }

    await (database.update(
      database.categories,
    )..where((item) => item.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(normalizedName),
        iconCode: Value(iconCode),
        colorValue: Value(colorValue),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> archiveCategory(String id) async {
    final category = await getCategoryById(id);

    if (category == null) {
      throw StateError('Category not found: $id');
    }

    if (category.isArchived) return;

    await (database.update(
      database.categories,
    )..where((item) => item.id.equals(id))).write(
      CategoriesCompanion(
        isArchived: const Value(true),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> unarchiveCategory(String id) async {
    final category = await getCategoryById(id);

    if (category == null) {
      throw StateError('Category not found: $id');
    }

    if (!category.isArchived) return;

    await (database.update(
      database.categories,
    )..where((item) => item.id.equals(id))).write(
      CategoriesCompanion(
        isArchived: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
