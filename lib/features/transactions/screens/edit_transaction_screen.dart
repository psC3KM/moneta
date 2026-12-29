import 'package:material_ui/material_ui.dart';

import '../../../core/enums/category_type.dart';
import '../../../core/enums/transaction_type.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../database/app_database.dart';
import '../../accounts/repositories/accounts_repository.dart';
import '../../categories/repositories/categories_repository.dart';
import '../repositories/transactions_repository.dart';

class EditTransactionScreen extends StatefulWidget {
  const EditTransactionScreen({required this.transactionId, super.key});

  final String transactionId;

  @override
  State<EditTransactionScreen> createState() => _EditTransactionScreenState();
}

class _EditTransactionScreenState extends State<EditTransactionScreen> {
  late final AppDatabase _database;
  late final AccountsRepository _accountsRepository;
  late final CategoriesRepository _categoriesRepository;
  late final TransactionsRepository _transactionsRepository;

  final _formKey = GlobalKey<FormState>();

  final _amountController = TextEditingController();
  final _destinationAmountController = TextEditingController();
  final _feeController = TextEditingController();
  final _commentController = TextEditingController();

  List<AccountWithBalance> _accounts = [];
  List<Category> _categories = [];

  TransactionType? _type;

  String? _accountId;
  String? _sourceAccountId;
  String? _destinationAccountId;
  String? _categoryId;

  DateTime _occurredAt = DateTime.now();

  bool _loading = true;
  bool _saving = false;
  bool _deleting = false;
  String? _error;

  bool get _isTransfer => _type == TransactionType.transfer;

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
      final transaction = await _transactionsRepository.getTransactionById(
        widget.transactionId,
      );

      if (transaction == null) {
        throw StateError('Операция не найдена.');
      }

      final type = TransactionType.fromDatabaseValue(transaction.type);

      if (type == TransactionType.adjustment) {
        throw StateError(
          'Корректировку баланса нельзя редактировать как обычную операцию.',
        );
      }

      final accounts = await _accountsRepository.getActiveAccounts();

      List<Category> categories = [];

      if (type != TransactionType.transfer) {
        categories = await _categoriesRepository.getCategories(
          type: type == TransactionType.income
              ? CategoryType.income
              : CategoryType.expense,
        );
      }

      if (!mounted) return;

      setState(() {
        _type = type;
        _accounts = accounts;
        _categories = categories;
        _occurredAt = transaction.occurredAt;

        _accountId = transaction.accountId;
        _sourceAccountId = transaction.sourceAccountId;
        _destinationAccountId = transaction.destinationAccountId;
        _categoryId = transaction.categoryId;

        _amountController.text = CurrencyFormatter.formatForInput(
          transaction.amountMinor,
          _currencyForTransaction(transaction, accounts),
        );

        if (type == TransactionType.transfer) {
          final destination = _findAccount(
            accounts,
            transaction.destinationAccountId,
          );

          if (destination != null) {
            _destinationAmountController.text =
                CurrencyFormatter.formatForInput(
                  transaction.destinationAmountMinor ?? transaction.amountMinor,
                  destination.currencyCode,
                );
          }

          final source = _findAccount(accounts, transaction.sourceAccountId);

          if (source != null) {
            _feeController.text = CurrencyFormatter.formatForInput(
              transaction.feeAmountMinor,
              source.currencyCode,
            );
          }
        }

        _commentController.text = transaction.comment ?? '';

        _loading = false;
      });

      _validateLoadedReferences(transaction, type, accounts, categories);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Account? _findAccount(List<AccountWithBalance> accounts, String? id) {
    if (id == null) return null;

    for (final item in accounts) {
      if (item.account.id == id) {
        return item.account;
      }
    }

    return null;
  }

