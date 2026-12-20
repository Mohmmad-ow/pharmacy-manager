import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import 'support/test_app.dart';

void main() {
  testWidgets('starts in Arabic, right to left, on the stock screen', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('لا توجد أدوية بعد'), findsOneWidget);
    final dir = Directionality.of(
      tester.element(find.text('لا توجد أدوية بعد')),
    );
    expect(dir, TextDirection.rtl);
  });

  testWidgets('switches to English, left to right', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('الإعدادات').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Language'))),
      TextDirection.ltr,
    );
  });

  testWidgets('dark mode and large text apply', (tester) async {
    await pumpApp(
      tester,
      prefs: const ThemePrefs(
        locale: Locale('en'),
        mode: ThemeMode.dark,
        textScale: 1.2,
      ),
    );
    final context = tester.element(find.text('No medicines yet'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(12, .001));
  });

  testWidgets('phone width uses a drawer', (tester) async {
    await pumpApp(
      tester,
      prefs: const ThemePrefs(locale: Locale('en')),
      size: const Size(400, 800),
    );
    expect(find.text('Expiry list'), findsNothing);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    expect(find.text('Expiry list'), findsOneWidget);
  });
}
