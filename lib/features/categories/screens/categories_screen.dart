import 'package:material_ui/material_ui.dart';

import '../../../core/enums/category_type.dart';
import '../../../database/app_database.dart';
import '../repositories/categories_repository.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late final AppDatabase _database;
  late final CategoriesRepository _repository;

  CategoryType _selectedType = CategoryType.expense;
  bool _showArchived = false;
  bool _loading = true;
  List<Category> _categories = [];

  static const Map<String, IconData> _icons = {
    'restaurant': Icons.restaurant_outlined,
    'directions_car': Icons.directions_car_outlined,
    'home': Icons.home_outlined,
    'medical': Icons.medical_services_outlined,
    'movie': Icons.movie_outlined,
    'subscriptions': Icons.subscriptions_outlined,
    'shopping': Icons.shopping_bag_outlined,
    'category': Icons.category_outlined,
    'work': Icons.work_outline,
    'payments': Icons.payments_outlined,
    'card_giftcard': Icons.card_giftcard_outlined,
    'account_balance_wallet': Icons.account_balance_wallet_outlined,
    'pets': Icons.pets_outlined,
    'school': Icons.school_outlined,
    'fitness': Icons.fitness_center_outlined,
    'coffee': Icons.coffee_outlined,
  };

  static const List<int> _colors = [
    0xFF789B78,
    0xFF5C8DAD,
    0xFFD49A52,
    0xFFB87575,
    0xFF8D79B5,
    0xFF5D9B9A,
    0xFFAA8A62,
    0xFF77818C,
    0xFFCA789D,
    0xFF8A9B55,
  ];

  @override
  void initState() {
    super.initState();
    _database = AppDatabase();
    _repository = CategoriesRepository(_database);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final existing = await _repository.getCategories(includeArchived: true);
      if (existing.isEmpty) {
        await _seedDefaults();
      }
      await _loadCategories();
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showError('Не удалось загрузить категории: $error');
    }
  }

  Future<void> _seedDefaults() async {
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

    for (final item in expenses) {
      await _repository.createCategory(
        name: item.$1,
        type: CategoryType.expense,
        iconCode: item.$2,
        colorValue: item.$3,
      );
    }
    for (final item in incomes) {
      await _repository.createCategory(
        name: item.$1,
        type: CategoryType.income,
        iconCode: item.$2,
        colorValue: item.$3,
      );
    }
  }

  Future<void> _loadCategories() async {
    final result = await _repository.getCategories(
      type: _selectedType,
      includeArchived: _showArchived,
    );
    if (!mounted) return;
    setState(() {
      _categories = result;
      _loading = false;
    });
  }

  Future<void> _changeType(CategoryType type) async {
    setState(() {
      _selectedType = type;
      _loading = true;
    });
    await _loadCategories();
  }

  Future<void> _toggleArchived(bool value) async {
    setState(() {
      _showArchived = value;
      _loading = true;
    });
    await _loadCategories();
  }

  Future<void> _openCategoryEditor({Category? category}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _CategoryEditorDialog(
        category: category,
        type: _selectedType,
        icons: _icons,
        colors: _colors,
      ),
    );
    if (result == true) {
      await _loadCategories();
    }
  }

  Future<void> _archiveCategory(Category category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Архивировать категорию?'),
        content: Text(
          '«${category.name}» исчезнет из списка доступных категорий. '
          'Существующие операции сохранят связь с ней.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('В архив'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _repository.archiveCategory(category.id);
      await _loadCategories();
    }
  }

  Future<void> _restoreCategory(Category category) async {
    await _repository.unarchiveCategory(category.id);
    await _loadCategories();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _database.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Категории'),
        actions: [
          IconButton(
            tooltip: _showArchived ? 'Показать активные' : 'Показать архив',
            onPressed: () => _toggleArchived(!_showArchived),
            icon: Icon(
              _showArchived
                  ? Icons.inventory_2_outlined
                  : Icons.archive_outlined,
            ),
          ),
        ],
      ),
      floatingActionButton: _showArchived
          ? null
          : FloatingActionButton(
              onPressed: () => _openCategoryEditor(),
              tooltip: 'Добавить категорию',
              child: const Icon(Icons.add),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: SegmentedButton<CategoryType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: CategoryType.expense,
                  label: Text('Расходы'),
                  icon: Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: CategoryType.income,
                  label: Text('Доходы'),
                  icon: Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (selection) => _changeType(selection.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                _showArchived ? 'Архив категорий' : 'Активные категории',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _categories.isEmpty
                ? Center(
                    child: Text(
                      _showArchived
                          ? 'В архиве пока нет категорий'
                          : 'Категорий пока нет',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      final icon =
                          _icons[category.iconCode] ?? Icons.category_outlined;
                      final color = Color(category.colorValue);
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withValues(alpha: 0.16),
                            child: Icon(icon, color: color),
                          ),
                          title: Text(category.name),
                          subtitle: Text(
                            _showArchived ? 'В архиве' : 'Категория операций',
                          ),
                          onTap: _showArchived
                              ? null
                              : () => _openCategoryEditor(category: category),
                          trailing: _showArchived
                              ? IconButton(
                                  tooltip: 'Восстановить',
                                  icon: const Icon(Icons.unarchive_outlined),
                                  onPressed: () => _restoreCategory(category),
                                )
                              : PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      _openCategoryEditor(category: category);
                                    } else if (value == 'archive') {
                                      _archiveCategory(category);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Редактировать'),
                                    ),
                                    PopupMenuItem(
                                      value: 'archive',
                                      child: Text('В архив'),
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryEditorDialog extends StatefulWidget {
  const _CategoryEditorDialog({
    required this.category,
    required this.type,
    required this.icons,
    required this.colors,
  });

  final Category? category;
  final CategoryType type;
  final Map<String, IconData> icons;
  final List<int> colors;

  @override
  State<_CategoryEditorDialog> createState() => _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends State<_CategoryEditorDialog> {
  late final TextEditingController _nameController;
  late String _iconCode;
  late int _colorValue;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category?.name ?? '');
    _iconCode = widget.category?.iconCode ?? widget.icons.keys.first;
    _colorValue = widget.category?.colorValue ?? widget.colors.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите название категории')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final database = AppDatabase();
      final repository = CategoriesRepository(database);
      try {
        if (widget.category == null) {
          await repository.createCategory(
            name: name,
            type: widget.type,
            iconCode: _iconCode,
            colorValue: _colorValue,
          );
        } else {
          await repository.updateCategory(
            id: widget.category!.id,
            name: name,
            iconCode: _iconCode,
            colorValue: _colorValue,
          );
        }
      } finally {
        await database.close();
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить категорию: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.category == null ? 'Новая категория' : 'Редактирование',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Название',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Иконка'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.icons.entries.map((entry) {
                final selected = _iconCode == entry.key;
                return ChoiceChip(
                  label: Icon(entry.value, size: 20),
                  selected: selected,
                  onSelected: (_) => setState(() => _iconCode = entry.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const Text('Цвет'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: widget.colors.map((value) {
                final selected = _colorValue == value;
                return InkWell(
                  onTap: () => setState(() => _colorValue = value),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(value),
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.onSurface,
                              width: 3,
                            )
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Сохранить'),
        ),
      ],
    );
  }
}
