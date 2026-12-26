import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/repositories/drift_audit_log_repository.dart';
import 'package:pharmacy_manager/data/repositories/drift_catalogue_repository.dart';
import 'package:pharmacy_manager/data/repositories/drift_movement_repository.dart';
import 'package:pharmacy_manager/data/repositories/drift_purchase_repository.dart';
import 'package:pharmacy_manager/data/repositories/drift_stock_report_repository.dart';
import 'package:pharmacy_manager/domain/audit/audit_entry.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/purchasing/purchase.dart';
import 'package:pharmacy_manager/domain/repositories.dart';
import 'package:pharmacy_manager/domain/stock/movement.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';
import 'package:pharmacy_manager/domain/stock/reports.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late TestClock clock;
  late DriftMovementRepository movements;
  late DriftAuditLogRepository audit;
  late DriftCatalogueRepository catalogue;
  late DriftPurchaseRepository purchases;
  late DriftStockReportRepository reports;
  final today = DateTime.utc(2026, 12, 19);

  setUp(() {
    db = openTestDatabase();
    clock = TestClock();
    final ctx = testContext(clock);
    movements = DriftMovementRepository(db, ctx);
    audit = DriftAuditLogRepository(db, ctx);
    catalogue = DriftCatalogueRepository(db, ctx, audit);
    purchases = DriftPurchaseRepository(db, ctx, movements);
    reports = DriftStockReportRepository(db, movements, audit);
  });
  tearDown(() => db.close());

  MedicineDraft panadol({
    String? id,
    int price = 250,
    int min = 60,
    List<UnitDraft>? units,
  }) => MedicineDraft(
    id: id,
    tradeNameAr: 'بنادول',
    tradeNameEn: 'Panadol',
    scientificName: 'Paracetamol',
    strength: '500 mg',
    form: 'tablet',
    baseUnit: 'tablet',
    priceIqd: Iqd(price),
    minStockBase: min,
    category: 'Pain',
    barcode: '6291100000017',
    units:
        units ??
        const [
          UnitDraft(kind: UnitKind.box, basePerUnit: 24),
          UnitDraft(kind: UnitKind.strip, basePerUnit: 12, isDefaultSale: true),
          UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
        ],
  );

  Future<({String medicineId, String boxUnitId, SaleUnit box})>
  addPanadol() async {
    final id = await catalogue.saveMedicine(panadol(), userId: 'U1');
    final box = (await catalogue.units(id)).first;
    return (medicineId: id, boxUnitId: box.id, box: box.draft.saleUnit);
  }

  PurchaseLineDraft line(
    ({String medicineId, String boxUnitId, SaleUnit box}) m, {
    int qty = 10,
    int bonus = 2,
    int cost = 6000,
    String batch = 'L1',
    DateTime? expiry,
  }) => PurchaseLineDraft(
    medicineId: m.medicineId,
    unitId: m.boxUnitId,
    unit: m.box,
    qty: qty,
    bonusQty: bonus,
    unitCost: cost,
    batchNo: batch,
    expiry: expiry ?? DateTime.utc(2027, 6, 30),
  );

  group('catalogue', () {
    test('saves a medicine with its units, largest first', () async {
      final id = await catalogue.saveMedicine(panadol(), userId: 'U1');
      final m = await catalogue.medicine(id);
      expect(m!.tradeNameEn, 'Panadol');
      expect(m.units.map((u) => u.kind), [
        UnitKind.box,
        UnitKind.strip,
        UnitKind.unit,
      ]);
      expect(m.units[1].isDefaultSale, isTrue);
    });

    test('refuses an invalid medicine', () {
      expect(
        () => catalogue.saveMedicine(panadol(units: const []), userId: 'U1'),
        throwsArgumentError,
      );
      expect(
        panadol(
          units: const [
            UnitDraft(kind: UnitKind.box, basePerUnit: 24),
            UnitDraft(kind: UnitKind.box, basePerUnit: 10),
          ],
        ).validate(),
        contains(CatalogueProblem.unitDuplicate),
      );
    });

    test(
      'editing raises the version, audits a price change and replaces units',
      () async {
        final id = await catalogue.saveMedicine(panadol(), userId: 'U1');
        final units = await catalogue.units(id);
        await catalogue.saveMedicine(
          panadol(
            id: id,
            price: 300,
            units: [units.first.draft, units.last.draft],
          ),
          userId: 'U1',
        );
        final row = await (db.select(
          db.medicines,
        )..where((m) => m.id.equals(id))).getSingle();
        expect(row.version, 2);
        expect(row.priceIqd, 300);
        expect((await catalogue.units(id)).map((u) => u.draft.kind), [
          UnitKind.box,
          UnitKind.unit,
        ]);
        final log = await audit.list(action: AuditAction.priceChange);
        expect(log.single.before, '{"price_iqd":250}');
        expect(log.single.after, '{"price_iqd":300}');
      },
    );

    test(
      'search matches Arabic variants, English, scientific name and barcode',
      () async {
        await catalogue.saveMedicine(panadol(), userId: 'U1');
        Future<int> count(String q) async =>
            (await catalogue.watchMedicines(query: q, today: today).first)
                .length;
        expect(await count('بنادول'), 1);
        expect(await count('PANAD'), 1);
        expect(await count('paracet'), 1);
        expect(await count('6291100000017'), 1);
        expect(await count('أموكسيل'), 0);
        expect(normalizeSearch('أَمُوكْسِيل'), normalizeSearch('اموكسيل'));
      },
    );

    test('search follows every change to the catalogue', () async {
      Future<List<String>> find(String q, {int? limit}) async => [
        for (final m
            in await catalogue
                .watchMedicines(query: q, limit: limit, today: today)
                .first)
          m.tradeNameEn,
      ];
      expect(await find('panadol'), isEmpty);
      final id = await catalogue.saveMedicine(panadol(), userId: 'U1');
      expect(await find('panadol'), ['Panadol']);

      await catalogue.linkBarcode(id, '6291100000999', userId: 'U1');
      expect(await find('6291100000999'), ['Panadol']);
      // The same code as a case label writes it.
      expect(await find('06291100000999'), ['Panadol']);

      await catalogue.quickAdd(
        const QuickMedicine(
          name: 'Extra Panadol',
          packPrice: Iqd(1000),
          packSize: 10,
          baseUnit: 'tablet',
        ),
        userId: 'U1',
      );
      // By name, but the best match when only some are asked for.
      expect(await find('panadol'), ['Extra Panadol', 'Panadol']);
      expect(await find('panadol', limit: 1), ['Panadol']);

      await catalogue.deleteMedicine(id, userId: 'U1');
      expect(await find('panadol'), ['Extra Panadol']);
      expect(await find('6291100000999'), isEmpty);
    });

    test('an open search follows changes', () async {
      final lengths = catalogue
          .watchMedicines(query: 'panadol', today: today)
          .map((m) => m.length);
      final seen = expectLater(lengths, emitsThrough(1));
      await catalogue.saveMedicine(panadol(), userId: 'U1');
      await seen;
    });

    test('filters low, out of stock and expiring', () async {
      final m = await addPanadol();
      Future<List<String>> names(StockFilter f) async => [
        for (final s
            in await catalogue.watchMedicines(filter: f, today: today).first)
          s.tradeNameEn,
      ];
      expect(await names(StockFilter.out), ['Panadol']);

      await purchases.receive(
        PurchaseDraft(
          supplierId: (await catalogue.addSupplier('Al-Noor')).id,
          invoiceNo: 'INV-1',
          invoiceDate: today,
          currency: Currency.iqd,
          lines: [line(m, qty: 1, bonus: 0, expiry: DateTime.utc(2027, 2, 1))],
        ),
        userId: 'U1',
      );
      expect(await names(StockFilter.out), isEmpty);
      expect(await names(StockFilter.low), ['Panadol']); // 24 < 60
      expect(await names(StockFilter.expiring), ['Panadol']); // 44 days

      final s = (await catalogue.watchMedicines(today: today).first).single;
      expect(s.stock, const Quantity(24));
      expect(s.largestUnit!.name, 'box');
      expect(s.nearestExpiry, DateTime.utc(2027, 2, 1));
    });

    test('a deleted medicine leaves the list', () async {
      final id = await catalogue.saveMedicine(panadol(), userId: 'U1');
      await catalogue.deleteMedicine(id, userId: 'U1');
      expect(await catalogue.watchMedicines(today: today).first, isEmpty);
      expect(await catalogue.medicine(id), isNull);
    });
  });

  group('receive purchase', () {
    test(
      'adds paid and bonus stock, real cost and the supplier balance',
      () async {
        final m = await addPanadol();
        final supplier = await catalogue.addSupplier(
          'Al-Noor',
          phone: '07701234567',
        );
        // 10 boxes × 6,000 + 2 free boxes = 288 tablets for 60,000 → 208.33 → 208.
        await purchases.receive(
          PurchaseDraft(
            supplierId: supplier.id,
            invoiceNo: 'INV-1',
            invoiceDate: today,
            currency: Currency.iqd,
            lines: [line(m)],
          ),
          userId: 'U1',
        );
        final b = (await catalogue.batches(m.medicineId)).single;
        expect(b.stock, const Quantity(288));
        expect(b.costPerBase, const Iqd(208));
        expect(b.supplierName, 'Al-Noor');
        expect(b.expiry, DateTime.utc(2027, 6, 30));
        expect(
          await movements.partyBalance(PartyType.supplier, supplier.id),
          const Iqd(60000),
        );

        final kinds = [
          for (final r in await db.select(db.movements).get()) r.kind,
        ];
        expect(kinds, ['purchase', 'bonus', 'purchase']);
      },
    );

    test('a dollar invoice converts at the given rate', () async {
      final m = await addPanadol();
      final supplier = await catalogue.addSupplier('Company');
      final draft = PurchaseDraft(
        supplierId: supplier.id,
        invoiceNo: 'USD-7',
        invoiceDate: today,
        currency: Currency.usd,
        rate: const ExchangeRate(146500),
        lines: [line(m, qty: 5, bonus: 0, cost: 400)], // $4.00 a box
      );
      expect(draft.totalIqd, const Iqd(29300)); // $20 × 1,465
      await purchases.receive(draft, userId: 'U1');
      final p = await db.select(db.purchases).getSingle();
      expect(p.currency, 'USD');
      expect(p.iqdPerUsdX100, 146500);
      expect(p.totalIqd, 29300);
      final b = (await catalogue.batches(m.medicineId)).single;
      expect(b.costPerBase, const Iqd(244)); // 29,300 / 120 = 244.17
    });

    test(
      'the same batch number and expiry tops up with a weighted cost',
      () async {
        final m = await addPanadol();
        final s = await catalogue.addSupplier('Al-Noor');
        PurchaseDraft inv(String no, int cost) => PurchaseDraft(
          supplierId: s.id,
          invoiceNo: no,
          invoiceDate: today,
          currency: Currency.iqd,
          lines: [line(m, qty: 1, bonus: 0, cost: cost)],
        );
        await purchases.receive(inv('A', 4800), userId: 'U1'); // 200 a tablet
        await purchases.receive(inv('B', 7200), userId: 'U1'); // 300 a tablet
        final b = (await catalogue.batches(m.medicineId)).single;
        expect(b.stock, const Quantity(48));
        expect(b.costPerBase, const Iqd(250));
      },
    );

    test('a different expiry creates a second batch', () async {
      final m = await addPanadol();
      final s = await catalogue.addSupplier('Al-Noor');
      await purchases.receive(
        PurchaseDraft(
          supplierId: s.id,
          invoiceNo: 'A',
          invoiceDate: today,
          currency: Currency.iqd,
          lines: [
            line(m, qty: 1, bonus: 0, expiry: DateTime.utc(2027, 9, 1)),
            line(
              m,
              qty: 1,
              bonus: 0,
              batch: 'L2',
              expiry: DateTime.utc(2027, 3, 1),
            ),
          ],
        ),
        userId: 'U1',
      );
      final batches = await catalogue.batches(m.medicineId);
      expect(batches.map((b) => b.batchNo), [
        'L2',
        'L1',
      ]); // earliest expiry first
    });

    test('an invalid invoice saves nothing', () async {
      final m = await addPanadol();
      final s = await catalogue.addSupplier('Al-Noor');
      final bad = PurchaseDraft(
        supplierId: s.id,
        invoiceNo: '',
        invoiceDate: today,
        currency: Currency.usd,
        lines: [line(m, qty: 0)],
      );
      expect(
        bad.validate(),
        containsAll([
          PurchaseProblem.invoiceNoRequired,
          PurchaseProblem.rateRequired,
          PurchaseProblem.qtyPositive,
        ]),
      );
      expect(() => purchases.receive(bad, userId: 'U1'), throwsArgumentError);
      expect(await db.select(db.purchases).get(), isEmpty);
    });

    test('a failure part-way rolls the whole invoice back', () async {
      final m = await addPanadol();
      final s = await catalogue.addSupplier('Al-Noor');
      final draft = PurchaseDraft(
        supplierId: s.id,
        invoiceNo: 'X',
        invoiceDate: today,
        currency: Currency.iqd,
        lines: [
          line(m),
          PurchaseLineDraft(
            medicineId: 'NO-SUCH-MEDICINE',
            unitId: m.boxUnitId,
            unit: m.box,
            qty: 1,
            unitCost: 1,
            batchNo: 'Z',
            expiry: DateTime.utc(2027),
          ),
        ],
      );
      await expectLater(
        purchases.receive(draft, userId: 'U1'),
        throwsA(anything),
      );
      expect(await db.select(db.purchases).get(), isEmpty);
      expect(await db.select(db.batches).get(), isEmpty);
      expect(await db.select(db.movements).get(), isEmpty);
    });
  });

  group('expiry and reorder', () {
    Future<String> receive(
      ({String medicineId, String boxUnitId, SaleUnit box}) m,
      SupplierRef s,
      DateTime expiry, {
      String batch = 'L1',
      int qty = 1,
    }) => purchases.receive(
      PurchaseDraft(
        supplierId: s.id,
        invoiceNo: 'I-$batch',
        invoiceDate: today,
        currency: Currency.iqd,
        lines: [line(m, qty: qty, bonus: 0, batch: batch, expiry: expiry)],
      ),
      userId: 'U1',
    );

    test('windows are cumulative and expired is separate', () async {
      final m = await addPanadol();
      final s = await catalogue.addSupplier('Al-Noor');
      await receive(m, s, DateTime.utc(2027, 1, 10), batch: 'A'); // 22 days
      await receive(m, s, DateTime.utc(2027, 2, 10), batch: 'B'); // 53 days
      await receive(m, s, DateTime.utc(2027, 3, 15), batch: 'C'); // 86 days
      await receive(m, s, DateTime.utc(2027, 8, 1), batch: 'D');
      await db
          .into(db.batches)
          .insert(
            BatchesCompanion.insert(
              id: 'OLD',
              pharmacyId: 'PHARM-1',
              deviceId: 'DEV-A',
              createdAt: 0,
              updatedAt: 0,
              medicineId: m.medicineId,
              batchNo: 'E',
              expiryDate: '2026-12-01',
              costPerBaseIqd: 100,
            ),
          );
      await movements.append([
        const NewMovement(
          kind: MovementKind.adjust,
          batchId: 'OLD',
          qtyBase: 5,
          refType: 't',
          refId: 'r',
          userId: 'U1',
        ),
      ]);

      Future<List<String>> batches(ExpiryWindow w) async => [
        for (final e in await reports.expiring(w, today: today)) e.batchNo,
      ];
      expect(await batches(ExpiryWindow.days30), ['A']);
      expect(await batches(ExpiryWindow.days60), ['A', 'B']);
      expect(await batches(ExpiryWindow.days90), ['A', 'B', 'C']);
      expect(await batches(ExpiryWindow.expired), ['E']);

      final a = (await reports.expiring(
        ExpiryWindow.days30,
        today: today,
      )).single;
      expect(a.supplierName, 'Al-Noor');
      expect(a.costAtRisk, const Iqd(24 * 250)); // 6,000 / 24 = 250 a tablet
    });

    test('writing off empties the batch and is audited', () async {
      final m = await addPanadol();
      final s = await catalogue.addSupplier('Al-Noor');
      await receive(m, s, DateTime.utc(2027, 1, 10));
      final batch = (await catalogue.batches(m.medicineId)).single;
      await reports.writeOff(batch.id, userId: 'U1');
      expect(await movements.batchStock(batch.id), Quantity.zero);
      expect(
        await reports.expiring(ExpiryWindow.days90, today: today),
        isEmpty,
      );
      final log = await audit.list(action: AuditAction.stockAdjusted);
      expect(log.single.before, '{"qty_base":24}');
      await expectLater(
        reports.writeOff(batch.id, userId: 'U1'),
        throwsStateError,
      );
    });

    test('reorder lists items below minimum with the last supplier', () async {
      final m = await addPanadol(); // min 60 tablets
      final s1 = await catalogue.addSupplier('First');
      final s2 = await catalogue.addSupplier('Second', phone: '0770');
      await receive(m, s1, DateTime.utc(2027, 5, 1), batch: 'A');
      clock.advance(const Duration(minutes: 1));
      await receive(m, s2, DateTime.utc(2027, 6, 1), batch: 'B');
      await catalogue.saveMedicine(
        panadol(
          min: 0,
          units: const [UnitDraft(kind: UnitKind.unit, basePerUnit: 1)],
        ).copyWithName('Other'),
        userId: 'U1',
      );

      final items = await reports.reorder();
      expect(items, hasLength(1));
      final r = items.single;
      expect(r.stock, const Quantity(48));
      expect(r.supplierName, 'Second');
      expect(r.supplierPhone, '0770');
      expect(r.orderUnit.name, 'box');
      expect(r.suggestedUnits, 3); // up to 120: 72 more = 3 boxes
    });
  });

  group('suggestOrder', () {
    const box = SaleUnit(name: 'box', basePerUnit: 24);
    test('fills to twice the minimum in whole units', () {
      expect(
        suggestOrder(
          stock: const Quantity(0),
          minStockBase: 60,
          orderUnit: box,
        ),
        5,
      );
      expect(
        suggestOrder(
          stock: const Quantity(59),
          minStockBase: 60,
          orderUnit: box,
        ),
        3,
      );
      expect(
        suggestOrder(
          stock: const Quantity(60),
          minStockBase: 60,
          orderUnit: box,
        ),
        0,
      );
      expect(
        suggestOrder(
          stock: const Quantity(-5),
          minStockBase: 10,
          orderUnit: box,
        ),
        1,
      );
      expect(
        suggestOrder(stock: const Quantity(0), minStockBase: 0, orderUnit: box),
        0,
      );
    });

    test('builds a WhatsApp message', () {
      final text = reorderMessage(
        pharmacyName: 'صيدلية النور',
        supplierName: 'مذخر الرافدين',
        lines: const [
          (name: 'Panadol', strength: '500 mg', qty: 3, unit: 'علبة'),
        ],
        arabic: true,
      );
      expect(text, contains('صيدلية النور'));
      expect(text, contains('• Panadol 500 mg — 3 علبة'));
    });
  });
}

extension on MedicineDraft {
  MedicineDraft copyWithName(String en) => MedicineDraft(
    tradeNameAr: tradeNameAr,
    tradeNameEn: en,
    scientificName: scientificName,
    strength: strength,
    form: form,
    baseUnit: baseUnit,
    priceIqd: priceIqd,
    minStockBase: minStockBase,
    units: units,
  );
}
