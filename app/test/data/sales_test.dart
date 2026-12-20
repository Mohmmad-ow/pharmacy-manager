import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/repositories/drift_pricing_repository.dart';
import 'package:pharmacy_manager/domain/audit/audit_entry.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/purchasing/purchase.dart';
import 'package:pharmacy_manager/domain/repositories.dart';
import 'package:pharmacy_manager/domain/sales/sale.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';

import '../support/test_app.dart';

/// A medicine with a box of 20 tablets and a strip of 10, at 250 a tablet.
class Med {
  Med(this.id, this.box, this.strip, this.tablet);
  final String id;
  final StoredUnit box;
  final StoredUnit strip;
  final StoredUnit tablet;
}

void main() {
  late AppServices s;
  late String supplier;
  final today = DateTime.utc(2026, 12, 19);

  setUp(() async {
    s = testServices();
    supplier = (await s.catalogue.addSupplier('مذخر')).id;
  });
  tearDown(() => s.database.close());

  Future<Med> addMed({
    String en = 'Amoxil',
    String sci = 'Amoxicillin',
    String strength = '500 mg',
    String form = 'capsule',
    String? barcode,
    int price = 250,
    Iqd? official,
  }) async {
    final id = await s.catalogue.saveMedicine(
      MedicineDraft(
        tradeNameAr: en,
        tradeNameEn: en,
        scientificName: sci,
        strength: strength,
        form: form,
        baseUnit: 'حبة',
        priceIqd: Iqd(price),
        officialPriceIqd: official,
        barcode: barcode,
        units: const [
          UnitDraft(kind: UnitKind.box, basePerUnit: 20, isDefaultSale: true),
          UnitDraft(kind: UnitKind.strip, basePerUnit: 10),
          UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
        ],
      ),
      userId: 'U1',
    );
    final u = await s.catalogue.units(id);
    return Med(id, u[0], u[1], u[2]);
  }

  /// Receives [boxes] boxes of [m] in batch [batch] expiring in [days].
  Future<void> receive(
    Med m,
    int boxes,
    String batch,
    int days, {
    Currency currency = Currency.iqd,
    ExchangeRate? rate,
  }) => s.purchases.receive(
    PurchaseDraft(
      supplierId: supplier,
      invoiceNo: 'INV-$batch',
      invoiceDate: today,
      currency: currency,
      rate: rate,
      lines: [
        PurchaseLineDraft(
          medicineId: m.id,
          unitId: m.box.id,
          unit: m.box.draft.saleUnit,
          qty: boxes,
          unitCost: currency == Currency.iqd ? 3500 : 300,
          batchNo: batch,
          expiry: today.add(Duration(days: days)),
        ),
      ],
    ),
    userId: 'U1',
  );

  CartLine line(Med m, StoredUnit u, int qty, {String? batchId, int? price}) =>
      CartLine(
        medicineId: m.id,
        nameAr: 'أموكسيل',
        nameEn: 'Amoxil',
        strength: '500 mg',
        unitId: u.id,
        unit: u.draft.saleUnit,
        qty: qty,
        price: Iqd(price ?? 250 * u.draft.basePerUnit),
        batchId: batchId,
      );

  Future<Map<String, int>> stockByBatchNo(Med m) async => {
    for (final b in await s.catalogue.batches(m.id)) b.batchNo: b.stock.base,
  };

  Future<String> sell(
    List<CartLine> lines, {
    PaymentMethod payment = PaymentMethod.cash,
    String? customerId,
    Iqd discount = Iqd.zero,
  }) => s.sales.commit(
    SaleDraft(
      lines: lines,
      payment: payment,
      customerId: customerId,
      discount: discount,
    ),
    userId: 'U1',
    today: today,
  );

  group('commit', () {
    test('takes from the batch that expires first', () async {
      final m = await addMed();
      await receive(m, 5, 'LATE', 300);
      await receive(m, 5, 'EARLY', 40);
      final id = await sell([line(m, m.box, 2)]);
      expect(await stockByBatchNo(m), {'EARLY': 60, 'LATE': 100});
      final r = await s.sales.receipt(id);
      expect(r.total, const Iqd(10000));
      expect(r.lines.single.qty, 2);
      expect(r.receiptNo, endsWith('-00001'));
    });

    test('a pinned batch is used first', () async {
      final m = await addMed();
      await receive(m, 5, 'LATE', 300);
      await receive(m, 5, 'EARLY', 40);
      final late = (await s.catalogue.batches(m.id))
          .firstWhere((b) => b.batchNo == 'LATE');
      await sell([line(m, m.box, 1, batchId: late.id)]);
      expect(await stockByBatchNo(m), {'EARLY': 100, 'LATE': 80});
    });

    test('spans batches in whole units and prints one line', () async {
      final m = await addMed();
      await receive(m, 1, 'A', 30);
      await receive(m, 5, 'B', 60);
      final id = await sell([line(m, m.box, 3)]);
      final d = (await s.sales.sale(id))!;
      expect({for (final l in d.lines) l.batchNo: l.qty}, {'A': 1, 'B': 2});
      expect((await s.sales.receipt(id)).lines.single.qty, 3);
    });

    test('never sells expired stock and saves nothing when short', () async {
      final m = await addMed();
      await receive(m, 3, 'OLD', 20);
      await receive(m, 1, 'NEW', 100);
      // Move the clock past the first batch's expiry.
      final later = today.add(const Duration(days: 30));
      await expectLater(
        s.sales.commit(
          SaleDraft(lines: [line(m, m.box, 2)]),
          userId: 'U1',
          today: later,
        ),
        throwsA(
          isA<InsufficientStock>()
              .having((e) => e.wanted, 'wanted', 2)
              .having((e) => e.available, 'available', 1),
        ),
      );
      expect(await s.database.select(s.database.sales).get(), isEmpty);
      expect(await stockByBatchNo(m), {'OLD': 60, 'NEW': 20});
    });

    test('two lines of one medicine share the stock', () async {
      final m = await addMed();
      await receive(m, 1, 'A', 30);
      await sell([line(m, m.strip, 1), line(m, m.tablet, 10)]);
      expect(await stockByBatchNo(m), {'A': 0});
      await expectLater(
        sell([line(m, m.strip, 1), line(m, m.tablet, 11)]),
        throwsA(isA<InsufficientStock>()),
      );
    });

    test('a box is never made up from two batches', () async {
      final m = await addMed();
      await receive(m, 1, 'A', 30);
      await receive(m, 1, 'B', 60);
      await sell([line(m, m.strip, 1)]); // A: 10 left
      await sell([line(m, m.box, 1)]); // must come whole from B
      expect(await stockByBatchNo(m), {'A': 10, 'B': 0});
      await expectLater(
        sell([line(m, m.box, 1)]),
        throwsA(isA<InsufficientStock>()),
      );
    });

    test('receipt numbers run per device', () async {
      final m = await addMed();
      await receive(m, 5, 'A', 60);
      final a = await sell([line(m, m.tablet, 1)]);
      final b = await sell([line(m, m.tablet, 1)]);
      expect((await s.sales.receipt(a)).receiptNo, endsWith('-00001'));
      expect((await s.sales.receipt(b)).receiptNo, endsWith('-00002'));
      final found = await s.sales.findByReceipt(
        (await s.sales.receipt(b)).receiptNo.toLowerCase(),
      );
      expect(found?.record.id, b);
    });

    test('discount lowers the total', () async {
      final m = await addMed();
      await receive(m, 5, 'A', 60);
      final id = await sell([line(m, m.box, 2)], discount: const Iqd(500));
      final r = await s.sales.receipt(id);
      expect(r.subtotal, const Iqd(10000));
      expect(r.discount, const Iqd(500));
      expect(r.total, const Iqd(9500));
    });

    test('a sale on account needs a customer and raises the balance', () async {
      final m = await addMed();
      await receive(m, 5, 'A', 60);
      expect(
        () => sell([line(m, m.box, 1)], payment: PaymentMethod.account),
        throwsArgumentError,
      );
      final c = await s.sales.addCustomer('أبو علي', phone: '0770');
      final id = await sell(
        [line(m, m.box, 1)],
        payment: PaymentMethod.account,
        customerId: c.id,
      );
      expect(await s.sales.customerBalance(c.id), const Iqd(5000));
      final r = await s.sales.receipt(id);
      expect(r.customerName, 'أبو علي');
      expect(r.customerBalance, const Iqd(5000));
    });
  });

  group('history and returns', () {
    test('lists sales newest first and filters by receipt', () async {
      final m = await addMed();
      await receive(m, 5, 'A', 60);
      await sell([line(m, m.tablet, 1)]);
      await sell([line(m, m.tablet, 2)]);
      final all = await s.sales.watchSales().first;
      expect(all.map((x) => x.receiptNo.split('-').last), ['00002', '00001']);
      final one = await s.sales.watchSales(query: '00001').first;
      expect(one, hasLength(1));
    });

    test('a partial return goes back to the original batch', () async {
      final m = await addMed();
      await receive(m, 1, 'A', 30);
      await receive(m, 5, 'B', 60);
      final id = await sell([line(m, m.box, 3)], discount: const Iqd(1500));
      final d = (await s.sales.sale(id))!;
      final a = d.lines.firstWhere((l) => l.batchNo == 'A');
      final refund = await s.sales.returnLines(
        id,
        {a.id: 1},
        toAccount: false,
        userId: 'U1',
      );
      // 5,000 less a third of the 1,500 discount.
      expect(refund, const Iqd(4500));
      expect(await stockByBatchNo(m), {'A': 20, 'B': 60});
      final after = (await s.sales.sale(id))!;
      expect(after.record.status, 'completed');
      expect(after.lines.firstWhere((l) => l.id == a.id).returnable, 0);
      final log = await s.audit.list(action: AuditAction.saleReturned);
      expect(log.single.after, contains('"refund_iqd":4500'));
    });

    test('returning everything marks the sale returned', () async {
      final m = await addMed();
      await receive(m, 5, 'A', 60);
      final id = await sell([line(m, m.box, 2)]);
      final l = (await s.sales.sale(id))!.lines.single;
      await s.sales.returnLines(id, {l.id: 1}, toAccount: false, userId: 'U1');
      expect(
        () =>
            s.sales.returnLines(id, {l.id: 2}, toAccount: false, userId: 'U1'),
        throwsArgumentError,
      );
      await s.sales.returnLines(id, {l.id: 1}, toAccount: false, userId: 'U1');
      expect((await s.sales.sale(id))!.record.status, 'returned');
      expect(await stockByBatchNo(m), {'A': 100});
    });

    test('a refund to the account lowers the balance', () async {
      final m = await addMed();
      await receive(m, 5, 'A', 60);
      final c = await s.sales.addCustomer('Sara');
      final id = await sell(
        [line(m, m.box, 2)],
        payment: PaymentMethod.account,
        customerId: c.id,
      );
      final l = (await s.sales.sale(id))!.lines.single;
      await s.sales.returnLines(id, {l.id: 1}, toAccount: true, userId: 'U1');
      expect(await s.sales.customerBalance(c.id), const Iqd(5000));
    });
  });

  group('search', () {
    test('finds by barcode and offers in-stock alternatives', () async {
      final a = await addMed(en: 'Amoxil', barcode: '111');
      final b = await addMed(en: 'Ospamox', strength: '500mg');
      final c = await addMed(en: 'Flemoxin');
      await addMed(en: 'Amoxil 250', strength: '250 mg');
      await receive(b, 1, 'B', 60);
      expect((await s.sales.findByBarcode('111', today: today))?.id, a.id);
      expect(await s.sales.findByBarcode('999', today: today), isNull);
      final alts = await s.sales.alternatives(a.id, today: today);
      // Same scientific name, strength and form, in stock; c has no stock.
      expect(alts.map((x) => x.id), [b.id]);
      expect(alts.map((x) => x.id), isNot(contains(c.id)));
    });
  });

  group('pricing', () {
    test('suggests and applies prices for a new dollar rate', () async {
      final usd = await addMed(en: 'Lipitor', price: 600);
      final local = await addMed(en: 'Local', price: 4000);
      await receive(
        usd,
        2,
        'U',
        300,
        currency: Currency.usd,
        rate: const ExchangeRate(131000),
      );
      await receive(local, 1, 'L', 300);
      final from = (await s.pricing.currentRate())!;
      expect(from, const ExchangeRate(131000));
      const to = ExchangeRate(145000);
      final items = await s.pricing.candidates(from, to);
      final u = items.firstWhere((i) => i.medicineId == usd.id);
      final l = items.firstWhere((i) => i.medicineId == local.id);
      expect(u.boughtInUsd, isTrue);
      expect(l.boughtInUsd, isFalse);
      // 600 × 1450/1310 = 664 → 650 (prices under 1,000 round to 50).
      expect(u.suggested, const Iqd(650));
      // 4000 × 1450/1310 = 4427 → 4500.
      expect(l.suggested, const Iqd(4500));

      await s.pricing.apply(from, to, {usd.id: u.suggested}, userId: 'U1');
      expect((await s.catalogue.medicine(usd.id))!.priceIqd, const Iqd(650));
      expect((await s.catalogue.medicine(local.id))!.priceIqd, const Iqd(4000));
      expect(await s.pricing.currentRate(), to);
      expect(await s.settings.read(usdRateSetting), '145000');
      expect(await s.audit.list(action: AuditAction.priceChange), hasLength(1));
      expect(
        await s.audit.list(action: AuditAction.exchangeRateChange),
        hasLength(1),
      );
    });
  });

  test('50 sales in a row leave stock matching a hand count', () async {
    final m = await addMed();
    await receive(m, 20, 'A', 60); // 400 tablets
    await receive(m, 20, 'B', 200); // 400 tablets
    var sold = 0;
    for (var i = 0; i < 50; i++) {
      final u = [m.box, m.strip, m.tablet][i % 3];
      final qty = 1 + i % 2;
      await sell([line(m, u, qty)]);
      sold += u.draft.basePerUnit * qty;
    }
    final stock = await s.movements.medicineStock(m.id);
    expect(stock, Quantity(800 - sold));
    final byBatch = await stockByBatchNo(m);
    expect(byBatch.values.reduce((a, b) => a + b), 800 - sold);
    // First-expiring batch is used up before the later one is touched.
    expect(byBatch['A'], lessThan(byBatch['B']!));
    expect(await s.sales.watchSales().first, hasLength(50));
  });
}
