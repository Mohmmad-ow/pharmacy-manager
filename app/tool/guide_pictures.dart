// Pictures for the Arabic user guide (docs/guide), taken from the real
// screens with made-up data. Run it again after a screen changes:
//
//   flutter test tool/guide_pictures.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/dev/demo_seed.dart';
import 'package:pharmacy_manager/domain/sales/sale.dart';
import 'package:pharmacy_manager/security/vault.dart';
import 'package:pharmacy_manager/ui/app.dart';
import 'package:pharmacy_manager/ui/gate/app_gate.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';
import 'package:pharmacy_manager/ui/theme/prefs_store.dart';

import '../test/support/fake_scanner.dart';
import '../test/support/test_app.dart';

const _out = '../docs/guide/images';
const _phone = Size(411, 820);
const _pc = Size(1280, 760);

/// Tests draw text as boxes until the bundled fonts are loaded.
Future<void> _loadFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final x in f['fonts'] as List) {
      loader.addFont(rootBundle.load((x as Map)['asset'] as String));
    }
    await loader.load();
  }
  // Codes use the device's fixed-width font, which tests do not have.
  await (FontLoader(
        'monospace',
      )..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf')))
      .load();
}

final _screen = GlobalKey();

Future<void> _settle(WidgetTester t) async {
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await t.pumpAndSettle();
}

Future<void> _save(WidgetTester t, String name) async {
  final box =
      _screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await box.toImage(pixelRatio: 1.5);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(png!.buffer.asUint8List());
  });
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await _settle(t);
  await t.tap(f);
  await _settle(t);
}

Future<void> _type(WidgetTester t, String key, String text) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.enterText(f, text);
  FocusManager.instance.primaryFocus?.unfocus();
  await _settle(t);
}

void _size(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// A made-up pharmacy that has been open for a while.
Future<AppServices> _pharmacy(WidgetTester t, Size size) async {
  _size(t, size);
  final s = testServices();
  await t.runAsync(() async {
    await s.settings.write('pharmacy_name', 'صيدلية الشفاء');
    await seedDemoData(
      catalogue: s.catalogue,
      purchases: s.purchases,
      settings: s.settings,
      today: s.today,
      userId: s.userId,
    );
    final all = await s.catalogue.watchMedicines(today: s.today).first;
    final inStock = all.where((m) => !m.isOut).toList();
    final a = await s.sales.addCustomer('أبو علي', phone: '07701234567');
    final b = await s.sales.addCustomer('أم حسين', phone: '07801234567');
    for (final (i, m) in inStock.take(7).indexed) {
      final u = (await s.catalogue.units(m.id)).last;
      final customer = i == 2 ? a : (i == 4 ? b : null);
      await s.sales.commit(
        SaleDraft(
          lines: [
            CartLine(
              medicineId: m.id,
              nameAr: m.tradeNameAr,
              nameEn: m.tradeNameEn,
              strength: m.strength,
              unitId: u.id,
              unit: u.draft.saleUnit,
              qty: 1 + i % 3,
              price: m.priceIqd,
            ),
          ],
          payment: customer == null
              ? PaymentMethod.cash
              : PaymentMethod.account,
          customerId: customer?.id,
        ),
        userId: s.userId,
        today: s.today,
      );
    }
  });
  addTearDown(() async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(s.database.close);
  });
  await t.pumpWidget(
    RepaintBoundary(
      key: _screen,
      child: PharmacyApp(services: s, initialPrefs: const ThemePrefs()),
    ),
  );
  await _settle(t);
  return s;
}

/// Tests draw shadows as black outlines; pictures need the real ones.
void _pictures(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      debugDisableShadows = false;
      try {
        await body(t);
      } finally {
        debugDisableShadows = true;
      }
    });

/// Opens a page from the menu.
Future<void> _go(WidgetTester t, String title) async {
  if (t.view.physicalSize.width < 900) {
    t.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await _settle(t);
  }
  final item = find.widgetWithText(ListTile, title).first;
  await t.ensureVisible(item);
  await t.tap(item);
  await _settle(t);
}

Finder _common() => find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> && k.value.startsWith('common-');
});

