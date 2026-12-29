import 'package:material_ui/material_ui.dart';

import '../../../core/enums/category_type.dart';
import '../../../database/app_database.dart';
import '../constants/category_color_palette.dart';
import '../repositories/categories_repository.dart';
import '../widgets/category_color_picker.dart';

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
    // Еда и напитки.
    'restaurant': Icons.restaurant_outlined,
    'food': Icons.fastfood_outlined,
    'groceries': Icons.shopping_basket_outlined,
    'local_grocery': Icons.local_grocery_store_outlined,
    'coffee': Icons.coffee_outlined,
    'local_cafe': Icons.local_cafe_outlined,
    'bakery': Icons.bakery_dining_outlined,
    'local_bar': Icons.local_bar_outlined,
    'icecream': Icons.icecream_outlined,
    'lunch': Icons.lunch_dining_outlined,
    'dinner': Icons.dinner_dining_outlined,

    // Транспорт.
    'directions_car': Icons.directions_car_outlined,
    'directions_bus': Icons.directions_bus_outlined,
    'train': Icons.train_outlined,
    'flight': Icons.flight_outlined,
    'directions_bike': Icons.directions_bike_outlined,
    'local_taxi': Icons.local_taxi_outlined,
    'local_gas_station': Icons.local_gas_station_outlined,
    'local_parking': Icons.local_parking_outlined,
    'two_wheeler': Icons.two_wheeler_outlined,
    'subway': Icons.subway_outlined,
    'electric_car': Icons.electric_car_outlined,

    // Дом и быт.
    'home': Icons.home_outlined,
    'apartment': Icons.apartment_outlined,
    'chair': Icons.chair_outlined,
    'bed': Icons.bed_outlined,
    'kitchen': Icons.kitchen_outlined,
    'lightbulb': Icons.lightbulb_outline,
    'water': Icons.water_drop_outlined,
    'cleaning': Icons.cleaning_services_outlined,
    'build': Icons.build_outlined,
    'plumbing': Icons.plumbing_outlined,
    'yard': Icons.yard_outlined,

    // Покупки и одежда.
    'shopping': Icons.shopping_bag_outlined,
    'shopping_cart': Icons.shopping_cart_outlined,
    'store': Icons.store_outlined,
    'checkroom': Icons.checkroom_outlined,
    'watch': Icons.watch_outlined,
    'diamond': Icons.diamond_outlined,
    'card_giftcard': Icons.card_giftcard_outlined,
    'local_mall': Icons.local_mall_outlined,

    // Здоровье и спорт.
    'medical': Icons.medical_services_outlined,
    'local_hospital': Icons.local_hospital_outlined,
    'medication': Icons.medication_outlined,
    'healing': Icons.healing_outlined,
    'health': Icons.health_and_safety_outlined,
    'fitness': Icons.fitness_center_outlined,
    'sports': Icons.sports_outlined,
    'pool': Icons.pool_outlined,
    'directions_run': Icons.directions_run_outlined,
    'self_improvement': Icons.self_improvement_outlined,

    // Развлечения и отдых.
    'movie': Icons.movie_outlined,
    'subscriptions': Icons.subscriptions_outlined,
    'music': Icons.music_note_outlined,
    'headphones': Icons.headphones_outlined,
    'games': Icons.sports_esports_outlined,
    'theater': Icons.theater_comedy_outlined,
    'camera': Icons.camera_alt_outlined,
    'photo': Icons.photo_camera_outlined,
    'palette': Icons.palette_outlined,
    'book': Icons.menu_book_outlined,
    'beach': Icons.beach_access_outlined,
    'park': Icons.park_outlined,
    'celebration': Icons.celebration_outlined,

    // Финансы.
    'payments': Icons.payments_outlined,
    'account_balance_wallet': Icons.account_balance_wallet_outlined,
    'account_balance': Icons.account_balance_outlined,
    'credit_card': Icons.credit_card_outlined,
    'savings': Icons.savings_outlined,
    'currency_exchange': Icons.currency_exchange_outlined,
    'trending_up': Icons.trending_up_outlined,
    'receipt': Icons.receipt_long_outlined,
    'request_quote': Icons.request_quote_outlined,
    'attach_money': Icons.attach_money,
    'money': Icons.money_outlined,

    // Работа и образование.
    'work': Icons.work_outline,
    'business': Icons.business_outlined,
    'laptop': Icons.laptop_outlined,
    'computer': Icons.computer_outlined,
    'phone': Icons.phone_android_outlined,
    'school': Icons.school_outlined,
    'menu_book': Icons.menu_book_outlined,
    'science': Icons.science_outlined,
    'psychology': Icons.psychology_outlined,
    'workspace': Icons.workspace_premium_outlined,

    // Животные и дети.
    'pets': Icons.pets_outlined,
    'child': Icons.child_care_outlined,
    'toys': Icons.toys_outlined,
    'cruelty_free': Icons.cruelty_free_outlined,

    // Прочее.
    'category': Icons.category_outlined,
    'more': Icons.more_horiz,
    'favorite': Icons.favorite_border,
    'flight_takeoff': Icons.flight_takeoff_outlined,
    'public': Icons.public_outlined,
    'event': Icons.event_outlined,
    'call': Icons.call_outlined,
    'mail': Icons.mail_outline,
    'wifi': Icons.wifi_outlined,
    'cloud': Icons.cloud_outlined,
    'bolt': Icons.bolt_outlined,
    'extension': Icons.extension_outlined,
  };

  static const Map<String, List<String>> _iconGroups = {
    'Еда и напитки': [
      'restaurant',
      'food',
      'groceries',
      'local_grocery',
      'coffee',
      'local_cafe',
      'bakery',
      'local_bar',
      'icecream',
      'lunch',
      'dinner',
    ],
    'Транспорт': [
      'directions_car',
      'directions_bus',
      'train',
      'flight',
      'directions_bike',
      'local_taxi',
      'local_gas_station',
      'local_parking',
      'two_wheeler',
      'subway',
      'electric_car',
    ],
    'Дом и быт': [
      'home',
      'apartment',
      'chair',
      'bed',
      'kitchen',
      'lightbulb',
      'water',
      'cleaning',
      'build',
      'plumbing',
      'yard',
    ],
    'Покупки и одежда': [
      'shopping',
      'shopping_cart',
      'store',
      'checkroom',
      'watch',
      'diamond',
      'card_giftcard',
      'local_mall',
    ],
    'Здоровье и спорт': [
      'medical',
      'local_hospital',
      'medication',
      'healing',
      'health',
      'fitness',
      'sports',
      'pool',
      'directions_run',
      'self_improvement',
    ],
    'Развлечения и отдых': [
      'movie',
      'subscriptions',
      'music',
      'headphones',
      'games',
      'theater',
      'camera',
      'photo',
      'palette',
      'book',
      'beach',
      'park',
      'celebration',
    ],
    'Финансы': [
      'payments',
      'account_balance_wallet',
      'account_balance',
      'credit_card',
      'savings',
      'currency_exchange',
      'trending_up',
      'receipt',
      'request_quote',
      'attach_money',
      'money',
    ],
    'Работа и образование': [
      'work',
      'business',
      'laptop',
      'computer',
      'phone',
      'school',
      'menu_book',
      'science',
      'psychology',
      'workspace',
    ],
    'Животные и дети': ['pets', 'child', 'toys', 'cruelty_free'],
    'Прочее': [
      'category',
      'more',
      'favorite',
      'flight_takeoff',
      'public',
      'event',
      'call',
      'mail',
      'wifi',
      'cloud',
      'bolt',
      'extension',
    ],
  };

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
        iconGroups: _iconGroups,
        colorGroups: CategoryColorPalette.groups,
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
    required this.iconGroups,
    required this.colorGroups,
  });

  final Category? category;
  final CategoryType type;
  final Map<String, IconData> icons;
  final Map<String, List<String>> iconGroups;
  final List<CategoryColorGroup> colorGroups;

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

    _colorValue =
        widget.category?.colorValue ?? widget.colorGroups.first.colors.first;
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

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить категорию: $error')),
      );
    }
  }

  Widget _buildIconGroup(String title, List<String> iconCodes) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.labelLarge),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final code in iconCodes)
              if (widget.icons.containsKey(code))
                _buildIconChoice(code, widget.icons[code]!),
          ],
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _buildIconChoice(String code, IconData icon) {
    final selected = _iconCode == code;

    return Tooltip(
      message: code,
      child: ChoiceChip(
        label: Icon(icon, size: 22),
        selected: selected,
        onSelected: (_) {
          setState(() => _iconCode = code);
        },
        padding: const EdgeInsets.all(8),
        visualDensity: VisualDensity.standard,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.category == null ? 'Новая категория' : 'Редактирование',
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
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
              const SizedBox(height: 12),
              for (final group in widget.iconGroups.entries)
                _buildIconGroup(group.key, group.value),
              const SizedBox(height: 4),
              const Divider(),
              const SizedBox(height: 16),
              const Text('Цвет'),
              const SizedBox(height: 12),
              CategoryColorPicker(
                groups: widget.colorGroups,
                selectedColor: _colorValue,
                onColorSelected: (value) {
                  setState(() => _colorValue = value);
                },
              ),
            ],
          ),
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
