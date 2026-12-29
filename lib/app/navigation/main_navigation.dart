import 'package:material_ui/material_ui.dart';

import '../../core/enums/transaction_type.dart';
import '../../features/accounts/screens/accounts_screen.dart';
import '../../features/operations/screens/operations_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/transactions/screens/add_transaction_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final GlobalKey<OperationsScreenState> _operationsScreenKey =
      GlobalKey<OperationsScreenState>();

  static const List<String> _titles = ['Операции', 'Счета', 'Настройки'];

  Future<void> _showAddOptions() async {
    final selectedType = await showModalBottomSheet<TransactionType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.arrow_upward),
                  title: const Text('Расход'),
                  onTap: () {
                    Navigator.pop(sheetContext, TransactionType.expense);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.arrow_downward),
                  title: const Text('Доход'),
                  onTap: () {
                    Navigator.pop(sheetContext, TransactionType.income);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.swap_horiz),
                  title: const Text('Перевод между счетами'),
                  onTap: () {
                    Navigator.pop(sheetContext, TransactionType.transfer);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selectedType == null) return;

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(type: selectedType),
      ),
    );

    if (!mounted || result != true) return;

    if (selectedType != TransactionType.transfer) {
      await _operationsScreenKey.currentState?.reload();
    }

    if (!mounted) return;

    final message = switch (selectedType) {
      TransactionType.expense => 'Расход сохранён',
      TransactionType.income => 'Доход сохранён',
      TransactionType.transfer => 'Перевод сохранён',
      TransactionType.adjustment => 'Баланс скорректирован',
    };

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_selectedIndex])),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            OperationsScreen(key: _operationsScreenKey),
            const AccountsScreen(),
            SettingsScreen(
              themeMode: widget.themeMode,
              onThemeModeChanged: widget.onThemeModeChanged,
            ),
          ],
        ),
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: _showAddOptions,
              tooltip: 'Добавить операцию',
              child: const Icon(Icons.add),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Операции',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Счета',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Настройки',
          ),
        ],
      ),
    );
  }
}
