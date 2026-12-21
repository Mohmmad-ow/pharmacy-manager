// M1 "done when": a purchase invoice entered on the device shows correct
// stock and expiry per batch.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import '../support/test_app.dart';

const en = ThemePrefs(locale: Locale('en'));

Future<void> enter(WidgetTester t, String label, String text) async {
  await t.enterText(find.widgetWithText(TextFormField, label), text);
}

void main() {
  testWidgets('add a medicine, receive an invoice, see stock and expiry', (
    t,
  ) async {
    final s = await pumpApp(t, prefs: en);
    await t.tap(find.text('Medicines & stock'));
    await t.pumpAndSettle();

    // Add a medicine through the form.
    await t.tap(find.text('Add medicine'));
    await t.pumpAndSettle();
    await enter(t, 'Trade name (English)', 'Panadol');
    await enter(t, 'Scientific name', 'Paracetamol');
    await enter(t, 'Strength', '500 mg');
    await enter(t, 'Base unit (e.g. tablet, ml)', 'tablet');
    await enter(t, 'Minimum stock, in base units', '100');
    await enter(t, 'Selling price per base unit (IQD)', '250');
    // First unit row is the box; its size is empty by default.
    await t.enterText(
      find.widgetWithText(TextFormField, 'Base units in one').first,
      '24',
    );
    await t.tap(find.byKey(const Key('medicine-save')));
    await t.pumpAndSettle();
    expect(find.textContaining('Panadol', findRichText: true), findsOneWidget);
    expect(find.text('Out of stock'), findsWidgets);

    // Receive an invoice.
    await t.tap(find.text('Receive stock').first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('New supplier'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Supplier name'),
      'Al-Rafidain',
    );
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('invoice-no')), 'INV-100');

    await t.tap(find.byKey(const Key('pick-medicine-0')));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Panadol').last);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('qty-0')), '2');
    await t.enterText(find.byKey(const Key('bonus-0')), '1');
    await t.enterText(find.byKey(const Key('cost-0')), '4800');
    await t.enterText(find.byKey(const Key('batch-0')), 'B-77');
    await t.tap(find.byKey(const Key('expiry-0')));
    await t.pumpAndSettle();
    await t.tap(find.text('OK'));
    await t.pumpAndSettle();

    // 2 boxes × 4,800 over 72 tablets = 133.33 → 133 a tablet.
    expect(find.text('Real cost IQD 133 per tablet'), findsOneWidget);
    await t.tap(find.byKey(const Key('save-invoice')));
    await t.pumpAndSettle();
    expect(find.text('Invoice saved. Stock updated.'), findsOneWidget);

    // Stock and expiry per batch.
    final batches = await t.runAsync(() async {
      final m = (await s.catalogue.watchMedicines(today: s.today).first).single;
      return s.catalogue.batches(m.id);
    });
    expect(batches!.single.stock, const Quantity(72));
    expect(batches.single.batchNo, 'B-77');
    expect(batches.single.expiry, DateTime.utc(2027, 12, 19));
    expect(batches.single.costPerBase, const Iqd(133));
    expect(batches.single.supplierName, 'Al-Rafidain');

    await t.tap(find.text('Medicines & stock'));
    await t.pumpAndSettle();
    expect(find.text('3 box'), findsOneWidget);
    expect(find.text('Low'), findsWidgets); // 72 < 100

    await t.tap(find.textContaining('Panadol', findRichText: true));
    await t.pumpAndSettle();
    await t.tap(find.text('Batches'));
    await t.pumpAndSettle();
    expect(find.text('B-77'), findsOneWidget);
    expect(find.text('Dec 19, 2027'), findsOneWidget);

    // Coming back from editing reloads the details without an error.
    await t.tap(find.byIcon(Icons.edit_outlined));
    await t.pumpAndSettle();
    await t.pageBack();
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
  });

  testWidgets('reorder groups by supplier and builds the message', (t) async {
    final s = testServices();
    final id = await s.catalogue.saveMedicine(
      const MedicineDraft(
        tradeNameAr: 'بنادول',
        tradeNameEn: 'Panadol',
        scientificName: 'Paracetamol',
        strength: '500 mg',
        form: 'tablet',
        baseUnit: 'tablet',
        priceIqd: Iqd(250),
        minStockBase: 48,
        units: [UnitDraft(kind: UnitKind.box, basePerUnit: 24)],
      ),
      userId: 'owner',
    );
    expect(id, isNotEmpty);
    await pumpApp(t, prefs: en, services: s);
    await t.tap(find.text('Reorder list'));
    await t.pumpAndSettle();
    expect(find.text('No supplier yet'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Order'), findsOneWidget);
    expect(find.text('4'), findsOneWidget); // up to 96 tablets = 4 boxes
    await t.tap(find.text('Send order'));
    await t.pumpAndSettle();
    expect(find.textContaining('• Panadol 500 mg — 4 box'), findsOneWidget);
  });

  testWidgets('expiry list is empty without stock', (t) async {
    await pumpApp(t, prefs: en);
    await t.tap(find.text('Expiry list'));
    await t.pumpAndSettle();
    expect(find.text('Nothing expires in this period'), findsOneWidget);
    await t.tap(find.text('Expired'));
    await t.pumpAndSettle();
    expect(find.text('Nothing expires in this period'), findsOneWidget);
  });
}
