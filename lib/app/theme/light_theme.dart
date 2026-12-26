import 'package:material_ui/material_ui.dart';

class DarkTheme {
  DarkTheme._();

  static final ThemeData data = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF8EBAA5),
      brightness: Brightness.dark,
    ),
    scaffoldBackgroundColor: const Color(0xFF191F1C),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Color(0xFF191F1C),
      foregroundColor: Color(0xFFE9EEE9),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Color(0xFF191F1C),
      indicatorColor: Color(0xFF354A3F),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF8EBAA5),
      foregroundColor: Color(0xFF17211B),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF252D28),
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
  );
}
