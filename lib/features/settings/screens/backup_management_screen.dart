import 'package:material_ui/material_ui.dart';

import '../widgets/settings_tile.dart';

class BackupManagementScreen extends StatelessWidget {
  const BackupManagementScreen({super.key});

  void _showPlannedFeature(
    BuildContext context, {
    required String title,
    required String description,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(
            '$description\n\n'
            'Эта функция будет реализована на следующем этапе разработки.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Понятно'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Резервные копии')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Экспорт данных',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          SettingsTile(
            icon: Icons.backup_outlined,
            title: 'Полная резервная копия',
            subtitle: 'Счета, категории, операции и настройки · JSON',
            onTap: () => _showPlannedFeature(
              context,
              title: 'Полная резервная копия',
              description:
                  'Позволит сохранить все данные Moneta в одном JSON-файле.',
            ),
          ),
          const SizedBox(height: 8),
          SettingsTile(
            icon: Icons.table_chart_outlined,
            title: 'Экспорт операций',
            subtitle: 'Сохранение списка операций · CSV',
            onTap: () => _showPlannedFeature(
              context,
              title: 'Экспорт операций',
              description:
                  'Позволит выгрузить операции в CSV-файл для просмотра '
                  'и дальнейшей обработки.',
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Восстановление данных',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          SettingsTile(
            icon: Icons.restore_outlined,
            title: 'Восстановить из копии',
            subtitle: 'Импорт данных из JSON-файла',
            onTap: () => _showPlannedFeature(
              context,
              title: 'Восстановление данных',
              description:
                  'Позволит выбрать JSON-файл и восстановить данные '
                  'из резервной копии.',
            ),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Резервные копии особенно важны при смене устройства '
                      'или переустановке приложения. До появления функций '
                      'экспорта и импорта не удаляйте данные приложения, '
                      'если хотите сохранить историю операций.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
