import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/ui/common/appearance_controls.dart';
import 'package:pharmacy_manager/ui/common/pharmacy_logo.dart';
import 'package:pharmacy_manager/ui/gate/app_gate.dart';
import 'package:pharmacy_manager/ui/gate/recovery_sheet.dart';
import 'package:pharmacy_manager/ui/l10n/app_localizations.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import '../support/test_app.dart';

Future<Uint8List> _picture(int w, int h) async {
  final rec = ui.PictureRecorder();
  Canvas(rec).drawRect(
    Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
    Paint()..color = Colors.black,
  );
  final img = await rec.endRecording().toImage(w, h);
  final d = await img.toByteData(format: ui.ImageByteFormat.png);
  return d!.buffer.asUint8List();
}

Widget _app(Widget home, {ThemePrefs prefs = const ThemePrefs()}) =>
    MaterialApp(
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: buildTheme(prefs, Brightness.light),
      home: home,
    );

void main() {
  testWidgets('a big logo is shrunk, a small one kept, junk refused', (
    t,
  ) async {
    await t.runAsync(() async {
      Future<(int, int)> size(Uint8List b) async {
        final codec = await ui.instantiateImageCodec(b);
        final i = (await codec.getNextFrame()).image;
        return (i.width, i.height);
      }

      expect(await size(await normalizeLogo(await _picture(1000, 500))), (
        384,
        192,
      ));
      expect(await size(await normalizeLogo(await _picture(40, 60))), (40, 60));
      await expectLater(
        normalizeLogo(Uint8List.fromList(utf8.encode('not a picture'))),
        throwsA(anything),
      );
    });
  });

  test('the recovery sheet escapes the name and leaves the password blank', () {
    for (final (code, dir) in [('ar', 'rtl'), ('en', 'ltr')]) {
      final l = lookupAppLocalizations(Locale(code));
      final html = recoverySheetHtml(
        l,
        pharmacyName: 'A & <b>B</b>',
        deviceCode: 'ABCD-EFGH',
        date: '1',
      );
      expect(html, contains('dir="$dir"'));
      expect(html, contains('A &amp; &lt;b&gt;B'));
      expect(html, contains('ABCD-EFGH'));
      expect(html, contains('<div class="line"></div>'));
    }
  });

  testWidgets('digits, language and dark mode change the preferences', (
    t,
  ) async {
    var prefs = const ThemePrefs();
    await t.pumpWidget(
      StatefulBuilder(
        builder: (_, set) => _app(
          Scaffold(
            body: AppearanceControls(
              prefs: prefs,
              onChanged: (p) => set(() => prefs = p),
            ),
          ),
          prefs: prefs,
        ),
      ),
    );
    await t.tap(find.byKey(const Key('western-digits')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('dark-mode')));
    await t.pumpAndSettle();
    expect(prefs.westernDigits, isTrue);
    expect(prefs.mode, ThemeMode.dark);
    await t.tap(find.text('English'));
    await t.pumpAndSettle();
    expect(prefs.locale.languageCode, 'en');
    expect(find.byKey(const Key('western-digits')), findsNothing);
  });

  testWidgets('printer step: the test page opens with the logo', (t) async {
    t.view.physicalSize = const Size(1400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = testServices();
    await t.runAsync(() async {
      await s.settings.write('pharmacy_name', 'Al-Noor');
      await s.savePharmacyLogo(await _picture(80, 80));
    });
    var opened = false;
    await t.pumpWidget(
      _app(PrinterStep(services: s, onOpen: () => opened = true)),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('printer-test')));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('receipt-logo')), findsOneWidget);
    expect(find.text('Al-Noor'), findsOneWidget);
    // Without a printer address, Print says so instead of failing.
    await t.tap(find.byKey(const Key('print')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.byType(TextButton).last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('setup-open')));
    expect(opened, isTrue);

    // Removing the logo leaves none.
    await t.runAsync(() async {
      await s.savePharmacyLogo(null);
      expect(await s.pharmacyLogo(), isNull);
    });
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(s.database.close);
  });

  testWidgets('the setup steps fit a phone in both languages', (t) async {
    t.view.physicalSize = const Size(360, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = testServices();
    for (final code in ['ar', 'en']) {
      final prefs = ThemePrefs(locale: Locale(code));
      await t.pumpWidget(
        _app(
          PrinterStep(services: s, onOpen: () {}),
          prefs: prefs,
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'printer step, $code');
      await t.pumpWidget(
        _app(
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(48),
              child: AppearanceControls(prefs: prefs, onChanged: (_) {}),
            ),
          ),
          prefs: prefs,
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: 'appearance, $code');
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(s.database.close);
  });
}
