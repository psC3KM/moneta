import 'package:material_ui/material_ui.dart';

import '../../../core/constants/currency_constants.dart';
import '../../../core/enums/account_type.dart';
import '../../../core/enums/transaction_type.dart';
import '../../../database/app_database.dart';
import '../../transactions/repositories/transactions_repository.dart';
import '../repositories/accounts_repository.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  late final AppDatabase _database;
  late final AccountsRepository _repository;

  bool _isLoading = true;
  String? _error;
  List<AccountWithBalance> _accounts = [];
  Map<String, int> _totalBalances = {};

  @override
  void initState() {
    super.initState();
    _database = AppDatabase();
    _repository = AccountsRepository(_database);
    _loadAccounts();
  }

  @override
  void dispose() {
    _database.close();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final accounts = await _repository.getActiveAccounts();
      final totalBalances = await _repository.getTotalBalancesByCurrency();

      if (!mounted) return;

      setState(() {
        _accounts = accounts;
        _totalBalances = totalBalances;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openAccountForm([AccountWithBalance? item]) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: _AccountFormSheet(
          repository: _repository,
          account: item?.account,
        ),
      ),
    );

    if (changed == true) {
      await _loadAccounts();
    }
  }

  Future<void> _openArchived() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ArchivedAccountsScreen(repository: _repository),
      ),
    );

    await _loadAccounts();
  }

  Future<void> _openDetails(AccountWithBalance item) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _AccountDetailsScreen(
          database: _database,
          accountId: item.account.id,
          onChanged: _loadAccounts,
        ),
      ),
    );

    await _loadAccounts();
  }

  Future<void> _reorderActiveAccounts(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;

    final reordered = List<AccountWithBalance>.of(_accounts);

    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);

    setState(() => _accounts = reordered);

    try {
      await _repository.reorderAccounts(
        reordered.map((item) => item.account.id).toList(),
        archived: false,
      );
    } catch (error) {
      await _loadAccounts();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось изменить порядок счетов: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Счета'),
        actions: [
          IconButton(
            tooltip: 'Архив счетов',
            onPressed: _openArchived,
            icon: const Icon(Icons.archive_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAccountForm(),
        icon: const Icon(Icons.add),
        label: const Text('Добавить счёт'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadAccounts,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: _loadAccounts)
            : CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (_accounts.isEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _TotalsCard(totals: _totalBalances),
                          const SizedBox(height: 20),
                          const SizedBox(height: 90),
                          const Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 54,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Нет активных счетов',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Добавьте карту, наличные или накопительный '
                            'счёт, чтобы начать учитывать деньги.',
                            textAlign: TextAlign.center,
                          ),
                        ]),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _TotalsCard(totals: _totalBalances),
                          const SizedBox(height: 20),
                          Text('Мои счета', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 10),
                        ]),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      sliver: SliverReorderableList(
                        itemCount: _accounts.length,
                        onReorderItem: _reorderActiveAccounts,
                        itemBuilder: (context, index) {
                          final item = _accounts[index];

                          return ReorderableDelayedDragStartListener(
                            key: ValueKey(item.account.id),
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _AccountCard(
                                item: item,
                                onTap: () => _openDetails(item),
                                onEdit: () => _openAccountForm(item),
                                onArchive: () => _archive(item.account),
                                onDelete: () => _deleteOrArchive(item.account),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Future<void> _archive(Account account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Архивировать счёт?'),
        content: Text(
          '«${account.name}» будет скрыт из активного списка. '
          'История и баланс сохранятся. '
          'Счёт можно будет восстановить в любой момент.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('В архив'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.archiveAccount(account.id);
      await _loadAccounts();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать счёт: $error')),
      );
    }
  }

  Future<void> _deleteOrArchive(Account account) async {
    try {
      final hasTransactions = await _repository.hasTransactions(account.id);
      if (!mounted) return;

      if (hasTransactions) {
        final shouldArchive = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('У счёта есть операции'),
            content: Text(
              '«${account.name}» нельзя удалить, поскольку с ним связана '
              'история операций. Вместо этого можно архивировать счёт. '
              'История и баланс сохранятся.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Архивировать'),
              ),
            ],
          ),
        );

        if (shouldArchive != true) return;
        await _repository.archiveAccount(account.id);
        await _loadAccounts();

        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Счёт перемещён в архив')));
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Удалить пустой счёт?'),
          content: Text(
            'Счёт «${account.name}» будет удалён без возможности '
            'восстановления.',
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
        ),
      );

      if (confirmed != true) return;
      await _repository.deleteAccount(account.id);
      await _loadAccounts();

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Счёт удалён')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось удалить или архивировать счёт: $error'),
        ),
      );
    }
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.totals});

  final Map<String, int> totals;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Всего на счетах',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (totals.isEmpty)
              const Text('Нет счетов, включённых в общий баланс')
            else
              for (final entry in totals.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        entry.key,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      Text(
                        _formatMinor(entry.value, entry.key),
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 4),
            Text(
              'Суммы показаны отдельно по каждой валюте, без конвертации.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onArchive,
    required this.onDelete,
  });

  final AccountWithBalance item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onArchive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final account = item.account;
    final type = AccountType.fromDatabaseValue(account.type);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              CircleAvatar(child: Icon(_accountIcon(type))),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_accountTypeName(type)} · ${account.currencyCode}'
                      '${account.includeInTotal ? '' : ' · Не в общем балансе'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatMinor(item.balanceMinor, account.currencyCode),
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Действия со счётом',
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'archive') onArchive();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Редактировать')),
                  PopupMenuItem(value: 'archive', child: Text('В архив')),
                  PopupMenuItem(value: 'delete', child: Text('Удалить')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountFormSheet extends StatefulWidget {
  const _AccountFormSheet({required this.repository, this.account});

  final AccountsRepository repository;
  final Account? account;

  @override
  State<_AccountFormSheet> createState() => _AccountFormSheetState();
}

class _AccountFormSheetState extends State<_AccountFormSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _currencyController;
  late final TextEditingController _balanceController;

  late AccountType _type;
  late bool _includeInTotal;

  bool _saving = false;

  bool get _isEditing => widget.account != null;

  @override
  void initState() {
    super.initState();

    final account = widget.account;

    _nameController = TextEditingController(text: account?.name ?? '');

    _currencyController = TextEditingController(
      text: account?.currencyCode ?? 'RUB',
    );

    _balanceController = TextEditingController(
      text: account == null
          ? '0'
          : _minorToInput(account.initialBalanceMinor, account.currencyCode),
    );

    _type = account == null
        ? AccountType.card
        : AccountType.fromDatabaseValue(account.type);

    _includeInTotal = account?.includeInTotal ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _currencyController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                _isEditing ? 'Редактировать счёт' : 'Новый счёт',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Название счёта',
                  hintText: 'Например, Основная карта',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Введите название'
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<AccountType>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Тип счёта',
                  border: OutlineInputBorder(),
                ),
                items: AccountType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(_accountTypeName(type)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _type = value);
                  }
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _currencyController,
                enabled: !_isEditing,
                textCapitalization: TextCapitalization.characters,
                maxLength: 3,
                decoration: const InputDecoration(
                  labelText: 'Валюта (код ISO)',
                  hintText: 'RUB',
                  counterText: '',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  final currency = value?.trim() ?? '';

                  return RegExp(r'^[A-Za-z]{3}$').hasMatch(currency)
                      ? null
                      : 'Введите трёхбуквенный код валюты';
                },
              ),
              const SizedBox(height: 14),
              if (!_isEditing)
                TextFormField(
                  controller: _balanceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Начальный баланс',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parsed = _parseAmount(
                      value ?? '',
                      _currencyController.text,
                    );

                    return parsed == null ? 'Введите корректную сумму' : null;
                  },
                ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Учитывать в общем балансе'),
                value: _includeInTotal,
                onChanged: (value) {
                  setState(() => _includeInTotal = value);
                },
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEditing ? 'Сохранить' : 'Создать счёт'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final name = _nameController.text.trim();

      if (_isEditing) {
        await widget.repository.updateAccount(
          id: widget.account!.id,
          name: name,
          type: _type,
          includeInTotal: _includeInTotal,
        );
      } else {
        final currency = _currencyController.text.trim().toUpperCase();
        final amount = _parseAmount(_balanceController.text, currency);

        if (amount == null) {
          throw const FormatException('Некорректный начальный баланс');
        }

        await widget.repository.createAccount(
          name: name,
          type: _type,
          currencyCode: currency,
          initialBalanceMinor: amount,
          includeInTotal: _includeInTotal,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить счёт: $error')),
      );
    }
  }
}

