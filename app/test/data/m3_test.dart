import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/repositories/drift_day_close_repository.dart';
import 'package:pharmacy_manager/domain/accounts/accounts.dart';
import 'package:pharmacy_manager/domain/audit/audit_entry.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/close/day_close.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/purchasing/purchase.dart';
import 'package:pharmacy_manager/domain/repositories.dart';
import 'package:pharmacy_manager/domain/sales/sale.dart';
import 'package:pharmacy_manager/domain/stock/movement.dart';
import 'package:pharmacy_manager/domain/users/users.dart';

import '../support/test_app.dart';

void main() {
  late AppServices s;
  late String supplier;
  final today = DateTime.utc(2026, 12, 19);

  setUp(() async {
    s = testServices();
    supplier = (await s.catalogue.addSupplier('مذخر الرافدين')).id;
  });
  tearDown(() => s.database.close());

  /// A box of 20 at 250 a tablet; boxes cost 3,500 (175 a tablet).
  Future<(String, List<StoredUnit>)> med({
    String name = 'Amoxil',
    String sci = 'Amoxicillin',
    String? barcode,
  }) async {
    final id = await s.catalogue.saveMedicine(
      MedicineDraft(
        tradeNameAr: name,
        tradeNameEn: name,
        scientificName: sci,
        strength: '500 mg',
        form: 'capsule',
        baseUnit: 'حبة',
        priceIqd: const Iqd(250),
        barcode: barcode,
        units: const [
          UnitDraft(kind: UnitKind.box, basePerUnit: 20, isDefaultSale: true),
          UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
        ],
      ),
      userId: 'owner',
    );
    return (id, await s.catalogue.units(id));
  }

  Future<String> receive(String medId, StoredUnit box, int boxes) =>
      s.purchases.receive(
        PurchaseDraft(
          supplierId: supplier,
          invoiceNo: 'INV-7',
          invoiceDate: today,
          currency: Currency.iqd,
          lines: [
            PurchaseLineDraft(
              medicineId: medId,
              unitId: box.id,
              unit: box.draft.saleUnit,
              qty: boxes,
              unitCost: 3500,
              batchNo: 'B1',
              expiry: today.add(const Duration(days: 300)),
            ),
          ],
        ),
        userId: 'owner',
      );

  Future<String> sell(
    String medId,
    StoredUnit u,
    int qty, {
    PaymentMethod payment = PaymentMethod.cash,
    String? customerId,
    Iqd discount = Iqd.zero,
  }) => s.sales.commit(
    SaleDraft(
      lines: [
        CartLine(
          medicineId: medId,
          nameAr: 'أموكسيل',
          nameEn: 'Amoxil',
          strength: '500 mg',
          unitId: u.id,
          unit: u.draft.saleUnit,
          qty: qty,
          price: Iqd(250 * u.draft.basePerUnit),
        ),
      ],
      payment: payment,
      customerId: customerId,
      discount: discount,
    ),
    userId: 'owner',
    today: today,
  );

  group('quick add (F25)', () {
    test('adds an incomplete medicine sold whole or by unit', () async {
      final whole = await s.catalogue.quickAdd(
        const QuickMedicine(
          name: 'بنادول',
          packPrice: Iqd(3000),
          barcode: '6291100000012',
          baseUnit: 'علبة',
        ),
        userId: 'owner',
      );
      final m = (await s.catalogue.medicine(whole))!;
      expect(m.tradeNameAr, 'بنادول');
      expect(m.tradeNameEn, '');
      expect(m.priceIqd, const Iqd(3000));
      expect(m.units.single.basePerUnit, 1);

      final split = await s.catalogue.quickAdd(
        const QuickMedicine(name: 'Brufen', packPrice: Iqd(5000), packSize: 30),
        userId: 'owner',
      );
      final b = (await s.catalogue.medicine(split))!;
      expect(b.tradeNameEn, 'Brufen');
      expect(b.priceIqd, const Iqd(167)); // 5000 / 30, rounded
      expect(b.units.map((u) => (u.kind, u.basePerUnit, u.priceIqd)), [
        (UnitKind.box, 30, const Iqd(5000)),
        (UnitKind.unit, 1, null),
      ]);

      final needs = await s.catalogue
          .watchMedicines(filter: StockFilter.needsDetails, today: today)
          .first;
      expect(needs.map((x) => x.id), unorderedEquals([whole, split]));
      expect(await s.catalogue.watchNeedsDetailsCount().first, 2);
    });

    test('packs on hand go in as a batch and can be sold', () async {
      final id = await s.catalogue.quickAdd(
        QuickMedicine(
          name: 'Brufen',
          packPrice: const Iqd(5000),
          packSize: 10,
          packsOnHand: 3,
          expiry: today.add(const Duration(days: 400)),
          costPerPack: const Iqd(3000),
          batchNo: 'BR-1',
        ),
        userId: 'owner',
      );
      final batches = await s.catalogue.batches(id);
      expect(batches.single.batchNo, 'BR-1');
      expect(batches.single.stock.base, 30);
      expect(batches.single.costPerBase, const Iqd(300));
      final units = await s.catalogue.units(id);
      await sell(id, units.first, 1); // one pack
      expect((await s.movements.medicineStock(id)).base, 20);
      final audit = await s.audit.list(action: AuditAction.stockAdjusted);
      expect(audit.single.entityId, batches.single.id);

      // Without a cost the pack price is used; no batch number shows "—".
      final other = await s.catalogue.quickAdd(
        QuickMedicine(
          name: 'Fevadol',
          packPrice: const Iqd(2000),
          packsOnHand: 2,
          expiry: today.add(const Duration(days: 300)),
        ),
        userId: 'owner',
      );
      final b = (await s.catalogue.batches(other)).single;
      expect(b.costPerBase, const Iqd(2000));
      expect(b.batchNo, '—');
    });

    test('packs on hand need an expiry date', () async {
      expect(
        () => s.catalogue.quickAdd(
          const QuickMedicine(name: 'X', packPrice: Iqd(1000), packsOnHand: 2),
          userId: 'owner',
        ),
        throwsArgumentError,
      );
    });

    test('filling the details clears the flag', () async {
      final id = await s.catalogue.quickAdd(
        const QuickMedicine(name: 'Brufen', packPrice: Iqd(5000)),
        userId: 'owner',
      );
      final m = (await s.catalogue.medicine(id))!;
      await s.catalogue.saveMedicine(
        MedicineDraft(
          id: id,
          tradeNameAr: 'بروفين',
          tradeNameEn: m.tradeNameEn,
          scientificName: 'Ibuprofen',
          strength: '400 mg',
          form: 'tablet',
          baseUnit: m.baseUnit,
          priceIqd: m.priceIqd,
          units: m.units,
        ),
        userId: 'owner',
      );
      expect(await s.catalogue.watchNeedsDetailsCount().first, 0);
    });

    test('a barcode already in use is refused', () async {
      await med(barcode: '6291100000012');
      expect(
        () => s.catalogue.quickAdd(
          const QuickMedicine(
            name: 'X',
            packPrice: Iqd(1000),
            barcode: '06291100000012',
          ),
          userId: 'owner',
        ),
        throwsStateError,
      );
    });

    test('incomplete medicines are not offered as alternatives', () async {
      final (a, au) = await med();
      final (b, bu) = await med(name: 'Ospamox');
      await receive(b, bu.first, 1);
      final q = await s.catalogue.quickAdd(
        const QuickMedicine(name: 'Amoxi', packPrice: Iqd(1000)),
        userId: 'owner',
      );
      final alts = await s.sales.alternatives(a, today: today);
      expect(alts.map((x) => x.id), [b]);
      expect(alts.any((x) => x.id == q), isFalse);
      expect(au, isNotEmpty);
    });
  });

  group('barcodes (D19)', () {
    test('a linked code is found next time, also as GTIN-14', () async {
      final (id, _) = await med(barcode: '6291100000012');
      await s.catalogue.linkBarcode(id, '6291100000021', userId: 'owner');
      // Linking the main code again does nothing.
      await s.catalogue.linkBarcode(id, '06291100000012', userId: 'owner');

      expect(
        (await s.sales.findByBarcode('6291100000021', today: today))?.id,
        id,
      );
      expect(
        (await s.sales.findByBarcode('06291100000021', today: today))?.id,
        id,
      );
      expect(
        (await s.sales.findByBarcode('06291100000012', today: today))?.id,
        id,
      );
      expect(await s.sales.findByBarcode('999', today: today), isNull);
      final rows = await s.catalogue
          .watchMedicines(query: '6291100000021', today: today)
          .first;
      expect(rows.single.extraCodes, ['6291100000021']);
    });

    test('a medicine without a barcode gets it as its main code', () async {
      final (id, _) = await med();
      await s.catalogue.linkBarcode(id, '6291100000038', userId: 'owner');
      expect((await s.catalogue.medicine(id))!.barcode, '6291100000038');
    });

    test('a code of another medicine cannot be linked', () async {
      await med(barcode: '6291100000012');
      final (other, _) = await med(name: 'Other');
      expect(
        () => s.catalogue.linkBarcode(other, '6291100000012', userId: 'owner'),
        throwsStateError,
      );
    });
  });

  group('suppliers (F09)', () {
    test('balance, payment and statement', () async {
      final (id, u) = await med();
      await receive(id, u.first, 10); // 35,000 owed
      final pay = await s.accounts.recordPayment(
        PartyType.supplier,
        supplier,
        const Iqd(20000),
        note: 'دفعة أولى',
        userId: 'owner',
      );
      expect(pay, isNotEmpty);
      final p = (await s.accounts.party(PartyType.supplier, supplier))!;
      expect(p.balance, const Iqd(15000));
      expect(p.lastPayment, const Iqd(20000));
      expect(p.lastPaymentAt, isNotNull);

      final st = await s.accounts.statement(PartyType.supplier, supplier);
      expect(st.map((e) => (e.kind, e.amount.value, e.balanceAfter.value)), [
        (StatementKind.purchase, 35000, 35000),
        (StatementKind.payment, -20000, 15000),
      ]);
      expect(st.first.reference, 'INV-7');
      expect(st.last.note, 'دفعة أولى');
      expect(st.last.method, PayMethod.cash);

      final list = await s.accounts.watchParties(PartyType.supplier).first;
      expect(list.single.balance, const Iqd(15000));
      expect(
        await s.accounts
            .watchParties(PartyType.supplier, query: 'الرافد')
            .first,
        hasLength(1),
      );
      expect(
        await s.accounts.watchParties(PartyType.supplier, query: 'zzz').first,
        isEmpty,
      );
    });

    test('payments must be positive', () async {
      expect(
        () => s.accounts.recordPayment(
          PartyType.supplier,
          supplier,
          Iqd.zero,
          userId: 'owner',
        ),
        throwsArgumentError,
      );
    });

    test('edit supplier details', () async {
      await s.accounts.saveParty(
        PartyDraft(
          type: PartyType.supplier,
          id: supplier,
          name: 'مذخر الرافدين',
          phone: '07701234567',
          kind: 'company',
        ),
        userId: 'owner',
      );
      final p = (await s.accounts.party(PartyType.supplier, supplier))!;
      expect(p.phone, '07701234567');
      expect(p.kind, 'company');
    });
  });

  group('customers (F10)', () {
    test('sale on account, payment, return to account', () async {
      final (id, u) = await med();
      await receive(id, u.first, 5);
      final c = await s.accounts.saveParty(
        const PartyDraft(
          type: PartyType.customer,
          name: 'أبو علي',
          phone: '0770 123 4567',
          creditLimit: Iqd(10000),
        ),
        userId: 'owner',
      );
      final sale = await sell(
        id,
        u.first,
        2,
        payment: PaymentMethod.account,
        customerId: c,
      ); // 10,000
      await s.accounts.recordPayment(
        PartyType.customer,
        c,
        const Iqd(4000),
        method: PayMethod.transfer,
        userId: 'owner',
      );
      final d = (await s.sales.sale(sale))!;
      await s.sales.returnLines(
        sale,
        {d.lines.single.id: 1},
        toAccount: true,
        userId: 'owner',
      );
      final p = (await s.accounts.party(PartyType.customer, c))!;
      expect(p.balance, const Iqd(1000));
      expect(p.creditLimit, const Iqd(10000));
      expect(p.overLimit, isFalse);
      final st = await s.accounts.statement(PartyType.customer, c);
      expect(st.map((e) => (e.kind, e.amount.value)), [
        (StatementKind.saleOnAccount, 10000),
        (StatementKind.payment, -4000),
        (StatementKind.returned, -5000),
      ]);
      expect(st.first.reference, d.record.receiptNo);
      expect(st[1].method, PayMethod.transfer);
      expect((await s.sales.customers()).single.creditLimit, const Iqd(10000));
    });
  });

  group('daily close (F11)', () {
    test('summary from sales, returns, payments and expenses', () async {
      final (id, u) = await med();
      await receive(id, u.first, 10);
      final c = await s.accounts.saveParty(
        const PartyDraft(type: PartyType.customer, name: 'Ali'),
        userId: 'owner',
      );
      // Cash: one box with 1,000 off = 4,000; one box full = 5,000.
      final s1 = await sell(id, u.first, 1, discount: const Iqd(1000));
      await sell(id, u.first, 1);
      // Card: 10 tablets = 2,500. Account: one box = 5,000.
      await sell(id, u.last, 10, payment: PaymentMethod.card);
      await sell(id, u.first, 1, payment: PaymentMethod.account, customerId: c);
      // Return the discounted box in cash: refund 4,000.
      final d1 = (await s.sales.sale(s1))!;
      await s.sales.returnLines(
        s1,
        {d1.lines.single.id: 1},
        toAccount: false,
        userId: 'owner',
      );
      await s.accounts.recordPayment(
        PartyType.customer,
        c,
        const Iqd(2000),
        userId: 'owner',
      );
      await s.accounts.recordPayment(
        PartyType.supplier,
        supplier,
        const Iqd(10000),
        userId: 'owner',
      );
      await s.closes.addExpense(
        ExpenseDraft(
          kind: ExpenseKind.generator,
          amount: const Iqd(3000),
          day: today,
        ),
        userId: 'owner',
      );
      await s.closes.addExpense(
        ExpenseDraft(
          kind: ExpenseKind.rent,
          amount: const Iqd(50000),
          day: today,
          fromCash: false,
        ),
        userId: 'owner',
      );

      final sum = await s.closes.summary(today);
      expect(sum.saleCount, 4);
      expect(sum.cashSales, const Iqd(9000));
      expect(sum.cardSales, const Iqd(2500));
      expect(sum.accountSales, const Iqd(5000));
      expect(sum.discounts, const Iqd(1000));
      expect(sum.cashRefunds, const Iqd(4000));
      expect(sum.accountRefunds, Iqd.zero);
      expect(sum.customerPaymentsCash, const Iqd(2000));
      expect(sum.supplierPaymentsCash, const Iqd(10000));
      expect(sum.expensesCash, const Iqd(3000));
      expect(sum.expensesOther, const Iqd(50000));
      // 9,000 − 4,000 + 2,000 − 10,000 − 3,000
      expect(sum.expectedCash, const Iqd(-6000));
      // Sold 70 tablets at 175, 20 came back.
      expect(sum.costOfSales, const Iqd(70 * 175));
      expect(sum.costOfReturns, const Iqd(20 * 175));
      expect(sum.netSales, const Iqd(12500));
      expect(sum.grossProfit, const Iqd(12500 - 50 * 175));
      expect(sum.netProfit, sum.grossProfit - const Iqd(53000));

      final exp = await s.closes.watchExpenses(today).first;
      expect(exp.map((e) => e.kind), [ExpenseKind.generator, ExpenseKind.rent]);
      await s.closes.deleteExpense(exp.last.id, userId: 'owner');
      expect((await s.closes.summary(today)).expensesOther, Iqd.zero);

      // Another day is empty.
      final tomorrow = await s.closes.summary(
        today.add(const Duration(days: 1)),
      );
      expect(tomorrow.isEmpty, isTrue);
    });

    test('close freezes the totals and runs once a day', () async {
      final (id, u) = await med();
      await receive(id, u.first, 2);
      await sell(id, u.first, 1); // 5,000 cash
      final rec = await s.closes.close(
        today,
        const Iqd(4750),
        note: 'short',
        userId: 'owner',
      );
      expect(rec.expected, const Iqd(5000));
      expect(rec.difference, const Iqd(-250));
      expect(rec.note, 'short');

      await sell(id, u.first, 1); // after close
      final again = (await s.closes.closeOf(today))!;
      expect(again.summary.cashSales, const Iqd(5000));
      expect((await s.closes.summary(today)).cashSales, const Iqd(10000));
      expect(
        () => s.closes.close(today, Iqd.zero, userId: 'owner'),
        throwsStateError,
      );
      expect(await s.closes.recentCloses(), hasLength(1));
    });

    test('close runs the after-close hook and survives its failure', () async {
      DayCloseRecord? seen;
      final repo = DriftDayCloseRepository(
        s.database,
        s.context,
        afterClose: (r) async {
          seen = r;
          throw Exception('disk full');
        },
      );
      final r = await repo.close(today, Iqd.zero, userId: 'owner');
      expect(seen?.id, r.id);
    });
  });

  group('users (F12)', () {
    test('single-user by default; owner keeps the old ID', () async {
      expect(await s.users.rolesEnabled(), isFalse);
      expect(s.userId, ownerUserId);
      final owner = await s.users.enableRoles(
        ownerName: 'د. سارة',
        ownerPin: '1234',
      );
      expect(owner.id, ownerUserId);
      expect(owner.isOwner, isTrue);
      expect(await s.users.rolesEnabled(), isTrue);
      expect(await s.users.signIn(ownerUserId, '1234'), isNotNull);
      expect(await s.users.signIn(ownerUserId, '0000'), isNull);

      final audit = await s.audit.list(action: AuditAction.roleChange);
      expect(audit, hasLength(1));
    });

    test('clerks: add, sign in, change PIN, switch off', () async {
      await s.users.enableRoles(ownerName: 'Owner', ownerPin: '1234');
      final clerk = await s.users.addUser(
        'Hassan',
        Role.clerk,
        '5678',
        userId: ownerUserId,
      );
      expect(clerk.canChangePrices, isFalse);
      expect(clerk.canSeeProfit, isFalse);
      expect((await s.users.signIn(clerk.id, '5678'))?.name, 'Hassan');

      await s.users.setPin(clerk.id, '9999', userId: ownerUserId);
      expect(await s.users.signIn(clerk.id, '5678'), isNull);
      expect(await s.users.signIn(clerk.id, '9999'), isNotNull);

      await s.users.setActive(clerk.id, false, userId: ownerUserId);
      expect(await s.users.signIn(clerk.id, '9999'), isNull);
      expect((await s.users.users()).map((u) => u.id), [ownerUserId]);
      expect(await s.users.users(includeInactive: true), hasLength(2));
      expect(
        () => s.users.setActive(ownerUserId, false, userId: ownerUserId),
        throwsArgumentError,
      );
      expect(
        () => s.users.addUser('X', Role.clerk, '12', userId: ownerUserId),
        throwsArgumentError,
      );
      await s.users.disableRoles(userId: ownerUserId);
      expect(await s.users.rolesEnabled(), isFalse);
    });
  });
}
