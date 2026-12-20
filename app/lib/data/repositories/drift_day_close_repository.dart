import 'package:drift/drift.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/close/day_close.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/sales/sale.dart';
import '../db/app_database.dart';

/// Expenses and the end-of-day summary (F11). Totals are always computed
/// from the stored sales, movements, payments and expenses; a close freezes
/// them in `day_closes`.
class DriftDayCloseRepository implements DayCloseRepository {
  DriftDayCloseRepository(
    this._db,
    this._ctx, {
    UlidGenerator? ids,
    this.afterClose,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final UlidGenerator _ids;

  /// Runs after a day is closed; the automatic backup (F16, M4) hooks in
  /// here. A failure here never undoes the close.
  final Future<void> Function(DayCloseRecord close)? afterClose;

  // ------------------------------------------------------------ expenses

  @override
  Future<String> addExpense(ExpenseDraft d, {required String userId}) async {
    if (d.amount.value <= 0) throw ArgumentError('Expense must be positive');
    final now = _ctx.nowMillis();
    final id = _ids.next();
    await _db
        .into(_db.expenses)
        .insert(
          ExpensesCompanion.insert(
            id: id,
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            kind: d.kind.name,
            amountIqd: d.amount.value,
            spentOn: isoDate(d.day),
            note: Value(
              d.note == null || d.note!.trim().isEmpty ? null : d.note!.trim(),
            ),
            fromCash: Value(d.fromCash),
            userId: Value(userId),
          ),
        );
    return id;
  }

  @override
  Future<void> deleteExpense(String id, {required String userId}) async {
    final old = await (_db.select(
      _db.expenses,
    )..where((e) => e.id.equals(id))).getSingle();
    final now = _ctx.nowMillis();
    await (_db.update(_db.expenses)..where((e) => e.id.equals(id))).write(
      ExpensesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        version: Value(old.version + 1),
      ),
    );
  }

  @override
  Stream<List<ExpenseRecord>> watchExpenses(DateTime day) {
    final q = _db.select(_db.expenses)
      ..where((e) => e.spentOn.equals(isoDate(day)) & e.deletedAt.isNull())
      ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]);
    return q.watch().map(
      (rows) => [
        for (final e in rows)
          ExpenseRecord(
            id: e.id,
            kind: ExpenseKind.fromCode(e.kind),
            amount: Iqd(e.amountIqd),
            day: parseIsoDate(e.spentOn),
            fromCash: e.fromCash,
            note: e.note,
          ),
      ],
    );
  }

  // ------------------------------------------------------------ summary

  @override
  Future<DaySummary> summary(DateTime day) async {
    final r = dayRange(day);
    final range = [Variable.withInt(r.start), Variable.withInt(r.end)];

    var count = 0;
    var cash = Iqd.zero, account = Iqd.zero, card = Iqd.zero;
    var discounts = Iqd.zero;
    final sales = await _db
        .customSelect(
          '''
SELECT payment, COUNT(*) AS n, SUM(total_iqd) AS total, SUM(discount_iqd) AS discount
FROM sales
WHERE created_at >= ? AND created_at < ? AND status != 'voided' AND deleted_at IS NULL
GROUP BY payment
''',
          variables: range,
          readsFrom: {_db.sales},
        )
        .get();
    for (final s in sales) {
      count += s.read<int>('n');
      discounts += Iqd(s.read<int>('discount'));
      final total = Iqd(s.read<int>('total'));
      switch (PaymentMethod.fromCode(s.read<String>('payment'))) {
        case PaymentMethod.cash:
          cash += total;
        case PaymentMethod.account:
          account += total;
        case PaymentMethod.card:
          card += total;
      }
    }

    final cost = await _db
        .customSelect(
          '''
SELECT COALESCE(SUM(-m.qty_base * b.cost_per_base_iqd), 0) AS cost
FROM movements m INNER JOIN batches b ON b.id = m.batch_id
WHERE m.kind = 'sale' AND m.created_at >= ? AND m.created_at < ?
''',
          variables: range,
          readsFrom: {_db.movements, _db.batches},
        )
        .getSingle();

    // Refunds are not stored as amounts: each returned line is priced the
    // way returnLines priced it, with its share of the sale's discount.
    var refunds = Iqd.zero, returnedCost = Iqd.zero;
    final returns = await _db
        .customSelect(
          '''
SELECT m.qty_base, b.cost_per_base_iqd, sl.unit_price_iqd, u.base_per_unit,
  sa.discount_iqd,
  (SELECT SUM(x.qty * x.unit_price_iqd) FROM sale_lines x
     WHERE x.sale_id = sa.id AND x.deleted_at IS NULL) AS subtotal
FROM movements m
INNER JOIN batches b ON b.id = m.batch_id
INNER JOIN sale_lines sl ON m.ref_type = 'sale_line' AND sl.id = m.ref_id
INNER JOIN units u ON u.id = sl.unit_id
INNER JOIN sales sa ON sa.id = sl.sale_id
WHERE m.kind = 'return' AND m.created_at >= ? AND m.created_at < ?
''',
          variables: range,
          readsFrom: {
            _db.movements,
            _db.batches,
            _db.saleLines,
            _db.units,
            _db.sales,
          },
        )
        .get();
    for (final x in returns) {
      final base = x.read<int>('qty_base');
      returnedCost += Iqd(base * x.read<int>('cost_per_base_iqd'));
      refunds += refundFor(
        unitPrice: Iqd(x.read<int>('unit_price_iqd')),
        units: base ~/ x.read<int>('base_per_unit'),
        saleSubtotal: Iqd(x.read<int>('subtotal')),
        saleDiscount: Iqd(x.read<int>('discount_iqd')),
      );
    }
    final toAccount = await _db
        .customSelect(
          '''
SELECT COALESCE(SUM(-amount_iqd), 0) AS amount FROM movements
WHERE kind = 'return' AND party_type = 'customer'
  AND created_at >= ? AND created_at < ?
''',
          variables: range,
          readsFrom: {_db.movements},
        )
        .getSingle();
    final accountRefunds = Iqd(toAccount.read<int>('amount'));

    var custCash = Iqd.zero, custOther = Iqd.zero;
    var supCash = Iqd.zero, supOther = Iqd.zero;
    final payments = await _db
        .customSelect(
          '''
SELECT party_type, method, SUM(amount_iqd) AS amount FROM payments
WHERE created_at >= ? AND created_at < ? AND deleted_at IS NULL
GROUP BY party_type, method
''',
          variables: range,
          readsFrom: {_db.payments},
        )
        .get();
    for (final p in payments) {
      final a = Iqd(p.read<int>('amount'));
      final isCash = p.read<String>('method') == 'cash';
      if (p.read<String>('party_type') == 'customer') {
        isCash ? custCash += a : custOther += a;
      } else {
        isCash ? supCash += a : supOther += a;
      }
    }

    var expCash = Iqd.zero, expOther = Iqd.zero;
    final expenses = await _db
        .customSelect(
          '''
SELECT from_cash, SUM(amount_iqd) AS amount FROM expenses
WHERE spent_on = ? AND deleted_at IS NULL GROUP BY from_cash
''',
          variables: [Variable.withString(isoDate(day))],
          readsFrom: {_db.expenses},
        )
        .get();
    for (final e in expenses) {
      final a = Iqd(e.read<int>('amount'));
      e.read<bool>('from_cash') ? expCash += a : expOther += a;
    }

    return DaySummary(
      day: day,
      saleCount: count,
      cashSales: cash,
      accountSales: account,
      cardSales: card,
      discounts: discounts,
      cashRefunds: refunds - accountRefunds,
      accountRefunds: accountRefunds,
      customerPaymentsCash: custCash,
      customerPaymentsOther: custOther,
      supplierPaymentsCash: supCash,
      supplierPaymentsOther: supOther,
      expensesCash: expCash,
      expensesOther: expOther,
      costOfSales: Iqd(cost.read<int>('cost')),
      costOfReturns: returnedCost,
    );
  }

  @override
  Stream<DaySummary> watchSummary(DateTime day) => _db
      .customSelect(
        'SELECT 1',
        readsFrom: {
          _db.sales,
          _db.movements,
          _db.payments,
          _db.expenses,
          _db.dayCloses,
        },
      )
      .watch()
      .asyncMap((_) => summary(day));

  // ------------------------------------------------------------ closes

  DayCloseRecord _record(DayClose c) {
    final day = parseIsoDate(c.day);
    return DayCloseRecord(
      id: c.id,
      day: day,
      summary: DaySummary.decode(day, c.summary),
      counted: Iqd(c.countedCashIqd),
      closedAt: DateTime.fromMillisecondsSinceEpoch(c.createdAt, isUtc: true),
      userId: c.userId,
      note: c.note,
    );
  }

  @override
  Future<DayCloseRecord?> closeOf(DateTime day) async {
    final c =
        await (_db.select(_db.dayCloses)..where(
              (t) =>
                  t.day.equals(isoDate(day)) &
                  t.deviceId.equals(_ctx.deviceId) &
                  t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    return c == null ? null : _record(c);
  }

  @override
  Future<DayCloseRecord> close(
    DateTime day,
    Iqd counted, {
    String? note,
    required String userId,
  }) async {
    if (counted.isNegative) throw ArgumentError('Counted cash is negative');
    final record = await _db.transaction(() async {
      if (await closeOf(day) != null) {
        throw StateError('${isoDate(day)} is already closed');
      }
      final s = await summary(day);
      final now = _ctx.nowMillis();
      final id = _ids.next();
      await _db
          .into(_db.dayCloses)
          .insert(
            DayClosesCompanion.insert(
              id: id,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              day: isoDate(day),
              expectedCashIqd: s.expectedCash.value,
              countedCashIqd: counted.value,
              summary: s.encode(),
              note: Value(note == null || note.trim().isEmpty ? null : note),
              userId: userId,
            ),
          );
      return (await closeOf(day))!;
    });
    final hook = afterClose;
    if (hook != null) {
      try {
        await hook(record);
      } catch (_) {
        // The backup reports its own failure; the close stands.
      }
    }
    return record;
  }

  @override
  Future<List<DayCloseRecord>> recentCloses({int limit = 30}) async {
    final rows =
        await (_db.select(_db.dayCloses)
              ..where(
                (t) => t.deviceId.equals(_ctx.deviceId) & t.deletedAt.isNull(),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.day)])
              ..limit(limit))
            .get();
    return [for (final c in rows) _record(c)];
  }
}
