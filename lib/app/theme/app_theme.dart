import 'package:material_ui/material_ui.dart';

import 'dark_theme.dart';
import 'light_theme.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light => LightTheme.data;

  static ThemeData get dark => DarkTheme.data;
}
