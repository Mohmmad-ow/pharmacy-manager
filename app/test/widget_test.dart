import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/ui/app.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

void main() {
  testWidgets('starts in Arabic, right to left', (tester) async {
    await tester.pumpWidget(const PharmacyApp());
    await tester.pumpAndSettle();
    expect(find.text('الأساس جاهز'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.text('الأساس جاهز')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('switches to English, left to right', (tester) async {
    await tester.pumpWidget(const PharmacyApp());
    await tester.pumpAndSettle();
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
    await tester.pumpWidget(
      const PharmacyApp(
        initialPrefs: ThemePrefs(
          locale: Locale('en'),
          mode: ThemeMode.dark,
          textScale: 1.2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.text('Foundations are ready'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(MediaQuery.textScalerOf(context).scale(10), closeTo(12, .001));
  });
}
