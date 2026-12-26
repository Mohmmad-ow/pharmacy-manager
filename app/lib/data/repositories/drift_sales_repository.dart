import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/sales/receipt.dart';
import '../../domain/sales/sale.dart';
import '../../domain/stock/movement.dart';
import '../../domain/stock/quantity.dart';
import '../db/app_database.dart';

class DriftSalesRepository implements SalesRepository {
  DriftSalesRepository(
    this._db,
    this._ctx,
    this._catalogue,
    this._movements,
    this._audit, {
    UlidGenerator? ids,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final CatalogueRepository _catalogue;
  final MovementRepository _movements;
  final AuditLogRepository _audit;
  final UlidGenerator _ids;

  // ------------------------------------------------------------ search

  @override
  Future<MedicineSummary?> findByBarcode(
    String barcode, {
    required DateTime today,
  }) => _catalogue.findByCode(barcode, today: today);

  @override
  Future<List<MedicineSummary>> alternatives(
    String medicineId, {
    required DateTime today,
  }) async {
    final m = await (_db.select(
      _db.medicines,
    )..where((t) => t.id.equals(medicineId))).getSingleOrNull();
    if (m == null) return const [];
    String key(String s) => normalizeSearch(s).replaceAll(' ', '');
    final sci = key(m.scientificName);
    final strength = key(m.strength);
    final form = key(m.form);
    final others = await _db
        .customSelect(
          'SELECT id, scientific_name, strength, form FROM medicines '
          'WHERE deleted_at IS NULL AND incomplete = 0 AND id <> ? '
          'ORDER BY trade_name_en COLLATE NOCASE, trade_name_ar',
          variables: [Variable.withString(medicineId)],
        )
        .get();
    final same = [
      for (final r in others)
        if (key(r.read<String>('scientific_name')) == sci &&
            key(r.read<String>('strength')) == strength &&
            key(r.read<String>('form')) == form)
          r.read<String>('id'),
    ];
    return [
      for (final x in await _catalogue.medicinesById(same))
        if (!x.isOut) x,
    ];
  }

  // ------------------------------------------------------------ commit

  @override
  Future<String> commit(
    SaleDraft d, {
    required String userId,
    required DateTime today,
  }) {
    final problems = d.validate();
    if (problems.isNotEmpty) {
      throw ArgumentError('Invalid sale: ${problems.join(', ')}');
    }
    return _db.transaction(() async {
      final now = _ctx.nowMillis();
      final saleId = _ids.next();
      final count = await _db
          .customSelect(
            'SELECT COUNT(*) AS n FROM sales WHERE device_id = ?',
            variables: [Variable.withString(_ctx.deviceId)],
            readsFrom: {_db.sales},
          )
          .getSingle();
      await _db
          .into(_db.sales)
          .insert(
            SalesCompanion.insert(
              id: saleId,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              userId: userId,
              customerId: Value(
                d.payment == PaymentMethod.account ? d.customerId : null,
              ),
              receiptNo: receiptNumber(_ctx.deviceId, count.read<int>('n') + 1),
              payment: d.payment.code,
              totalIqd: d.total.value,
              discountIqd: Value(d.discount.value),
            ),
          );

      // Stock left per batch, so two cart lines of one medicine share it.
      final left = <String, Map<String, SellableBatch>>{};
      final movements = <NewMovement>[];
      for (final line in d.lines) {
        final batches = left[line.medicineId] ??= {
          for (final b in await _batchStock(line.medicineId)) b.batchId: b,
        };
        final takes = allocate(line, batches.values.toList(), today: today);
        for (final t in takes) {
          final lineId = _ids.next();
          await _db
              .into(_db.saleLines)
              .insert(
                SaleLinesCompanion.insert(
                  id: lineId,
                  pharmacyId: _ctx.pharmacyId,
                  deviceId: _ctx.deviceId,
                  createdAt: now,
                  updatedAt: now,
                  saleId: saleId,
                  batchId: t.batchId,
                  unitId: line.unitId,
                  qty: t.units,
                  unitPriceIqd: line.price.value,
                ),
              );
          final base = line.unit.of(t.units);
          movements.add(
            NewMovement(
              kind: MovementKind.sale,
              batchId: t.batchId,
              qtyBase: -base.base,
              refType: 'sale_line',
              refId: lineId,
              userId: userId,
            ),
          );
          final b = batches[t.batchId]!;
          batches[t.batchId] = SellableBatch(
            batchId: b.batchId,
            expiry: b.expiry,
            stock: b.stock - base,
          );
        }
      }
      if (d.payment == PaymentMethod.account) {
        movements.add(
          NewMovement(
            kind: MovementKind.saleOnAccount,
            partyType: PartyType.customer,
            partyId: d.customerId,
            amountIqd: d.total.value,
            refType: 'sale',
            refId: saleId,
            userId: userId,
          ),
        );
      }
      await _movements.append(movements);
      return saleId;
    });
  }

  Future<List<SellableBatch>> _batchStock(String medicineId) async {
    final rows = await _db
        .customSelect(
          '''
SELECT b.id, b.expiry_date,
  (SELECT COALESCE(SUM(v.qty_base), 0) FROM movements v
     WHERE v.batch_id = b.id) AS stock_base
FROM batches b
WHERE b.medicine_id = ? AND b.deleted_at IS NULL
''',
          variables: [Variable.withString(medicineId)],
          readsFrom: {_db.batches, _db.movements},
        )
        .get();
    return [
      for (final r in rows)
        if (r.read<int>('stock_base') > 0)
          SellableBatch(
            batchId: r.read<String>('id'),
            expiry: parseIsoDate(r.read<String>('expiry_date')),
            stock: Quantity(r.read<int>('stock_base')),
          ),
    ];
  }

  // ------------------------------------------------------------ history

  static const _recordSql = '''
SELECT s.*, c.name AS customer_name,
  (SELECT COUNT(*) FROM sale_lines l WHERE l.sale_id = s.id) AS line_count
FROM sales s
LEFT JOIN customers c ON c.id = s.customer_id
''';

  SaleRecord _record(QueryRow r) {
    final s = _db.sales.map(r.data);
    return SaleRecord(
      id: s.id,
      receiptNo: s.receiptNo,
      at: DateTime.fromMillisecondsSinceEpoch(s.createdAt, isUtc: true),
      total: Iqd(s.totalIqd),
      payment: PaymentMethod.fromCode(s.payment),
      status: s.status,
      lineCount: r.read<int>('line_count'),
      customerName: r.read<String?>('customer_name'),
    );
  }

  @override
  Stream<List<SaleRecord>> watchSales({String query = '', int limit = 200}) {
    final q = query.trim().toUpperCase();
    return _db
        .customSelect(
          '$_recordSql WHERE s.deleted_at IS NULL '
          "AND (? = '' OR UPPER(s.receipt_no) LIKE '%' || ? || '%') "
          'ORDER BY s.created_at DESC, s.id DESC LIMIT ?',
          variables: [
            Variable.withString(q),
            Variable.withString(q),
            Variable.withInt(limit),
          ],
          readsFrom: {_db.sales, _db.saleLines, _db.customers, _db.movements},
        )
        .watch()
        .map((rows) => [for (final r in rows) _record(r)]);
  }

  @override
  Future<SaleDetail?> findByReceipt(String receiptNo) async {
    final s =
        await (_db.select(
              _db.sales,
            )..where((t) => t.receiptNo.equals(receiptNo.trim().toUpperCase())))
            .getSingleOrNull();
    return s == null ? null : sale(s.id);
  }

  @override
  Future<SaleDetail?> sale(String saleId) async {
    final head = await _db
        .customSelect(
          '$_recordSql WHERE s.id = ?',
          variables: [Variable.withString(saleId)],
          readsFrom: {_db.sales, _db.saleLines, _db.customers},
        )
        .getSingleOrNull();
    if (head == null) return null;
    final s = _db.sales.map(head.data);
    final rows = await _db
        .customSelect(
          '''
SELECT l.id, l.batch_id, l.qty, l.unit_price_iqd,
  b.batch_no, u.name AS unit_name, u.base_per_unit,
  m.id AS medicine_id, m.trade_name_ar, m.trade_name_en, m.strength,
  COALESCE((SELECT SUM(mv.qty_base) FROM movements mv
            WHERE mv.ref_type = 'sale_line' AND mv.ref_id = l.id
              AND mv.kind = 'return'), 0) AS returned_base
FROM sale_lines l
INNER JOIN batches b ON b.id = l.batch_id
INNER JOIN units u ON u.id = l.unit_id
INNER JOIN medicines m ON m.id = b.medicine_id
WHERE l.sale_id = ?
ORDER BY l.created_at, l.id
''',
          variables: [Variable.withString(saleId)],
          readsFrom: {
            _db.saleLines,
            _db.batches,
            _db.units,
            _db.medicines,
            _db.movements,
          },
        )
        .get();
    final lines = [
      for (final r in rows)
        SaleLineRecord(
          id: r.read<String>('id'),
          medicineId: r.read<String>('medicine_id'),
          nameAr: r.read<String>('trade_name_ar'),
          nameEn: r.read<String>('trade_name_en'),
          strength: r.read<String>('strength'),
          unit: SaleUnit(
            name: r.read<String>('unit_name'),
            basePerUnit: r.read<int>('base_per_unit'),
          ),
          batchId: r.read<String>('batch_id'),
          batchNo: r.read<String>('batch_no'),
          qty: r.read<int>('qty'),
          unitPrice: Iqd(r.read<int>('unit_price_iqd')),
          returnedUnits:
              r.read<int>('returned_base') ~/ r.read<int>('base_per_unit'),
        ),
    ];
    return SaleDetail(
      record: _record(head),
      subtotal: Iqd.sum(lines.map((l) => l.unitPrice * l.qty)),
      discount: Iqd(s.discountIqd),
      customerId: s.customerId,
      lines: lines,
    );
  }

  @override
  Future<ReceiptData> receipt(String saleId) async {
    final d = await sale(saleId);
    if (d == null) throw StateError('No sale $saleId');
    // Lines split across batches print as one line.
    final merged = <String, ReceiptLine>{};
    for (final l in d.lines) {
      final key = '${l.medicineId}|${l.unit.name}|${l.unitPrice.value}';
      final had = merged[key];
      merged[key] = ReceiptLine(
        nameAr: l.nameAr,
        nameEn: l.nameEn,
        strength: l.strength,
        unit: l.unit.name,
        qty: (had?.qty ?? 0) + l.qty,
        unitPrice: l.unitPrice,
      );
    }
    final s = await (_db.select(
      _db.sales,
    )..where((t) => t.id.equals(saleId))).getSingle();
    return ReceiptData(
      saleId: saleId,
      receiptNo: d.record.receiptNo,
      at: d.record.at,
      clerk: s.userId,
      lines: merged.values.toList(),
      subtotal: d.subtotal,
      discount: d.discount,
      total: d.record.total,
      payment: d.record.payment,
      status: d.record.status,
      customerName: d.record.customerName,
      customerBalance: d.customerId == null
          ? null
          : await customerBalance(d.customerId!),
    );
  }

  // ------------------------------------------------------------ returns

  @override
  Future<Iqd> returnLines(
    String saleId,
    Map<String, int> units, {
    required bool toAccount,
    required String userId,
    String? note,
  }) {
    return _db.transaction(() async {
      final d = await sale(saleId);
      if (d == null) throw StateError('No sale $saleId');
      if (d.record.status == 'voided') {
        throw StateError('Sale $saleId is voided');
      }
      if (toAccount && d.customerId == null) {
        throw ArgumentError('This sale has no customer account');
      }
      final wanted = {
        for (final e in units.entries)
          if (e.value != 0) e.key: e.value,
      };
      if (wanted.isEmpty) throw ArgumentError('Nothing to return');
      final byId = {for (final l in d.lines) l.id: l};
      final movements = <NewMovement>[];
      var refund = Iqd.zero;
      for (final e in wanted.entries) {
        final l = byId[e.key];
        if (l == null) throw ArgumentError('Line ${e.key} is not in the sale');
        if (e.value < 0 || e.value > l.returnable) {
          throw ArgumentError(
            'Cannot return ${e.value} of line ${l.id}; '
            '${l.returnable} can be returned',
          );
        }
        movements.add(
          NewMovement(
            kind: MovementKind.saleReturn,
            batchId: l.batchId,
            qtyBase: l.unit.of(e.value).base,
            refType: 'sale_line',
            refId: l.id,
            userId: userId,
          ),
        );
        refund += refundFor(
          unitPrice: l.unitPrice,
          units: e.value,
          saleSubtotal: d.subtotal,
          saleDiscount: d.discount,
        );
      }
      if (toAccount) {
        movements.add(
          NewMovement(
            kind: MovementKind.saleReturn,
            partyType: PartyType.customer,
            partyId: d.customerId,
            amountIqd: -refund.value,
            refType: 'sale',
            refId: saleId,
            userId: userId,
          ),
        );
      }
      await _movements.append(movements);

      final all = d.lines.every(
        (l) => l.returnedUnits + (wanted[l.id] ?? 0) == l.qty,
      );
      final now = _ctx.nowMillis();
      if (all) {
        final s = await (_db.select(
          _db.sales,
        )..where((t) => t.id.equals(saleId))).getSingle();
        await (_db.update(_db.sales)..where((t) => t.id.equals(saleId))).write(
          SalesCompanion(
            status: const Value('returned'),
            updatedAt: Value(now),
            version: Value(s.version + 1),
          ),
        );
      }
      final lines = wanted.entries
          .map((e) => '{"line":"${e.key}","units":${e.value}}')
          .join(',');
      await _audit.record(
        action: AuditAction.saleReturned,
        userId: userId,
        entityType: 'sales',
        entityId: saleId,
        before: '{"status":"${d.record.status}"}',
        after:
            '{"status":"${all ? 'returned' : d.record.status}",'
            '"refund_iqd":${refund.value},'
            '"to":"${toAccount ? 'account' : 'cash'}","lines":[$lines]}',
        note: note,
      );
      return refund;
    });
  }

  // ------------------------------------------------------------ customers

  @override
  Future<List<CustomerRef>> customers() async {
    final rows =
        await (_db.select(_db.customers)
              ..where((c) => c.deletedAt.isNull())
              ..orderBy([(c) => OrderingTerm.asc(c.name)]))
            .get();
    return [
      for (final c in rows)
        CustomerRef(
          id: c.id,
          name: c.name,
          phone: c.phone,
          creditLimit: c.creditLimitIqd == null ? null : Iqd(c.creditLimitIqd!),
        ),
    ];
  }

  @override
  Future<CustomerRef> addCustomer(String name, {String? phone}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Customer name is required');
    final p = phone == null || phone.trim().isEmpty ? null : phone.trim();
    final now = _ctx.nowMillis();
    final id = _ids.next();
    await _db
        .into(_db.customers)
        .insert(
          CustomersCompanion.insert(
            id: id,
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            name: trimmed,
            phone: Value(p),
          ),
        );
    return CustomerRef(id: id, name: trimmed, phone: p);
  }

  @override
  Future<Iqd> customerBalance(String customerId) =>
      _movements.partyBalance(PartyType.customer, customerId);
}
