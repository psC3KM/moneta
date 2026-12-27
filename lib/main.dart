import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'database/app_database.dart';
import 'features/categories/repositories/categories_repository.dart';
import 'services/app_icon_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase();

  await CategoriesRepository(database).ensureDefaultCategories();

  await AppIconService.loadSelectedIcon();

  final themeMode = await SettingsService.loadThemeMode();

  runApp(MonetaApp(initialThemeMode: themeMode));
}
