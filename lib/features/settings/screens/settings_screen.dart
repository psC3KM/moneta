import 'package:material_ui/material_ui.dart';

import '../../categories/screens/categories_screen.dart';
import 'about_screen.dart';
import 'app_icon_screen.dart';
import 'backup_management_screen.dart';
import '../widgets/settings_tile.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.themeMode,
    required this.onThemeModeChanged,
    super.key,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildSectionTitle(context, 'Внешний вид'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Тема приложения'),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.settings_suggest_outlined),
                        label: Text('Система'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Светлая'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Тёмная'),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) {
                      onThemeModeChanged(selection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        SettingsTile(
          icon: Icons.app_settings_alt_outlined,
          title: 'Иконка приложения',
          subtitle: 'Выбор значка Moneta',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AppIconScreen()),
            );
          },
        ),
        const SizedBox(height: 28),
        _buildSectionTitle(context, 'Управление'),
        SettingsTile(
          icon: Icons.category_outlined,
          title: 'Категории',
          subtitle: 'Расходы и доходы',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const CategoriesScreen()),
            );
          },
        ),
        const SizedBox(height: 8),
        SettingsTile(
          icon: Icons.backup_outlined,
          title: 'Резервные копии',
          subtitle: 'Экспорт и восстановление данных',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BackupManagementScreen(),
              ),
            );
          },
        ),
        const SizedBox(height: 28),
        _buildSectionTitle(context, 'Приложение'),
        SettingsTile(
          icon: Icons.info_outline,
          title: 'О Moneta',
          subtitle: 'Информация о приложении',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
            );
          },
        ),
      ],
    );
  }
}
