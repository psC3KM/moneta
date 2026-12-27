import 'package:material_ui/material_ui.dart';

import '../../features/accounts/screens/accounts_screen.dart';
import '../../features/operations/screens/operations_screen.dart';
import '../../features/settings/screens/settings_screen.dart';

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

  static const List<String> _titles = ['Операции', 'Счета', 'Настройки'];

  Future<void> _showAddOptions() async {
    final selectedType = await showModalBottomSheet<String>(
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
                  onTap: () => Navigator.pop(sheetContext, 'Расход'),
                ),
                ListTile(
                  leading: const Icon(Icons.arrow_downward),
                  title: const Text('Доход'),
                  onTap: () => Navigator.pop(sheetContext, 'Доход'),
                ),
                ListTile(
                  leading: const Icon(Icons.swap_horiz),
                  title: const Text('Перевод между счетами'),
                  onTap: () => Navigator.pop(sheetContext, 'Перевод'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted || selectedType == null) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Форма «$selectedType» будет подключена в функциональном блоке операций.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_selectedIndex])),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            const OperationsScreen(),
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
