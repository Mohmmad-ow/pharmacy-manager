// Order templates, what runs out first, and the counter's common items.
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/purchasing/purchase.dart';
import 'package:pharmacy_manager/domain/sales/quick_sale.dart';
import 'package:pharmacy_manager/domain/sales/sale.dart';
import 'package:pharmacy_manager/domain/stock/orders.dart';

import '../support/test_app.dart';

void main() {
  late AppServices s;
  setUp(() => s = testServices());
  tearDown(() => s.database.close());

  /// A medicine at 100 a tablet in boxes of 10, with [tablets] in stock.
  Future<String> medicine(
    String name, {
    String sci = 'Something rare',
    int min = 0,
    int tablets = 0,
    int days = 200,
  }) async {
    final id = await s.catalogue.saveMedicine(
      MedicineDraft(
        tradeNameAr: name,
        tradeNameEn: name,
        scientificName: sci,
        strength: '1 mg',
        form: 'tablet',
        baseUnit: 'tablet',
        priceIqd: const Iqd(100),
        minStockBase: min,
        units: const [
          UnitDraft(kind: UnitKind.box, basePerUnit: 10, isDefaultSale: true),
          UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
        ],
      ),
      userId: 'owner',
    );
    if (tablets > 0) {
      final unit = (await s.catalogue.units(id)).last;
      final supplier = await s.catalogue.addSupplier('S-$name');
      await s.purchases.receive(
        PurchaseDraft(
          supplierId: supplier.id,
          invoiceNo: 'I-$name',
          invoiceDate: s.today,
          currency: Currency.iqd,
          lines: [
            PurchaseLineDraft(
              medicineId: id,
              unitId: unit.id,
              unit: unit.draft.saleUnit,
              qty: tablets,
              unitCost: 50,
              batchNo: 'B-$name',
              expiry: s.today.add(Duration(days: days)),
            ),
          ],
        ),
        userId: 'owner',
      );
    }
    return id;
  }

  Future<void> sell(String id, String name) async {
    final unit = (await s.catalogue.units(id)).last;
    await s.sales.commit(
      SaleDraft(
        lines: [
          CartLine(
            medicineId: id,
            nameAr: name,
            nameEn: name,
            strength: '1 mg',
            unitId: unit.id,
            unit: unit.draft.saleUnit,
            qty: 1,
            price: const Iqd(100),
          ),
        ],
      ),
      userId: 'owner',
      today: s.today,
    );
  }

  test('the reorder list starts with what runs out first', () async {
    await medicine('Half', min: 40, tablets: 20);
    await medicine('Nearly', min: 100, tablets: 90);
    await medicine('Out', min: 10);
    await medicine('Tenth', min: 100, tablets: 10);
    await medicine('Enough', min: 10, tablets: 50);
    expect((await s.reports.reorder()).map((x) => x.nameEn), [
      'Out',
      'Tenth',
      'Half',
      'Nearly',
    ]);
  });

  test('templates keep medicines, typed items and their order', () async {
    final a = await medicine('A', min: 10, tablets: 4);
    final b = await medicine('B');
    final supplier = await s.catalogue.addSupplier('Dijla');
    OrderLine line(String id, String n, int qty) =>
        OrderLine(medicineId: id, nameAr: n, nameEn: n, qty: qty, unit: 'box');
    final id = await s.orders.save(
      OrderTemplate(
        name: ' Weekly ',
        supplierId: supplier.id,
        lines: [
          line(b, 'B', 2),
          const OrderLine.text('Gauze', qty: 5),
          line(a, 'A', 3),
        ],
      ),
    );
    var t = (await s.orders.templates()).single;
    expect(t.name, 'Weekly');
    expect(t.supplierName, 'Dijla');
    expect(t.lines.map((x) => (x.nameEn, x.qty)), [
      ('B', 2),
      ('Gauze', 5),
      ('A', 3),
    ]);
    expect(t.lines[1].medicineId, isNull);
    expect(t.lines[2].stock.base, 4);
    expect(t.lines[2].isLow, isTrue);

    // Editing replaces the lines and leaves none behind.
    await s.orders.save(
      OrderTemplate(id: id, name: 'Monthly', lines: [line(a, 'A', 1)]),
    );
    t = (await s.orders.templates()).single;
    expect((t.id, t.name, t.supplierId), (id, 'Monthly', null));
    expect(t.lines.map((x) => x.nameEn), ['A']);

    await s.orders.delete(id);
    expect(await s.orders.templates(), isEmpty);
    expect(
      () => s.orders.save(const OrderTemplate(name: 'Empty', lines: [])),
      throwsArgumentError,
    );
  });

  test('common items: everyday medicines first, then what sells', () async {
    final rare = await medicine('Aaa', tablets: 50);
    await medicine('Panadol', sci: 'Paracetamol', tablets: 50);
    await medicine('Gone', sci: 'Ibuprofen');
    await medicine('Old', sci: 'Amoxicillin', tablets: 50, days: 1);
    Future<List<String>> names({int plusDays = 0}) async => [
      for (final x in await s.catalogue.commonItems(
        today: s.today.add(Duration(days: plusDays)),
      ))
        x.medicine.tradeNameEn,
    ];

    // Nothing sold yet: the usual ones lead; nothing that cannot be sold.
    expect(await names(), ['Panadol', 'Old', 'Aaa']);
    expect(await names(plusDays: 2), ['Panadol', 'Aaa']);

    await sell(rare, 'Aaa');
    final items = await s.catalogue.commonItems(today: s.today);
    expect(items.first.medicine.tradeNameEn, 'Aaa');
    expect(items.first.timesSold, 1);
    expect(items.first.unit.kind, UnitKind.box);
    // Sales from long ago no longer count.
    expect((await names(plusDays: 120)).first, 'Panadol');
  });

  test('likely cash is the price, then round sums', () {
    expect(likelyCash(const Iqd(8750)).map((x) => x.value), [
      8750,
      9000,
      10000,
      25000,
    ]);
    expect(likelyCash(const Iqd(25000)).map((x) => x.value), [
      25000,
      30000,
      50000,
    ]);
    expect(likelyCash(Iqd.zero), isEmpty);
  });
}