void main() {
  setUpAll(_loadFonts);

  _pictures('activation', (t) async {
    useFakeScanner(); // shows the camera buttons
    _size(t, _phone);
    final dir = await t.runAsync(
      () => Directory.systemTemp.createTemp('guide'),
    );
    final vault = Vault(dir!, fingerprint: () async => 'guide');
    await t.runAsync(vault.identity);
    await t.pumpWidget(
      RepaintBoundary(
        key: _screen,
        child: AppGate(
          vault: vault,
          prefs: PrefsStore(File('${dir.path}/prefs.json')),
          initialPrefs: const ThemePrefs(),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    await _save(t, 'activation');
    await t.runAsync(() => dir.delete(recursive: true));
  });

  _pictures('phone', (t) async {
    useFakeScanner(); // shows the camera buttons
    await _pharmacy(t, _phone);
    await t.tap(_common().at(0));
    await _settle(t);
    await t.tap(_common().at(1));
    await _settle(t);
    await _tap(t, 'cash-25000');
    await _save(t, 'sell-phone');
    await _tap(t, 'complete-sale');
    await t.pump(const Duration(seconds: 6));
    await _settle(t);
    await _save(t, 'receipt');
    await t.tap(find.text('إغلاق'));
    await _settle(t);

    await _go(t, 'اليوم');
    await _save(t, 'today');
    await _go(t, 'المبيعات والمرتجعات');
    await t.tap(find.byIcon(Icons.receipt_outlined).at(2));
    await _settle(t);
    await _tap(t, 'return-items');
    await _tap(t, 'ret-plus-0');
    await _save(t, 'return');
    await t.tap(find.text('إلغاء'));
    await _settle(t);
    await t.tap(find.byType(BackButton));
    await _settle(t);

    await _go(t, 'الأدوية والمخزون');
    await _save(t, 'stock');
    await _go(t, 'قائمة الانتهاء');
    await _save(t, 'expiry');
    await _go(t, 'قائمة الطلب');
    await _save(t, 'reorder');
    await _go(t, 'الحسابات');
    await _tap(t, 'tab-customers');
    await t.tap(find.text('أبو علي'));
    await _settle(t);
    await _save(t, 'customer');
    await t.tap(find.byType(BackButton));
    await _settle(t);

    await _go(t, 'الإعدادات');
    await t.dragUntilVisible(
      find.byKey(const Key('open-labels')),
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await _tap(t, 'open-labels');
    await _type(t, 'label-medicine', 'أموكسيل');
    await _type(t, 'label-dose', 'كبسولة واحدة');
    await t.tap(find.text('ثلاث مرات في اليوم'));
    await _tap(t, 'food-after');
    await _type(t, 'label-days', '7');
    await _tap(t, 'label-print');
    await _save(t, 'label');
  });

  _pictures('PC', (t) async {
    final s = await _pharmacy(t, _pc);
    for (final i in [0, 1, 2]) {
      await t.tap(_common().at(i));
      await _settle(t);
    }
    await _tap(t, 'cash-25000');
    await _save(t, 'sell-pc');

    await _go(t, 'استلام بضاعة');
    await t.tap(find.byKey(const Key('supplier-picker')));
    await _settle(t);
    final supplier = (await t.runAsync(s.catalogue.suppliers))!.first;
    await t.tap(find.text(supplier.name).last);
    await _settle(t);
    await _type(t, 'invoice-no', '1045');
    await _tap(t, 'pick-medicine-0');
    await t.tap(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(ListTile),
          )
          .first,
    );
    await _settle(t);
    await _type(t, 'qty-0', '10');
    await _type(t, 'bonus-0', '2');
    await _type(t, 'cost-0', '3000');
    await _type(t, 'batch-0', 'B2271');
    await _tap(t, 'expiry-0');
    await t.tap(find.text('حسنًا'));
    await _settle(t);
    await _save(t, 'receive');

    await _go(t, 'المصاريف وإغلاق اليوم');
    final cash = (await t.runAsync(() => s.closes.summary(s.today)))!;
    await _type(t, 'counted-cash', '${cash.expectedCash.value - 500}');
    await _save(t, 'close');
  });
}
