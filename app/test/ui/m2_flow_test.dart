// M2 "done when": sales go through the counter, print, and stock matches.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/purchasing/purchase.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import '../support/test_app.dart';

const en = ThemePrefs(locale: Locale('en'));

/// Adds a medicine (box of 20, strip of 10, at 250 a tablet) with [boxes]
/// boxes in stock, outside the widget tree.
Future<String> stock(
  WidgetTester t,
  AppServices s, {
  required String name,
  String sci = 'Amoxicillin',
  String? barcode,
  int boxes = 5,
  int minStock = 0,
}) async {
  late String id;
  await t.runAsync(() async {
    id = await s.catalogue.saveMedicine(
      MedicineDraft(
        tradeNameAr: name,
        tradeNameEn: name,
        scientificName: sci,
        strength: '500 mg',
        form: 'capsule',
        baseUnit: 'capsule',
        priceIqd: const Iqd(250),
        officialPriceIqd: const Iqd(250),
        barcode: barcode,
        minStockBase: minStock,
        units: const [
          UnitDraft(kind: UnitKind.box, basePerUnit: 20, isDefaultSale: true),
          UnitDraft(kind: UnitKind.strip, basePerUnit: 10),
          UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
        ],
      ),
      userId: 'owner',
    );
    if (boxes == 0) return;
    final suppliers = await s.catalogue.suppliers();
    final supplier = suppliers.isEmpty
        ? await s.catalogue.addSupplier('Dijla')
        : suppliers.first;
    final box = (await s.catalogue.units(id)).first;
    await s.purchases.receive(
      PurchaseDraft(
        supplierId: supplier.id,
        invoiceNo: 'INV-$name',
        invoiceDate: s.today,
        currency: Currency.iqd,
        lines: [
          PurchaseLineDraft(
            medicineId: id,
            unitId: box.id,
            unit: box.draft.saleUnit,
            qty: boxes,
            unitCost: 3500,
            batchNo: 'B-$name',
            expiry: s.today.add(const Duration(days: 200)),
          ),
        ],
      ),
      userId: 'owner',
    );
  });
  return id;
}

Future<Quantity> stockOf(WidgetTester t, AppServices s, String id) async {
  late Quantity q;
  await t.runAsync(() async => q = await s.movements.medicineStock(id));
  return q;
}

Future<void> settle(WidgetTester t) async {
  // Database work runs on real async; give it time, then let frames settle.
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('sell two boxes, print preview, then return one', (t) async {
    final s = testServices();
    final id = await stock(t, s, name: 'Amoxil', barcode: '6291000000011');
    await pumpApp(t, prefs: en, services: s);

    // A keyboard-wedge scanner types the barcode and presses Enter.
    await t.enterText(find.byKey(const Key('sell-search')), '6291000000011');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    expect(find.textContaining('Amoxil', findRichText: true), findsWidgets);
    await t.tap(find.byKey(const Key('line-plus-0')));
    await t.pump();
    expect(find.text('IQD 10,000'), findsWidgets);

    await t.tap(find.byKey(const Key('complete-sale')));
    await settle(t);
    // The receipt preview opens after the sale is saved.
    expect(find.byKey(const Key('print')), findsOneWidget);
    expect(find.text('Thank you. Get well soon.'), findsOneWidget);
    await t.tap(find.text('Close'));
    await settle(t);
    expect(await stockOf(t, s, id), const Quantity(60));

    // Return one box from the sale history.
    await t.tap(find.text('Sales & returns'));
    await settle(t);
    await t.tap(find.byType(ListTile).last);
    await settle(t);
    await t.tap(find.byKey(const Key('return-items')));
    await settle(t);
    await t.tap(find.byKey(const Key('ret-plus-0')));
    await t.pump();
    expect(find.text('IQD 5,000'), findsWidgets);
    await t.tap(find.byKey(const Key('confirm-return')));
    await settle(t);
    expect(find.textContaining('Refund IQD 5,000'), findsOneWidget);
    expect(await stockOf(t, s, id), const Quantity(80));
    await settle(t);
    expect(find.textContaining('1 of 2 returned'), findsOneWidget);
  });

  testWidgets('out of stock offers an alternative', (t) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil', boxes: 0);
    final alt = await stock(t, s, name: 'Ospamox');
    await pumpApp(t, prefs: en, services: s);

    await t.enterText(find.byKey(const Key('sell-search')), 'amoxil');
    await settle(t);
    expect(find.text('Out of stock'), findsOneWidget);
    await t.tap(find.textContaining('Amoxil', findRichText: true).first);
    await settle(t);
    await t.tap(find.byKey(Key('alt-$alt')));
    await settle(t);
    expect(find.textContaining('Ospamox', findRichText: true), findsWidgets);
    expect(find.byKey(const Key('line-qty-0')), findsOneWidget);
  });

  testWidgets('a price above the official one asks before selling', (t) async {
    final s = testServices();
    final id = await stock(t, s, name: 'Amoxil');
    await pumpApp(t, prefs: en, services: s);

    await t.enterText(find.byKey(const Key('sell-search')), 'amoxil');
    await settle(t);
    await t.tap(find.textContaining('Amoxil', findRichText: true).first);
    await settle(t);
    await t.tap(find.byKey(const Key('line-price-0')));
    await settle(t);
    await t.enterText(find.byKey(const Key('number-input')), '6000');
    await t.tap(find.text('Save'));
    await settle(t);
    expect(find.textContaining('Above the official price'), findsOneWidget);

    await t.tap(find.byKey(const Key('complete-sale')));
    await settle(t);
    expect(find.text('Sell anyway'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(await stockOf(t, s, id), const Quantity(100));
  });

  testWidgets('sale history with no sales says so', (t) async {
    await pumpApp(t, prefs: en);
    await t.tap(find.text('Sales & returns'));
    await settle(t);
    expect(find.text('No sales yet'), findsOneWidget);
  });
}
