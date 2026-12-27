
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moneta/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Moneta opens and displays main navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MonetaApp(initialThemeMode: ThemeMode.system),
    );

    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Операции'), findsWidgets);
    expect(find.text('Счета'), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.byTooltip('Добавить операцию'), findsOneWidget);

    await tester.tap(find.byTooltip('Добавить операцию'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Расход'), findsOneWidget);
    expect(find.text('Доход'), findsOneWidget);
    expect(find.text('Перевод между счетами'), findsOneWidget);
  });
}