  String _currencyForTransaction(
    Transaction transaction,
    List<AccountWithBalance> accounts,
  ) {
    final account = _findAccount(accounts, transaction.accountId);

    if (account != null) return account.currencyCode;

    final source = _findAccount(accounts, transaction.sourceAccountId);

    if (source != null) return source.currencyCode;

    return 'RUB';
  }

  void _validateLoadedReferences(
    Transaction transaction,
    TransactionType type,
    List<AccountWithBalance> accounts,
    List<Category> categories,
  ) {
    String? message;

    if (type == TransactionType.transfer) {
      if (_findAccount(accounts, transaction.sourceAccountId) == null ||
          _findAccount(accounts, transaction.destinationAccountId) == null) {
        message =
            'Один из счетов этой операции архивирован или недоступен. '
            'Восстановите его, чтобы редактировать перевод.';
      }
    } else {
      if (_findAccount(accounts, transaction.accountId) == null) {
        message =
            'Счёт этой операции архивирован или недоступен. '
            'Восстановите его, чтобы редактировать операцию.';
      } else if (!categories.any(
        (category) => category.id == transaction.categoryId,
      )) {
        message =
            'Категория этой операции архивирована или недоступна. '
            'Восстановите её, чтобы редактировать операцию.';
      }
    }

    if (message != null && mounted) {
      setState(() => _error = message);
    }
  }

  String get _screenTitle {
    switch (_type) {
      case TransactionType.expense:
        return 'Редактировать расход';
      case TransactionType.income:
        return 'Редактировать доход';
      case TransactionType.transfer:
        return 'Редактировать перевод';
      case TransactionType.adjustment:
        return 'Корректировка баланса';
      case null:
        return 'Редактирование';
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

  String? _validateAmount(String? value, String currencyCode) {
    if (value == null || value.trim().isEmpty) {
      return 'Введите сумму';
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
    if (_saving || _deleting || !_formKey.currentState!.validate()) {
      return;
    }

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
          throw const FormatException('Проверьте суммы перевода');
        }

        await _transactionsRepository.updateTransaction(
          id: widget.transactionId,
          sourceAccountId: source.id,
          destinationAccountId: destination.id,
          amountMinor: amountMinor,
          destinationAmountMinor: destinationAmountMinor,
          feeAmountMinor: feeAmountMinor,
          occurredAt: _occurredAt,
          comment: _commentController.text,
        );
      } else {
        final account = _selectedAccount!;

        final amountMinor = CurrencyFormatter.parseToMinorUnits(
          _amountController.text,
          account.currencyCode,
        );

        if (amountMinor == null) {
          throw const FormatException('Проверьте сумму операции');
        }

        await _transactionsRepository.updateTransaction(
          id: widget.transactionId,
          accountId: account.id,
          categoryId: _categoryId,
          amountMinor: amountMinor,
          occurredAt: _occurredAt,
          comment: _commentController.text,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);
      _showError('Не удалось сохранить изменения: $error');
    }
  }

  Future<void> _delete() async {
    if (_saving || _deleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Удалить операцию?'),
          content: const Text(
            'Операция будет удалена без возможности восстановления. '
            'Баланс соответствующего счёта или счетов будет пересчитан.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Удалить'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);

    try {
      await _transactionsRepository.deleteTransaction(widget.transactionId);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _deleting = false);
      _showError('Не удалось удалить операцию: $error');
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
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: currencyCode,
        border: const OutlineInputBorder(),
      ),
      validator: (value) => _validateAmount(value, currencyCode),
    );
  }

  Widget _buildCategoryDropdown() {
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

  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton(
          onPressed: _saving || _deleting ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Сохранить изменения'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _saving || _deleting ? null : _delete,
          icon: const Icon(Icons.delete_outline),
          label: _deleting
              ? const Text('Удаление...')
              : const Text('Удалить операцию'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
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
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.info_outline, size: 42),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Назад'),
                    ),
                  ],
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
                  _buildActionButtons(),
                ],
              ),
            ),
    );
  }
}
