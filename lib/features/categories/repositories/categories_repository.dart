import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/enums/category_type.dart';
import '../../../database/app_database.dart';

class CategoriesRepository {
  final AppDatabase database;
  final Uuid _uuid = const Uuid();

  CategoriesRepository(this.database);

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
