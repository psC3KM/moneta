import 'package:material_ui/material_ui.dart';

import '../../../core/enums/category_type.dart';
import '../../../core/enums/transaction_type.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../database/app_database.dart';
import '../../accounts/repositories/accounts_repository.dart';
import '../../categories/repositories/categories_repository.dart';
import '../repositories/transactions_repository.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({required this.type, super.key});

  final TransactionType type;

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late final AppDatabase _database;
  late final AccountsRepository _accountsRepository;
  late final CategoriesRepository _categoriesRepository;
  late final TransactionsRepository _transactionsRepository;

  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();
  final _destinationAmountController = TextEditingController();
  final _feeController = TextEditingController(text: '0');
  final _commentController = TextEditingController();

  List<AccountWithBalance> _accounts = [];
  List<Category> _categories = [];

  String? _accountId;
  String? _sourceAccountId;
  String? _destinationAccountId;
  String? _categoryId;

  DateTime _occurredAt = DateTime.now();

  bool _loading = true;
  bool _saving = false;

  bool get _isTransfer => widget.type == TransactionType.transfer;

  CategoryType get _categoryType {
    return widget.type == TransactionType.income
        ? CategoryType.income
        : CategoryType.expense;
  }

  Account? get _selectedAccount {
    for (final item in _accounts) {
      if (item.account.id == _accountId) {
        return item.account;
      }
    }
    return null;
  }

  Account? get _sourceAccount {
    for (final item in _accounts) {
      if (item.account.id == _sourceAccountId) {
        return item.account;
      }
    }
    return null;
  }

  Account? get _destinationAccount {
    for (final item in _accounts) {
      if (item.account.id == _destinationAccountId) {
        return item.account;
      }
    }
    return null;
  }

  bool get _sameCurrency {
    final source = _sourceAccount;
    final destination = _destinationAccount;

    return source != null &&
        destination != null &&
        source.currencyCode == destination.currencyCode;
  }

  @override
  void initState() {
    super.initState();

    _database = AppDatabase();
    _accountsRepository = AccountsRepository(_database);
    _categoriesRepository = CategoriesRepository(_database);
    _transactionsRepository = TransactionsRepository(_database);

    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _destinationAmountController.dispose();
    _feeController.dispose();
    _commentController.dispose();
    _database.close();

    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final accounts = await _accountsRepository.getActiveAccounts();

      List<Category> categories = [];

      if (!_isTransfer) {
        categories = await _categoriesRepository.getCategories(
          type: _categoryType,
        );
      }

      if (!mounted) return;

      setState(() {
        _accounts = accounts;
        _categories = categories;

        if (accounts.isNotEmpty) {
          _accountId ??= accounts.first.account.id;
          _sourceAccountId ??= accounts.first.account.id;

          if (accounts.length > 1) {
            _destinationAccountId ??= accounts[1].account.id;
          }
        }

        if (categories.isNotEmpty) {
          _categoryId ??= categories.first.id;
        }

        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showError('Не удалось загрузить данные: $error');
    }
  }

  String get _screenTitle {
    switch (widget.type) {
      case TransactionType.expense:
        return 'Новый расход';
      case TransactionType.income:
        return 'Новый доход';
      case TransactionType.transfer:
        return 'Новый перевод';
      case TransactionType.adjustment:
        return 'Корректировка баланса';
    }
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 10),
      helpText: 'Дата операции',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );

    if (selected == null || !mounted) return;

    setState(() {
      _occurredAt = DateTime(
        selected.year,
        selected.month,
        selected.day,
        _occurredAt.hour,
        _occurredAt.minute,
      );
    });
  }

  String _dateLabel(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day.$month.${date.year}';
  }

  String? _validateAmount(
    String? value,
    String currencyCode,
    String fieldName,
  ) {
    if (value == null || value.trim().isEmpty) {
      return 'Введите $fieldName';
    }

    if (CurrencyFormatter.parseToMinorUnits(value, currencyCode) == null) {
      return 'Проверьте сумму';
    }

    return null;
  }

  String? _validateFee(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final normalized = value
        .trim()
        .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
        .replaceAll(',', '.');

    if (RegExp(r'^0+(?:\.0+)?$').hasMatch(normalized)) {
      return null;
    }

    final amount = CurrencyFormatter.parseToMinorUnits(
      normalized,
      _sourceAccount?.currencyCode ?? '',
    );

    if (amount == null) {
      return 'Проверьте комиссию';
    }

    return null;
  }

  Future<void> _save() async {
    if (widget.type == TransactionType.adjustment) {
      _showError('Корректировка баланса создаётся на странице счёта.');
      return;
    }

    if (_saving || !_formKey.currentState!.validate()) return;

    if (_isTransfer) {
      if (_sourceAccountId == null || _destinationAccountId == null) {
        _showError('Выберите оба счёта');
        return;
      }

      if (_sourceAccountId == _destinationAccountId) {
        _showError('Счета отправления и получения должны отличаться');
        return;
      }
    } else {
      if (_accountId == null || _categoryId == null) {
        _showError('Выберите счёт и категорию');
        return;
      }
    }

    setState(() => _saving = true);

    try {
      final comment = _commentController.text.trim();

      if (_isTransfer) {
        final source = _sourceAccount!;
        final destination = _destinationAccount!;

        final amountMinor = CurrencyFormatter.parseToMinorUnits(
          _amountController.text,
          source.currencyCode,
        );

        final destinationAmountMinor = _sameCurrency
            ? amountMinor
            : CurrencyFormatter.parseToMinorUnits(
                _destinationAmountController.text,
                destination.currencyCode,
              );

        final feeAmountMinor = _feeController.text.trim().isEmpty
            ? 0
            : CurrencyFormatter.parseToMinorUnits(
                    _feeController.text,
                    source.currencyCode,
                  ) ??
                  0;

        if (amountMinor == null || destinationAmountMinor == null) {
          _showError('Проверьте суммы перевода');
          setState(() => _saving = false);
          return;
        }

        await _transactionsRepository.createTransfer(
          sourceAccountId: source.id,
          destinationAccountId: destination.id,
          amountMinor: amountMinor,
          destinationAmountMinor: destinationAmountMinor,
          feeAmountMinor: feeAmountMinor,
          occurredAt: _occurredAt,
          comment: comment,
        );
      } else {
        final account = _selectedAccount!;

        final amountMinor = CurrencyFormatter.parseToMinorUnits(
          _amountController.text,
          account.currencyCode,
        );

        if (amountMinor == null) {
          _showError('Проверьте сумму операции');
          setState(() => _saving = false);
          return;
        }

        if (widget.type == TransactionType.expense) {
          await _transactionsRepository.createExpense(
            accountId: account.id,
            categoryId: _categoryId!,
            amountMinor: amountMinor,
            occurredAt: _occurredAt,
            comment: comment,
          );
        } else {
          await _transactionsRepository.createIncome(
            accountId: account.id,
            categoryId: _categoryId!,
            amountMinor: amountMinor,
            occurredAt: _occurredAt,
            comment: comment,
          );
        }
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _showError('Не удалось сохранить операцию: $error');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildAccountDropdown({
    required String label,
    required String? value,
    required ValueChanged<String?> onChanged,
    String? excludedAccountId,
  }) {
    final availableAccounts = _accounts.where((item) {
      return item.account.id != excludedAccountId;
    }).toList();

    final availableIds = availableAccounts
        .map((item) => item.account.id)
        .toSet();

    final safeValue = availableIds.contains(value) ? value : null;

    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: availableAccounts.map((item) {
        final account = item.account;

        return DropdownMenuItem<String>(
          value: account.id,
          child: Text(
            '${account.name} · ${account.currencyCode}',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: onChanged,
      validator: (selected) {
        if (selected == null) return 'Выберите счёт';
        return null;
      },
    );
  }

  Widget _buildAmountField({
    required TextEditingController controller,
    required String label,
    required String currencyCode,
    String fieldName = 'сумму',
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: currencyCode,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        return _validateAmount(value, currencyCode, fieldName);
      },
    );
  }

  Widget _buildCategoryDropdown() {
    if (_categories.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.info_outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Нет доступных категорий. '
                  'Откройте раздел «Категории» в настройках '
                  'и создайте или восстановите категорию.',
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: _categoryId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Категория',
        border: OutlineInputBorder(),
      ),
      items: _categories.map((category) {
        return DropdownMenuItem<String>(
          value: category.id,
          child: Text(category.name),
        );
      }).toList(),
      onChanged: (value) {
        setState(() => _categoryId = value);
      },
      validator: (value) {
        if (value == null) return 'Выберите категорию';
        return null;
      },
    );
  }

  Widget _buildDateField() {
    return OutlinedButton.icon(
      onPressed: _selectDate,
      icon: const Icon(Icons.calendar_today_outlined),
      label: Text('Дата: ${_dateLabel(_occurredAt)}'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        alignment: Alignment.centerLeft,
      ),
    );
  }

  Widget _buildTransferFields() {
    final source = _sourceAccount;
    final destination = _destinationAccount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAccountDropdown(
          label: 'Счёт списания',
          value: _sourceAccountId,
          excludedAccountId: _destinationAccountId,
          onChanged: (value) {
            setState(() {
              _sourceAccountId = value;
              _amountController.clear();
              _feeController.text = '0';
            });
          },
        ),
        const SizedBox(height: 16),
        _buildAccountDropdown(
          label: 'Счёт зачисления',
          value: _destinationAccountId,
          excludedAccountId: _sourceAccountId,
          onChanged: (value) {
            setState(() {
              _destinationAccountId = value;
              _destinationAmountController.clear();
            });
          },
        ),
        const SizedBox(height: 16),
        if (source != null)
          _buildAmountField(
            controller: _amountController,
            label: 'Сумма списания',
            currencyCode: source.currencyCode,
          ),
        if (source != null && destination != null && !_sameCurrency) ...[
          const SizedBox(height: 16),
          _buildAmountField(
            controller: _destinationAmountController,
            label: 'Сумма зачисления',
            currencyCode: destination.currencyCode,
          ),
        ],
        if (source != null) ...[
          const SizedBox(height: 16),
          TextFormField(
            controller: _feeController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Комиссия (необязательно)',
              suffixText: source.currencyCode,
              border: const OutlineInputBorder(),
            ),
            validator: _validateFee,
          ),
        ],
        if (_sameCurrency)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Сумма зачисления будет равна сумме списания.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _buildSimpleFields() {
    final account = _selectedAccount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAccountDropdown(
          label: 'Счёт',
          value: _accountId,
          onChanged: (value) {
            setState(() => _accountId = value);
          },
        ),
        const SizedBox(height: 16),
        _buildCategoryDropdown(),
        const SizedBox(height: 16),
        if (account != null)
          _buildAmountField(
            controller: _amountController,
            label: 'Сумма',
            currencyCode: account.currencyCode,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_screenTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _accounts.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Нет активных счетов. '
                  'Сначала создайте счёт в разделе «Счета».',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_isTransfer)
                    _buildTransferFields()
                  else
                    _buildSimpleFields(),
                  const SizedBox(height: 20),
                  _buildDateField(),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _commentController,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Комментарий (необязательно)',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving || (!_isTransfer && _categories.isEmpty)
                        ? null
                        : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Сохранить'),
                  ),
                ],
              ),
            ),
    );
  }
}
