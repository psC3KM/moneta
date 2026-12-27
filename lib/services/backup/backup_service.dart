import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../database/app_database.dart';
import 'csv_export_service.dart';
import 'json_backup_service.dart';

class BackupService {
  BackupService(this.database);

  final AppDatabase database;

  Future<bool> exportJsonBackup() async {
    final content = await JsonBackupService(database).createBackup();

    final result = await FilePicker.saveFile(
      dialogTitle: 'Сохранить резервную копию Moneta',
      fileName: 'moneta_backup.json',
      mimeType: 'application/json',
      bytes: Uint8List.fromList(utf8.encode(content)),
    );

    return result != null;
  }

  Future<bool> exportCsv() async {
    final content = await CsvExportService(database).exportTransactions();

    final result = await FilePicker.saveFile(
      dialogTitle: 'Экспортировать операции Moneta',
      fileName: 'moneta_transactions.csv',
      mimeType: 'text/csv',
      bytes: Uint8List.fromList(utf8.encode(content)),
    );

    return result != null;
  }

  Future<String?> pickJsonBackup() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Выберите резервную копию Moneta',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );

    if (file == null) return null;

    final bytes = await file.readAsBytes();

    try {
      return utf8.decode(bytes);
    } on FormatException {
      throw const FormatException(
        'Файл не является корректным текстовым JSON в кодировке UTF-8.',
      );
    }
  }

  Future<bool> saveSafetyBackup(String content) async {
    final now = DateTime.now();
    final timestamp = [
      now.year.toString().padLeft(4, '0'),
      now.month.toString().padLeft(2, '0'),
      now.day.toString().padLeft(2, '0'),
      '_',
      now.hour.toString().padLeft(2, '0'),
      now.minute.toString().padLeft(2, '0'),
      now.second.toString().padLeft(2, '0'),
    ].join();

    final result = await FilePicker.saveFile(
      dialogTitle: 'Сохранить защитную копию перед восстановлением',
      fileName: 'moneta_safety_backup_$timestamp.json',
      mimeType: 'application/json',
      bytes: Uint8List.fromList(utf8.encode(content)),
    );

    return result != null;
  }
}
