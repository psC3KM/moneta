import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final themeMode = await SettingsService.loadThemeMode();

  runApp(MonetaApp(initialThemeMode: themeMode));
}
