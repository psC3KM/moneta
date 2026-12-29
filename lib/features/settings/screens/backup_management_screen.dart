import 'package:material_ui/material_ui.dart';

import '../../../database/app_database.dart';
import '../../../services/backup/backup_service.dart';
import '../../../services/backup/json_backup_service.dart';
import '../widgets/settings_tile.dart';

class BackupManagementScreen extends StatefulWidget {
  const BackupManagementScreen({super.key});

  @override
  State<BackupManagementScreen> createState() => _BackupManagementScreenState();
}

class _BackupManagementScreenState extends State<BackupManagementScreen> {
  late final AppDatabase _database;
  late final BackupService _backupService;
  late final JsonBackupService _jsonBackupService;

  bool _isBusy = false;

  @override
  void initState() {
    super.initState();

    _database = AppDatabase();
    _backupService = BackupService(_database);
    _jsonBackupService = JsonBackupService(_database);
  }

  @override
  void dispose() {
    _database.close();
    super.dispose();
  }

  Future<void> _exportJson() async {
    await _runAction(() async {
      final saved = await _backupService.exportJsonBackup();

      if (!mounted) return;

      _showMessage(
        saved
            ? 'Резервная копия сохранена.'
            : 'Сохранение резервной копии отменено.',
      );
    });
  }

  Future<void> _exportCsv() async {
    await _runAction(() async {
      final saved = await _backupService.exportCsv();

      if (!mounted) return;

      _showMessage(
        saved ? 'Экспорт операций завершён.' : 'Экспорт операций отменён.',
      );
    });
  }

  Future<void> _restoreBackup() async {
    await _runAction(() async {
      final content = await _backupService.pickJsonBackup();

      if (content == null) return;

      final preview = _jsonBackupService.validateBackup(content);

      if (!mounted) return;

      final confirmed = await _confirmRestore(preview);

      if (!mounted || confirmed != true) return;

      // Перед заменой базы обязательно сохраняем её текущее состояние.
      final safetyContent = await _jsonBackupService.createBackup();

      final safetySaved = await _backupService.saveSafetyBackup(safetyContent);

      if (!mounted) return;

      if (!safetySaved) {
        _showMessage(
          'Восстановление отменено: защитная копия не была сохранена.',
        );
        return;
      }

      final restored = await _jsonBackupService.restoreBackup(content);

      if (!mounted) return;

      _showMessage(
        'Данные восстановлены. '
        'Счетов: ${restored.accountsCount}, '
        'категорий: ${restored.categoriesCount}, '
        'операций: ${restored.transactionsCount}. '
        'Тема применится после перезапуска приложения, '
        'иконка приложения восстановлена.',
      );
    });
  }

  Future<bool?> _confirmRestore(BackupRestoreSummary preview) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Восстановить данные?'),
          content: Text(
            'Содержимое текущей базы будет полностью заменено данными '
            'из выбранной копии.\n\n'
            'В резервной копии:\n'
            '• Счетов: ${preview.accountsCount}\n'
            '• Категорий: ${preview.categoriesCount}\n'
            '• Операций: ${preview.transactionsCount}\n\n'
            'Перед восстановлением приложение предложит сохранить '
            'защитную копию текущих данных. Объединение данных '
            'не поддерживается.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Продолжить'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _runAction(Future<void> Function() action) async {
    if (_isBusy) return;

    setState(() {
      _isBusy = true;
    });

    try {
      await action();
    } catch (error) {
      if (mounted) {
        _showMessage('Не удалось выполнить действие: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Резервные копии')),
      body: Stack(
        children: [
          AbsorbPointer(
            absorbing: _isBusy,
            child: ListView(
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
                  subtitle: 'Счета, категории, операции, порядок счетов и настройки · JSON',
                  onTap: _isBusy ? null : _exportJson,
                ),
                const SizedBox(height: 8),
                SettingsTile(
                  icon: Icons.table_chart_outlined,
                  title: 'Экспорт операций',
                  subtitle: 'Сохранение списка операций · CSV',
                  onTap: _isBusy ? null : _exportCsv,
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
                  onTap: _isBusy ? null : _restoreBackup,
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
                            'При восстановлении текущие данные полностью '
                            'заменяются. Перед этим необходимо сохранить '
                            'защитную копию. Храните резервные копии отдельно '
                            'от устройства, чтобы не потерять их при его '
                            'повреждении или утере.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isBusy)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
