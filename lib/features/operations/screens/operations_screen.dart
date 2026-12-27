import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/enums/transaction_type.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../database/app_database.dart';
import '../../transactions/screens/edit_transaction_screen.dart';
import '../repositories/operations_repository.dart';

enum _OperationPeriod { day, week, month, year }

class OperationsScreen extends StatefulWidget {
  const OperationsScreen({super.key});

  @override
  OperationsScreenState createState() => OperationsScreenState();
}

class OperationsScreenState extends State<OperationsScreen> {
  static const String _allCurrencies = 'Все валюты';

  late final AppDatabase _database;
  late final OperationsRepository _repository;

  TransactionType _selectedType = TransactionType.expense;
  _OperationPeriod _selectedPeriod = _OperationPeriod.month;

  DateTime _anchorDate = DateTime.now();

  String? _selectedCurrency;

  List<OperationEntry> _operations = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _database = AppDatabase();
    _repository = OperationsRepository(_database);

    _loadOperations();
  }

  @override
  void dispose() {
    _database.close();
    super.dispose();
  }

  Future<void> reload() => _loadOperations();

  Future<void> _loadOperations() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final operations = await _repository.getOperations(type: _selectedType);

      if (!mounted) return;

      setState(() {
        _operations = operations;
        _loading = false;

        final currencies = operations.map((item) => item.currencyCode).toSet();

        if (_selectedCurrency != null &&
            !currencies.contains(_selectedCurrency)) {
          _selectedCurrency = null;
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  DateTime _periodStart(DateTime date) {
    switch (_selectedPeriod) {
      case _OperationPeriod.day:
        return DateTime(date.year, date.month, date.day);

      case _OperationPeriod.week:
        final day = DateTime(date.year, date.month, date.day);
        return day.subtract(Duration(days: day.weekday - 1));

      case _OperationPeriod.month:
        return DateTime(date.year, date.month);

      case _OperationPeriod.year:
        return DateTime(date.year);
    }
  }

  DateTime _periodEnd(DateTime date) {
    switch (_selectedPeriod) {
      case _OperationPeriod.day:
        return _periodStart(date).add(const Duration(days: 1));

      case _OperationPeriod.week:
        return _periodStart(date).add(const Duration(days: 7));

      case _OperationPeriod.month:
        return DateTime(date.year, date.month + 1);

      case _OperationPeriod.year:
        return DateTime(date.year + 1);
    }
  }

  DateTime get _currentPeriodStart {
    return _periodStart(DateTime.now());
  }

  bool get _canMoveForward {
    return _periodStart(_anchorDate).isBefore(_currentPeriodStart);
  }

  void _movePeriod(int direction) {
    setState(() {
      switch (_selectedPeriod) {
        case _OperationPeriod.day:
          _anchorDate = _anchorDate.add(Duration(days: direction));

        case _OperationPeriod.week:
          _anchorDate = _anchorDate.add(Duration(days: 7 * direction));

        case _OperationPeriod.month:
          _anchorDate = DateTime(
            _anchorDate.year,
            _anchorDate.month + direction,
            1,
          );

        case _OperationPeriod.year:
          _anchorDate = DateTime(_anchorDate.year + direction, 1, 1);
      }

      if (_periodStart(_anchorDate).isAfter(_currentPeriodStart)) {
        _anchorDate = DateTime.now();
      }
    });
  }

  void _changePeriod(_OperationPeriod period) {
    setState(() {
      _selectedPeriod = period;
      _anchorDate = DateTime.now();
    });
  }

  void _changeType(TransactionType type) {
    if (_selectedType == type) return;

    setState(() {
      _selectedType = type;
      _selectedCurrency = null;
    });

    _loadOperations();
  }

  List<OperationEntry> get _periodOperations {
    final start = _periodStart(_anchorDate);
    final end = _periodEnd(_anchorDate);

    return _operations.where((operation) {
      final date = operation.transaction.occurredAt;

      return !date.isBefore(start) && date.isBefore(end);
    }).toList();
  }

  List<String> get _availableCurrencies {
    final currencies = _periodOperations
        .map((operation) => operation.currencyCode)
        .toSet()
        .toList();

    currencies.sort();

    return currencies;
  }

  List<OperationEntry> get _visibleOperations {
    final operations = _periodOperations;

    if (_selectedCurrency == null) return operations;

    return operations
        .where((operation) => operation.currencyCode == _selectedCurrency)
        .toList();
  }

  bool get _requiresCurrencySelection {
    return _selectedCurrency == null && _availableCurrencies.length > 1;
  }

  List<OperationEntry> get _chartOperations {
    if (_requiresCurrencySelection) return [];

    return _visibleOperations;
  }

  Map<String, _CategoryTotal> get _categoryTotals {
    final totals = <String, _CategoryTotal>{};

    for (final operation in _chartOperations) {
      final key = operation.transaction.categoryId ?? 'uncategorized';

      final existing = totals[key];

      if (existing == null) {
        totals[key] = _CategoryTotal(
          name: operation.categoryName,
          amount: operation.transaction.amountMinor,
          color: Color(operation.categoryColor),
        );
      } else {
        totals[key] = _CategoryTotal(
          name: existing.name,
          amount: existing.amount + operation.transaction.amountMinor,
          color: existing.color,
        );
      }
    }

    final result = totals.values.toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    return {
      for (var index = 0; index < result.length; index++)
        index.toString(): result[index],
    };
  }

  String _periodLabel() {
    final start = _periodStart(_anchorDate);
    final end = _periodEnd(_anchorDate).subtract(const Duration(days: 1));

    switch (_selectedPeriod) {
      case _OperationPeriod.day:
        return _formatDate(start);

      case _OperationPeriod.week:
        if (start.month == end.month) {
          return '${start.day}–${end.day} '
              '${_monthName(end.month)} ${end.year}';
        }

        return '${_formatDate(start)} – ${_formatDate(end)}';

      case _OperationPeriod.month:
        return '${_monthName(start.month)} ${start.year}';

      case _OperationPeriod.year:
        return start.year.toString();
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  String _monthName(int month) {
    const names = [
      'января',
      'февраля',
      'марта',
      'апреля',
      'мая',
      'июня',
      'июля',
      'августа',
      'сентября',
      'октября',
      'ноября',
      'декабря',
    ];

    return names[month - 1];
  }

  Future<void> _openOperation(OperationEntry operation) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EditTransactionScreen(transactionId: operation.transaction.id),
      ),
    );

    if (result == true && mounted) {
      await _loadOperations();
    }
  }

  Widget _buildTypeSelector() {
    return SegmentedButton<TransactionType>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: TransactionType.expense,
          label: Text('Расходы'),
          icon: Icon(Icons.arrow_upward),
        ),
        ButtonSegment(
          value: TransactionType.income,
          label: Text('Доходы'),
          icon: Icon(Icons.arrow_downward),
        ),
      ],
      selected: {_selectedType},
      onSelectionChanged: (selection) {
        _changeType(selection.first);
      },
    );
  }

  Widget _buildPeriodSelector() {
    return Column(
      children: [
        SegmentedButton<_OperationPeriod>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: _OperationPeriod.day, label: Text('День')),
            ButtonSegment(value: _OperationPeriod.week, label: Text('Неделя')),
            ButtonSegment(value: _OperationPeriod.month, label: Text('Месяц')),
            ButtonSegment(value: _OperationPeriod.year, label: Text('Год')),
          ],
          selected: {_selectedPeriod},
          onSelectionChanged: (selection) {
            _changePeriod(selection.first);
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Предыдущий период',
              onPressed: () => _movePeriod(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                _periodLabel(),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            IconButton(
              tooltip: 'Следующий период',
              onPressed: _canMoveForward ? () => _movePeriod(1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCurrencySelector() {
    final currencies = _availableCurrencies;

    if (currencies.isEmpty) {
      return const SizedBox.shrink();
    }

    final selected = _selectedCurrency ?? _allCurrencies;

    return Align(
      alignment: Alignment.centerLeft,
      child: DropdownButton<String>(
        value: selected,
        underline: const SizedBox.shrink(),
        icon: const Icon(Icons.keyboard_arrow_down),
        items: [
          const DropdownMenuItem(
            value: _allCurrencies,
            child: Text('Все валюты'),
          ),
          ...currencies.map(
            (currency) =>
                DropdownMenuItem(value: currency, child: Text(currency)),
          ),
        ],
        onChanged: (value) {
          setState(() {
            _selectedCurrency = value == _allCurrencies ? null : value;
          });
        },
      ),
    );
  }

  Widget _buildSummary() {
    final currencies = _selectedCurrency == null
        ? _availableCurrencies
        : [_selectedCurrency!];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _selectedType == TransactionType.expense
                  ? 'Расходы за период'
                  : 'Доходы за период',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            if (currencies.isEmpty)
              Text(
                CurrencyFormatter.formatMinorUnits(0, 'RUB'),
                style: Theme.of(context).textTheme.headlineMedium,
              )
            else
              for (final currency in currencies)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    CurrencyFormatter.formatMinorUnits(
                      _visibleOperations
                          .where(
                            (operation) => operation.currencyCode == currency,
                          )
                          .fold(
                            0,
                            (total, operation) =>
                                total + operation.transaction.amountMinor,
                          ),
                      currency,
                    ),
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
            const SizedBox(height: 4),
            Text(
              '${_visibleOperations.length} '
              '${_operationCountLabel(_visibleOperations.length)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _operationCountLabel(int count) {
    final mod100 = count % 100;

    if (mod100 >= 11 && mod100 <= 14) return 'операций';

    switch (count % 10) {
      case 1:
        return 'операция';
      case 2:
      case 3:
      case 4:
        return 'операции';
      default:
        return 'операций';
    }
  }

  Widget _buildCategoryChart() {
    if (_requiresCurrencySelection) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.pie_chart_outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Выберите валюту, чтобы посмотреть распределение '
                  'операций по категориям.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final totals = _categoryTotals.values.toList();

    if (totals.isEmpty) return const SizedBox.shrink();

    final total = totals.fold<int>(0, (sum, item) => sum + item.amount);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'По категориям',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                SizedBox(
                  width: 136,
                  height: 136,
                  child: CustomPaint(
                    painter: _CategoryChartPainter(totals: totals),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _selectedCurrency ?? _availableCurrencies.first,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in totals.take(6))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: item.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              Text(
                                '${(item.amount * 100 / total).round()}%',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      if (totals.length > 6)
                        Text(
                          'И ещё ${totals.length - 6}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOperationTile(OperationEntry operation) {
    final transaction = operation.transaction;
    final date = transaction.occurredAt.toLocal();

    final dateText = _formatDate(date);

    final icon = _categoryIcon(operation.category?.iconCode);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Color(operation.categoryColor)
              .withValues(alpha: 0.16),
          child: Icon(icon, color: Color(operation.categoryColor)),
        ),
        title: Text(
          transaction.comment?.trim().isNotEmpty == true
              ? transaction.comment!
              : operation.categoryName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${operation.categoryName} · ${operation.account.name} · $dateText',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Text(
          '${_selectedType == TransactionType.expense ? '−' : '+'}'
          '${CurrencyFormatter.formatMinorUnits(transaction.amountMinor, operation.currencyCode, showCurrency: false)}',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: _selectedType == TransactionType.income
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
        onTap: () => _openOperation(operation),
      ),
    );
  }

  IconData _categoryIcon(String? code) {
    const icons = {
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

    return icons[code] ?? Icons.category_outlined;
  }

  Widget _buildEmptyState() {
    final isEmptyPeriod = _periodOperations.isEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            isEmptyPeriod
                ? 'За этот период операций нет'
                : 'Операций в этой валюте нет',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Добавленные расходы и доходы появятся здесь.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadOperations,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              children: [
                const Icon(Icons.error_outline, size: 40),
                const SizedBox(height: 12),
                const Text(
                  'Не удалось загрузить операции',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Center(
                  child: FilledButton(
                    onPressed: _loadOperations,
                    child: const Text('Повторить'),
                  ),
                ),
              ],
            )
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                _buildTypeSelector(),
                const SizedBox(height: 16),
                _buildPeriodSelector(),
                const SizedBox(height: 8),
                _buildCurrencySelector(),
                const SizedBox(height: 8),
                if (_visibleOperations.isNotEmpty) ...[
                  _buildSummary(),
                  const SizedBox(height: 12),
                  _buildCategoryChart(),
                  const SizedBox(height: 20),
                  Text(
                    'Операции',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final operation in _visibleOperations)
                    _buildOperationTile(operation),
                ] else
                  _buildEmptyState(),
              ],
            ),
    );
  }
}

class _CategoryTotal {
  const _CategoryTotal({
    required this.name,
    required this.amount,
    required this.color,
  });

  final String name;
  final int amount;
  final Color color;
}

class _CategoryChartPainter extends CustomPainter {
  const _CategoryChartPainter({required this.totals});

  final List<_CategoryTotal> totals;

  @override
  void paint(Canvas canvas, Size size) {
    final total = totals.fold<int>(0, (sum, item) => sum + item.amount);

    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    var startAngle = -math.pi / 2;

    for (final item in totals) {
      final sweepAngle = item.amount / total * math.pi * 2;

      final paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(rect.deflate(10), startAngle, sweepAngle, false, paint);

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryChartPainter oldDelegate) {
    if (oldDelegate.totals.length != totals.length) return true;

    for (var i = 0; i < totals.length; i++) {
      if (oldDelegate.totals[i].amount != totals[i].amount ||
          oldDelegate.totals[i].color != totals[i].color) {
        return true;
      }
    }

    return false;
  }
}
