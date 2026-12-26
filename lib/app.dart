import 'package:material_ui/material_ui.dart';

import 'app/navigation/main_navigation.dart';
import 'app/theme/app_theme.dart';
import 'services/settings_service.dart';

class MonetaApp extends StatefulWidget {
  const MonetaApp({required this.initialThemeMode, super.key});

  final ThemeMode initialThemeMode;

  @override
  State<MonetaApp> createState() => _MonetaAppState();
}

class _MonetaAppState extends State<MonetaApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  Future<void> _changeThemeMode(ThemeMode themeMode) async {
    setState(() {
      _themeMode = themeMode;
    });

    await SettingsService.saveThemeMode(themeMode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Moneta',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: MainNavigation(
        themeMode: _themeMode,
        onThemeModeChanged: _changeThemeMode,
      ),
    );
  }
}