class _AccountDetailsScreen extends StatefulWidget {
  const _AccountDetailsScreen({
    required this.database,
    required this.accountId,
    required this.onChanged,
  });

  final AppDatabase database;
  final String accountId;
  final VoidCallback onChanged;

  @override
  State<_AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<_AccountDetailsScreen> {
  late final AccountsRepository _accountsRepository;
  late final TransactionsRepository _transactionsRepository;

  Account? _account;
  int _balance = 0;
  List<Transaction> _transactions = [];

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _accountsRepository = AccountsRepository(widget.database);
    _transactionsRepository = TransactionsRepository(widget.database);

    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final account = await _accountsRepository.getAccountById(
        widget.accountId,
      );

      final balance = await _accountsRepository.calculateBalance(
        widget.accountId,
      );

      final transactions = await _transactionsRepository
          .getTransactionsForAccount(widget.accountId);

      if (!mounted) return;

      setState(() {
        _account = account;
        _balance = balance;
        _transactions = transactions;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openBalanceAdjustment(Account account) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _BalanceAdjustmentDialog(
        account: account,
        currentBalanceMinor: _balance,
        repository: _transactionsRepository,
      ),
    );

    if (saved != true || !mounted) return;

    await _load();
    widget.onChanged();

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Баланс скорректирован')));
  }

  @override
  Widget build(BuildContext context) {
    final account = _account;

    return Scaffold(
      appBar: AppBar(title: Text(account?.name ?? 'Счёт')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorState(message: _error!, onRetry: _load)
          : account == null
          ? const Center(child: Text('Счёт не найден'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _accountTypeName(
                            AccountType.fromDatabaseValue(account.type),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatMinor(_balance, account.currencyCode),
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Начальный баланс: '
                          '${_formatMinor(account.initialBalanceMinor, account.currencyCode)}',
                        ),
                        Text(
                          account.includeInTotal
                              ? 'Учитывается в общем балансе'
                              : 'Не учитывается в общем балансе',
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: account.isArchived
                                ? null
                                : () => _openBalanceAdjustment(account),
                            icon: const Icon(Icons.tune),
                            label: const Text('Корректировка баланса'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'История операций',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (_transactions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'Операций пока нет. История появится здесь '
                      'после добавления расходов, доходов и переводов.',
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final transaction in _transactions)
                    _TransactionHistoryTile(
                      transaction: transaction,
                      account: account,
                    ),
              ],
            ),
    );
  }
}

class _BalanceAdjustmentDialog extends StatefulWidget {
  const _BalanceAdjustmentDialog({
    required this.account,
    required this.currentBalanceMinor,
    required this.repository,
  });

  final Account account;
  final int currentBalanceMinor;
  final TransactionsRepository repository;

  @override
  State<_BalanceAdjustmentDialog> createState() =>
      _BalanceAdjustmentDialogState();
}

class _BalanceAdjustmentDialogState extends State<_BalanceAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _balanceController;
  final _commentController = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    final current = widget.currentBalanceMinor;
    final value = _minorToInput(current.abs(), widget.account.currencyCode);

    _balanceController = TextEditingController(
      text: current < 0 ? '-$value' : value,
    );
  }

  @override
  void dispose() {
    _balanceController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  int? _parseBalance(String input) {
    var normalized = input
        .trim()
        .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
        .replaceAll(',', '.');

    if (normalized.isEmpty) return null;

    var sign = 1;

    if (normalized.startsWith('-')) {
      sign = -1;
      normalized = normalized.substring(1);
    } else if (normalized.startsWith('+')) {
      normalized = normalized.substring(1);
    }

    if (normalized.isEmpty) return null;

    final digits = CurrencyConstants.fractionDigitsFor(
      widget.account.currencyCode.toUpperCase(),
    );

    final pattern = digits == 0
        ? RegExp(r'^\d+$')
        : RegExp('^\\d+(?:\\.\\d{1,$digits})?\$');

    if (!pattern.hasMatch(normalized)) return null;

    final parts = normalized.split('.');
    final whole = int.tryParse(parts.first);

    if (whole == null) return null;

    final multiplier = _currencyMultiplier(digits);
    const maxAmount = 9000000000000000;

    if (whole > maxAmount ~/ multiplier) return null;

    final fraction = parts.length > 1
        ? int.tryParse(parts[1].padRight(digits, '0')) ?? 0
        : 0;

    final result = whole * multiplier + fraction;

    if (result > maxAmount) return null;

    return result * sign;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final newBalance = _parseBalance(_balanceController.text);

    if (newBalance == null) return;

    final difference = newBalance - widget.currentBalanceMinor;

    if (difference == 0) {
      setState(() => _error = 'Баланс не изменился.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.repository.createBalanceAdjustment(
        accountId: widget.account.id,
        amountMinor: difference,
        occurredAt: DateTime.now(),
        comment: _commentController.text,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _saving = false;
        _error = 'Не удалось скорректировать баланс: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Корректировка баланса'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Текущий остаток: '
                '${_formatMinor(widget.currentBalanceMinor, widget.account.currencyCode)}',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _balanceController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Новый остаток',
                  suffixText: widget.account.currencyCode,
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  return _parseBalance(value ?? '') == null
                      ? 'Введите корректную сумму'
                      : null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _commentController,
                maxLength: 200,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Комментарий (необязательно)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Будет записана только разница между текущим и новым остатком. '
                'Старые операции и начальный баланс не изменятся.',
                style: Theme.of(context).textTheme.bodySmall,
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

class _TransactionHistoryTile extends StatelessWidget {
  const _TransactionHistoryTile({
    required this.transaction,
    required this.account,
  });

  final Transaction transaction;
  final Account account;

  @override
  Widget build(BuildContext context) {
    final type = TransactionType.fromDatabaseValue(transaction.type);

    final isTransfer = type == TransactionType.transfer;
    final isIncome = type == TransactionType.income;
    final isAdjustment = type == TransactionType.adjustment;

    final isOutgoing = isTransfer
        ? transaction.sourceAccountId == account.id
        : !isIncome && !isAdjustment;

    final amount = isTransfer && !isOutgoing
        ? (transaction.destinationAmountMinor ?? transaction.amountMinor)
        : transaction.amountMinor;

    final signed = isAdjustment
        ? transaction.amountMinor
        : isOutgoing
        ? -amount
        : amount;

    final title = isAdjustment
        ? 'Корректировка баланса'
        : isTransfer
        ? (isOutgoing ? 'Перевод отправлен' : 'Перевод получен')
        : isIncome
        ? 'Доход'
        : 'Расход';

    final date = transaction.occurredAt.toLocal();

    final dateText =
        '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.year}';

    final feeText = isTransfer && isOutgoing && transaction.feeAmountMinor > 0
        ? ' · Комиссия: '
              '${_formatMinor(transaction.feeAmountMinor, account.currencyCode)}'
        : '';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        child: Icon(
          isAdjustment
              ? Icons.tune
              : isTransfer
              ? Icons.swap_horiz
              : isIncome
              ? Icons.south_west
              : Icons.north_east,
        ),
      ),
      title: Text(
        transaction.comment?.trim().isNotEmpty == true
            ? transaction.comment!
            : title,
      ),
      subtitle: Text('$title · $dateText$feeText'),
      trailing: Text(
        '${signed > 0 ? '+' : ''}'
        '${_formatMinor(signed, account.currencyCode)}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: signed >= 0
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _ArchivedAccountsScreen extends StatefulWidget {
  const _ArchivedAccountsScreen({required this.repository});

  final AccountsRepository repository;

  @override
  State<_ArchivedAccountsScreen> createState() =>
      _ArchivedAccountsScreenState();
}

class _ArchivedAccountsScreenState extends State<_ArchivedAccountsScreen> {
  List<AccountWithBalance> _accounts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final accounts = await widget.repository.getArchivedAccounts();
      if (!mounted) return;

      setState(() {
        _accounts = accounts;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _reorderArchivedAccounts(int oldIndex, int newIndex) async {
    if (oldIndex == newIndex) return;

    final reordered = List<AccountWithBalance>.of(_accounts);

    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);

    setState(() => _accounts = reordered);

    try {
      await widget.repository.reorderAccounts(
        reordered.map((item) => item.account.id).toList(),
        archived: true,
      );
    } catch (error) {
      await _load();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось изменить порядок счетов: $error')),
      );
    }
  }

  Future<void> _restore(AccountWithBalance item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Восстановить счёт?'),
        content: Text(
          '«${item.account.name}» снова появится в активном списке.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Восстановить'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await widget.repository.unarchiveAccount(item.account.id);
      if (mounted) await _load();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось восстановить счёт: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Архив счетов')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorState(message: _error!, onRetry: _load)
          : _accounts.isEmpty
          ? const Center(child: Text('Архив пуст'))
          : CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  sliver: SliverReorderableList(
                    itemCount: _accounts.length,
                    onReorderItem: _reorderArchivedAccounts,
                    itemBuilder: (context, index) {
                      final item = _accounts[index];
                      final type = AccountType.fromDatabaseValue(
                        item.account.type,
                      );

                      return ReorderableDelayedDragStartListener(
                        key: ValueKey(item.account.id),
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.archive_outlined),
                              ),
                              title: Text(item.account.name),
                              subtitle: Text(
                                '${_accountTypeName(type)} · '
                                '${item.account.currencyCode}',
                              ),
                              trailing: IconButton(
                                tooltip: 'Восстановить счёт',
                                icon: const Icon(Icons.unarchive_outlined),
                                onPressed: () => _restore(item),
                              ),
                            ),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 42),
            const SizedBox(height: 12),
            const Text('Не удалось загрузить данные'),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _accountIcon(AccountType type) {
  switch (type) {
    case AccountType.card:
      return Icons.credit_card;
    case AccountType.cash:
      return Icons.payments_outlined;
    case AccountType.savings:
      return Icons.savings_outlined;
    case AccountType.other:
      return Icons.account_balance_wallet_outlined;
  }
}

String _accountTypeName(AccountType type) {
  switch (type) {
    case AccountType.card:
      return 'Банковская карта';
    case AccountType.cash:
      return 'Наличные';
    case AccountType.savings:
      return 'Накопительный счёт';
    case AccountType.other:
      return 'Другой счёт';
  }
}

int? _parseAmount(String input, String currencyCode) {
  final normalized = input.trim().replaceAll(' ', '').replaceAll(',', '.');

  if (normalized.isEmpty) return null;

  final digits = CurrencyConstants.fractionDigitsFor(
    currencyCode.trim().toUpperCase(),
  );

  final pattern = digits == 0
      ? RegExp(r'^\d+$')
      : RegExp('^\\d+(?:\\.\\d{1,$digits})?\$');

  if (!pattern.hasMatch(normalized)) return null;

  final parts = normalized.split('.');
  final whole = int.tryParse(parts.first);

  if (whole == null) return null;

  final multiplier = _currencyMultiplier(digits);

  if (whole > 9000000000000000 ~/ multiplier) {
    return null;
  }

  final fraction = parts.length > 1
      ? int.tryParse(parts[1].padRight(digits, '0')) ?? 0
      : 0;

  final result = whole * multiplier + fraction;

  if (result > 9000000000000000) return null;

  return result;
}

int _currencyMultiplier(int digits) {
  switch (digits) {
    case 0:
      return 1;
    case 2:
      return 100;
    case 3:
      return 1000;
    default:
      throw ArgumentError.value(
        digits,
        'digits',
        'Неподдерживаемое количество знаков после запятой',
      );
  }
}

String _minorToInput(int amount, String currencyCode) {
  final digits = CurrencyConstants.fractionDigitsFor(currencyCode);
  final multiplier = _currencyMultiplier(digits);

  return (amount / multiplier).toStringAsFixed(digits);
}

String _formatMinor(int amount, String currencyCode) {
  final digits = CurrencyConstants.fractionDigitsFor(currencyCode);
  final multiplier = _currencyMultiplier(digits);

  final value = (amount.abs() / multiplier).toStringAsFixed(digits);
  final parts = value.split('.');

  final integer = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ' ',
  );

  final sign = amount < 0 ? '−' : '';

  return '$sign$integer'
      '${digits > 0 ? ',${parts.last}' : ''} '
      '$currencyCode';
}
