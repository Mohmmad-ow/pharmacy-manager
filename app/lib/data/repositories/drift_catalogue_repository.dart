import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/sales/quick_sale.dart';
import '../../domain/stock/movement.dart';
import '../../domain/stock/quantity.dart';
import '../../domain/stock/reports.dart';
import '../db/app_database.dart';
import 'medicine_index.dart';

class DriftCatalogueRepository implements CatalogueRepository {
  DriftCatalogueRepository(
    this._db,
    this._ctx,
    this._audit, {
    this._movements,
    UlidGenerator? ids,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final AuditLogRepository _audit;

  /// Needed only for quick add with packs on hand.
  final MovementRepository? _movements;
  final UlidGenerator _ids;
  late final _index = MedicineIndex(_db);

  @override
  Future<String> saveMedicine(MedicineDraft d, {required String userId}) {
    final problems = d.validate();
    if (problems.isNotEmpty) {
      throw ArgumentError('Invalid medicine: ${problems.join(', ')}');
    }
    return _db.transaction(() async {
      final now = _ctx.nowMillis();
      String id;
      if (d.id == null) {
        id = _ids.next();
        await _db
            .into(_db.medicines)
            .insert(
              MedicinesCompanion.insert(
                id: id,
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                tradeNameAr: d.tradeNameAr.trim(),
                tradeNameEn: d.tradeNameEn.trim(),
                scientificName: d.scientificName.trim(),
                strength: d.strength.trim(),
                form: d.form.trim(),
                baseUnit: d.baseUnit.trim(),
                priceIqd: d.priceIqd.value,
                category: Value(_blankToNull(d.category)),
                barcode: Value(_blankToNull(d.barcode)),
                minStockBase: Value(d.minStockBase),
                officialPriceIqd: Value(d.officialPriceIqd?.value),
                prescriptionOnly: Value(d.prescriptionOnly),
                chronic: Value(d.chronic),
                keepCold: Value(d.keepCold),
              ),
            );
      } else {
        id = d.id!;
        final old = await (_db.select(
          _db.medicines,
        )..where((m) => m.id.equals(id))).getSingle();
        await (_db.update(_db.medicines)..where((m) => m.id.equals(id))).write(
          MedicinesCompanion(
            updatedAt: Value(now),
            version: Value(old.version + 1),
            tradeNameAr: Value(d.tradeNameAr.trim()),
            tradeNameEn: Value(d.tradeNameEn.trim()),
            scientificName: Value(d.scientificName.trim()),
            strength: Value(d.strength.trim()),
            form: Value(d.form.trim()),
            baseUnit: Value(d.baseUnit.trim()),
            priceIqd: Value(d.priceIqd.value),
            category: Value(_blankToNull(d.category)),
            barcode: Value(_blankToNull(d.barcode)),
            minStockBase: Value(d.minStockBase),
            officialPriceIqd: Value(d.officialPriceIqd?.value),
            prescriptionOnly: Value(d.prescriptionOnly),
            chronic: Value(d.chronic),
            keepCold: Value(d.keepCold),
            priceSource: old.priceIqd == d.priceIqd.value
                ? const Value.absent()
                : const Value('manual'),
            incomplete: Value(
              old.incomplete &&
                  [
                    d.scientificName,
                    d.strength,
                    d.form,
                  ].any((x) => x.trim().isEmpty),
            ),
          ),
        );
        if (old.priceIqd != d.priceIqd.value) {
          await _audit.record(
            action: AuditAction.priceChange,
            userId: userId,
            entityType: 'medicines',
            entityId: id,
            before: '{"price_iqd":${old.priceIqd}}',
            after: '{"price_iqd":${d.priceIqd.value}}',
          );
        }
      }
      await _saveUnits(id, d.units, now);
      return id;
    });
  }

  Future<void> _saveUnits(
    String medicineId,
    List<UnitDraft> drafts,
    int now,
  ) async {
    final existing =
        await (_db.select(_db.units)..where(
              (u) => u.medicineId.equals(medicineId) & u.deletedAt.isNull(),
            ))
            .get();
    final keep = drafts.map((d) => d.id).whereType<String>().toSet();
    for (final old in existing.where((u) => !keep.contains(u.id))) {
      await (_db.update(_db.units)..where((u) => u.id.equals(old.id))).write(
        UnitsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          version: Value(old.version + 1),
        ),
      );
    }
    final byId = {for (final u in existing) u.id: u};
    for (final d in drafts) {
      final old = byId[d.id];
      if (old == null) {
        await _db
            .into(_db.units)
            .insert(
              UnitsCompanion.insert(
                id: _ids.next(),
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                medicineId: medicineId,
                name: d.kind.name,
                basePerUnit: d.basePerUnit,
                priceIqd: Value(d.priceIqd?.value),
                isDefaultSale: Value(d.isDefaultSale),
              ),
            );
      } else if (old.name != d.kind.name ||
          old.basePerUnit != d.basePerUnit ||
          old.priceIqd != d.priceIqd?.value ||
          old.isDefaultSale != d.isDefaultSale) {
        await (_db.update(_db.units)..where((u) => u.id.equals(old.id))).write(
          UnitsCompanion(
            name: Value(d.kind.name),
            basePerUnit: Value(d.basePerUnit),
            priceIqd: Value(d.priceIqd?.value),
            isDefaultSale: Value(d.isDefaultSale),
            updatedAt: Value(now),
            version: Value(old.version + 1),
          ),
        );
      }
    }
  }

  @override
  Future<void> deleteMedicine(String id, {required String userId}) async {
    final now = _ctx.nowMillis();
    final old = await (_db.select(
      _db.medicines,
    )..where((m) => m.id.equals(id))).getSingle();
    await (_db.update(_db.medicines)..where((m) => m.id.equals(id))).write(
      MedicinesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        version: Value(old.version + 1),
      ),
    );
  }

  @override
  Future<MedicineDraft?> medicine(String id) async {
    final m = await (_db.select(
      _db.medicines,
    )..where((m) => m.id.equals(id) & m.deletedAt.isNull())).getSingleOrNull();
    if (m == null) return null;
    final units = await this.units(id);
    return MedicineDraft(
      id: m.id,
      tradeNameAr: m.tradeNameAr,
      tradeNameEn: m.tradeNameEn,
      scientificName: m.scientificName,
      strength: m.strength,
      form: m.form,
      category: m.category,
      barcode: m.barcode,
      baseUnit: m.baseUnit,
      minStockBase: m.minStockBase,
      priceIqd: Iqd(m.priceIqd),
      officialPriceIqd: m.officialPriceIqd == null
          ? null
          : Iqd(m.officialPriceIqd!),
      prescriptionOnly: m.prescriptionOnly,
      chronic: m.chronic,
      keepCold: m.keepCold,
      units: [for (final u in units) u.draft],
    );
  }

  @override
  Future<List<StoredUnit>> units(String medicineId) async {
    final rows =
        await (_db.select(_db.units)
              ..where(
                (u) => u.medicineId.equals(medicineId) & u.deletedAt.isNull(),
              )
              ..orderBy([(u) => OrderingTerm.desc(u.basePerUnit)]))
            .get();
    return [
      for (final u in rows)
        StoredUnit(
          id: u.id,
          draft: UnitDraft(
            id: u.id,
            kind: UnitKind.fromCode(u.name),
            basePerUnit: u.basePerUnit,
            priceIqd: u.priceIqd == null ? null : Iqd(u.priceIqd!),
            isDefaultSale: u.isDefaultSale,
          ),
        ),
    ];
  }

  static const _summarySelect = '''
SELECT m.*,
  (SELECT COALESCE(SUM(v.qty_base), 0) FROM batches b
     INNER JOIN movements v ON v.batch_id = b.id
     WHERE b.medicine_id = m.id) AS stock_base,
  (SELECT MIN(b.expiry_date) FROM batches b
     WHERE b.medicine_id = m.id AND b.deleted_at IS NULL
       AND (SELECT SUM(v.qty_base) FROM movements v WHERE v.batch_id = b.id) > 0) AS nearest_expiry,
  (SELECT u.name FROM units u WHERE u.medicine_id = m.id AND u.deleted_at IS NULL
     ORDER BY u.base_per_unit DESC LIMIT 1) AS big_unit,
  (SELECT u.base_per_unit FROM units u WHERE u.medicine_id = m.id AND u.deleted_at IS NULL
     ORDER BY u.base_per_unit DESC LIMIT 1) AS big_unit_base,
  (SELECT group_concat(x.code, char(31)) FROM medicine_barcodes x
     WHERE x.medicine_id = m.id AND x.deleted_at IS NULL) AS extra_codes
FROM medicines m
WHERE m.deleted_at IS NULL
''';

  static const _summarySql =
      '$_summarySelect ORDER BY m.trade_name_en COLLATE NOCASE, m.trade_name_ar';

  Set<ResultSetImplementation<dynamic, dynamic>> get _summaryReads => {
    _db.medicines,
    _db.units,
    _db.batches,
    _db.movements,
    _db.medicineBarcodes,
  };

  @override
  Stream<List<MedicineSummary>> watchMedicines({
    String query = '',
    StockFilter filter = StockFilter.all,
    String? category,
    int? limit,
    required DateTime today,
  }) {
    List<MedicineSummary> keep(Iterable<MedicineSummary> all) {
      final out = <MedicineSummary>[];
      for (final summary in all) {
        if (category != null && summary.category != category) continue;
        final keep = switch (filter) {
          StockFilter.all => true,
          StockFilter.low => summary.isLow,
          StockFilter.out => summary.isOut,
          StockFilter.expiring =>
            summary.nearestExpiry != null &&
                daysUntil(summary.nearestExpiry!, today) <= 90,
          StockFilter.needsDetails => summary.incomplete,
        };
        if (keep) out.add(summary);
        if (out.length == limit) break;
      }
      return out;
    }

    if (normalizeSearch(query).isEmpty) {
      return _db
          .customSelect(_summarySql, readsFrom: _summaryReads)
          .watch()
          .map(
            (rows) =>
                keep(rows.map((r) => _summary(_db.medicines.map(r.data), r))),
          );
    }
    // Names are matched in memory, and stock is worked out only for the
    // medicines found: 20,000 of them would take far too long per keystroke.
    final cut = filter == StockFilter.all && category == null ? limit : null;
    return _db
        .customSelect('SELECT 1', readsFrom: _summaryReads)
        .watch()
        .asyncMap((_) async {
          final ids = await _index.search(
            query,
            codes: _codeVariants(query),
            limit: cut,
          );
          return keep(await medicinesById(ids));
        });
  }

  @override
  Future<List<MedicineSummary>> medicinesById(List<String> ids) async {
    final found = <String, MedicineSummary>{};
    void add(QueryRow r) {
      final m = _summary(_db.medicines.map(r.data), r);
      found[m.id] = m;
    }

    // For very many, reading them all once is faster than asking by id.
    if (ids.length > 2000) {
      final wanted = ids.toSet();
      for (final r in await _db.customSelect(_summarySelect).get()) {
        if (wanted.contains(r.read<String>('id'))) add(r);
      }
      return [for (final id in ids) ?found[id]];
    }
    // SQLite allows a limited number of variables in one statement.
    const chunk = 500;
    for (var i = 0; i < ids.length; i += chunk) {
      final part = ids.skip(i).take(chunk).toList();
      final rows = await _db
          .customSelect(
            '$_summarySelect AND m.id IN '
            '(${List.filled(part.length, '?').join(', ')})',
            variables: [for (final id in part) Variable.withString(id)],
          )
          .get();
      rows.forEach(add);
    }
    return [for (final id in ids) ?found[id]];
  }

  @override
  Future<List<CommonItem>> commonItems({
    required DateTime today,
    int limit = 12,
  }) async {
    final since = today
        .toUtc()
        .subtract(const Duration(days: 90))
        .millisecondsSinceEpoch;
    final rows = await _db
        .customSelect(
          '''
SELECT m.id, m.scientific_name, m.trade_name_en, COALESCE(sold.n, 0) AS sold
FROM medicines m
INNER JOIN (
  SELECT DISTINCT b.medicine_id FROM batches b
  INNER JOIN batch_stock bs ON bs.batch_id = b.id
  WHERE b.deleted_at IS NULL AND bs.qty_base > 0 AND b.expiry_date >= ?
) st ON st.medicine_id = m.id
LEFT JOIN (
  SELECT b.medicine_id, COUNT(DISTINCT l.sale_id) AS n
  FROM sale_lines l
  INNER JOIN sales s ON s.id = l.sale_id
  INNER JOIN batches b ON b.id = l.batch_id
  WHERE s.status = 'completed' AND s.deleted_at IS NULL AND s.created_at >= ?
  GROUP BY b.medicine_id
) sold ON sold.medicine_id = m.id
WHERE m.deleted_at IS NULL
''',
          variables: [
            Variable.withString(isoDate(today)),
            Variable.withInt(since),
          ],
        )
        .get();
    final ranked =
        [
          for (final r in rows)
            (
              id: r.read<String>('id'),
              sold: r.read<int>('sold'),
              everyday: everydayRank(r.read<String>('scientific_name')),
              name: r.read<String>('trade_name_en').toLowerCase(),
            ),
        ]..sort((a, b) {
          if (a.sold != b.sold) return b.sold.compareTo(a.sold);
          if (a.everyday != b.everyday) {
            return a.everyday.compareTo(b.everyday);
          }
          return a.name.compareTo(b.name);
        });
    final top = ranked.take(limit).toList();
    if (top.isEmpty) return const [];
    final summaries = {
      for (final m in await medicinesById([for (final x in top) x.id])) m.id: m,
    };
    final out = <CommonItem>[];
    for (final x in top) {
      final units = await this.units(x.id);
      final m = summaries[x.id];
      if (m == null || units.isEmpty) continue;
      final unit = units.firstWhere(
        (u) => u.draft.isDefaultSale,
        orElse: () => units.last,
      );
      out.add(CommonItem(medicine: m, unit: unit.draft, timesSold: x.sold));
    }
    return out;
  }

  static MedicineSummary _summary(Medicine m, QueryRow r) {
    final nearest = r.read<String?>('nearest_expiry');
    final bigName = r.read<String?>('big_unit');
    final bigBase = r.read<int?>('big_unit_base');
    final extra = r.read<String?>('extra_codes');
    return MedicineSummary(
      id: m.id,
      tradeNameAr: m.tradeNameAr,
      tradeNameEn: m.tradeNameEn,
      scientificName: m.scientificName,
      strength: m.strength,
      form: m.form,
      category: m.category,
      barcode: m.barcode,
      baseUnit: m.baseUnit,
      priceIqd: Iqd(m.priceIqd),
      stock: Quantity(r.read<int>('stock_base')),
      minStockBase: m.minStockBase,
      nearestExpiry: nearest == null ? null : parseIsoDate(nearest),
      largestUnit: bigName == null || bigBase == null || bigBase <= 1
          ? null
          : SaleUnit(name: bigName, basePerUnit: bigBase),
      incomplete: m.incomplete,
      extraCodes: extra == null || extra.isEmpty
          ? const []
          : extra.split('\u001f'),
    );
  }

  @override
  Future<List<BatchSummary>> batches(
    String medicineId, {
    bool inStockOnly = false,
  }) async {
    final rows = await _db
        .customSelect(
          '''
SELECT b.*, s.name AS supplier_name,
  (SELECT COALESCE(SUM(v.qty_base), 0) FROM movements v
     WHERE v.batch_id = b.id) AS stock_base
FROM batches b
LEFT JOIN suppliers s ON s.id = b.supplier_id
WHERE b.medicine_id = ? AND b.deleted_at IS NULL
ORDER BY b.expiry_date, b.created_at
''',
          variables: [Variable.withString(medicineId)],
          readsFrom: {_db.batches, _db.movements, _db.suppliers},
        )
        .get();
    final out = <BatchSummary>[];
    for (final r in rows) {
      final b = _db.batches.map(r.data);
      final stock = r.read<int>('stock_base');
      if (inStockOnly && stock <= 0) continue;
      out.add(
        BatchSummary(
          id: b.id,
          batchNo: b.batchNo,
          expiry: parseIsoDate(b.expiryDate),
          costPerBase: Iqd(b.costPerBaseIqd),
          stock: Quantity(stock),
          supplierId: b.supplierId,
          supplierName: r.read<String?>('supplier_name'),
        ),
      );
    }
    return out;
  }

  @override
  Future<List<String>> categories() async {
    final rows = await _db
        .customSelect(
          'SELECT DISTINCT category FROM medicines '
          'WHERE category IS NOT NULL AND deleted_at IS NULL ORDER BY category',
          readsFrom: {_db.medicines},
        )
        .get();
    return [for (final r in rows) r.read<String>('category')];
  }

  @override
  Future<List<SupplierRef>> suppliers() async {
    final rows =
        await (_db.select(_db.suppliers)
              ..where((s) => s.deletedAt.isNull())
              ..orderBy([(s) => OrderingTerm.asc(s.name)]))
            .get();
    return [
      for (final s in rows) SupplierRef(id: s.id, name: s.name, phone: s.phone),
    ];
  }

  @override
  Future<SupplierRef> addSupplier(String name, {String? phone}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError('Supplier name is required');
    final now = _ctx.nowMillis();
    final id = _ids.next();
    await _db
        .into(_db.suppliers)
        .insert(
          SuppliersCompanion.insert(
            id: id,
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            name: trimmed,
            phone: Value(_blankToNull(phone)),
          ),
        );
    return SupplierRef(id: id, name: trimmed, phone: _blankToNull(phone));
  }

  @override
  Future<String> quickAdd(QuickMedicine q, {required String userId}) async {
    final problems = q.validate();
    if (problems.isNotEmpty) {
      throw ArgumentError('Invalid medicine: ${problems.join(', ')}');
    }
    final code = _blankToNull(q.barcode);
    if (code != null && await _codeOwner(code) != null) {
      throw StateError('Barcode $code belongs to another medicine');
    }
    final name = q.name.trim();
    final n = q.packSize;
    final basePrice = Iqd((q.packPrice.value + n ~/ 2) ~/ n);
    return _db.transaction(() async {
      final now = _ctx.nowMillis();
      final id = _ids.next();
      await _db
          .into(_db.medicines)
          .insert(
            MedicinesCompanion.insert(
              id: id,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              tradeNameAr: q.isArabic ? name : '',
              tradeNameEn: q.isArabic ? '' : name,
              scientificName: '',
              strength: '',
              form: '',
              baseUnit: q.baseUnit,
              priceIqd: basePrice.value,
              barcode: Value(code),
              incomplete: const Value(true),
            ),
          );
      await _saveUnits(id, [
        UnitDraft(
          kind: UnitKind.box,
          basePerUnit: n,
          priceIqd: n == 1 ? null : q.packPrice,
          isDefaultSale: true,
        ),
        if (n > 1) const UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
      ], now);
      if (q.packsOnHand > 0) await _openingStock(id, q, userId, now);
      return id;
    });
  }

  /// Packs already on the shelf: one batch and an `adjust` movement.
  Future<void> _openingStock(
    String medicineId,
    QuickMedicine q,
    String userId,
    int now,
  ) async {
    final movements = _movements;
    if (movements == null) {
      throw StateError('Quick add with stock needs the movement repository');
    }
    final n = q.packSize;
    final cost = q.costPerPack ?? q.packPrice;
    final batchId = _ids.next();
    final batchNo = q.batchNo?.trim() ?? '';
    await _db
        .into(_db.batches)
        .insert(
          BatchesCompanion.insert(
            id: batchId,
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            medicineId: medicineId,
            batchNo: batchNo.isEmpty ? '—' : batchNo,
            expiryDate: isoDate(q.expiry!),
            costPerBaseIqd: (cost.value + n ~/ 2) ~/ n,
          ),
        );
    final qty = q.packsOnHand * n;
    await movements.append([
      NewMovement(
        kind: MovementKind.adjust,
        batchId: batchId,
        qtyBase: qty,
        refType: 'quick_add',
        refId: medicineId,
        userId: userId,
      ),
    ]);
    await _audit.record(
      action: AuditAction.stockAdjusted,
      userId: userId,
      entityType: 'batches',
      entityId: batchId,
      after: '{"qty_base":$qty,"cost_per_pack":${cost.value}}',
      note: 'quick add',
    );
  }

  /// The medicine that already has [code], if any.
  Future<String?> _codeOwner(String code) async {
    final variants = _codeVariants(code);
    final marks = List.filled(variants.length, '?').join(',');
    final rows = await _db
        .customSelect(
          'SELECT id FROM medicines WHERE deleted_at IS NULL '
          'AND barcode IN ($marks) '
          'UNION SELECT x.medicine_id FROM medicine_barcodes x '
          'INNER JOIN medicines m ON m.id = x.medicine_id '
          'WHERE x.deleted_at IS NULL AND m.deleted_at IS NULL '
          'AND x.code IN ($marks)',
          variables: [
            for (final _ in [0, 1])
              for (final v in variants) Variable.withString(v),
          ],
          readsFrom: {_db.medicines, _db.medicineBarcodes},
        )
        .get();
    return rows.isEmpty ? null : rows.first.read<String>('id');
  }

  /// [code] as written and, for numeric codes, with the leading zeros a
  /// GTIN-14 adds to an EAN-13 or UPC-A (see [sameCode]).
  static List<String> _codeVariants(String code) {
    final c = code.trim();
    if (!RegExp(r'^\d{1,14}$').hasMatch(c)) return [c];
    final bare = c.replaceFirst(RegExp(r'^0+'), '');
    return {
      c,
      for (var len = bare.length; len <= 14; len++) bare.padLeft(len, '0'),
    }.toList();
  }

  @override
  Future<void> linkBarcode(
    String medicineId,
    String code, {
    required String userId,
  }) async {
    final c = code.trim();
    if (c.isEmpty) throw ArgumentError('Barcode is required');
    final owner = await _codeOwner(c);
    if (owner == medicineId) return;
    if (owner != null) {
      throw StateError('Barcode $c belongs to another medicine');
    }
    final m = await (_db.select(
      _db.medicines,
    )..where((t) => t.id.equals(medicineId))).getSingle();
    final now = _ctx.nowMillis();
    if (m.barcode == null || m.barcode!.trim().isEmpty) {
      await (_db.update(
        _db.medicines,
      )..where((t) => t.id.equals(medicineId))).write(
        MedicinesCompanion(
          barcode: Value(c),
          updatedAt: Value(now),
          version: Value(m.version + 1),
        ),
      );
      return;
    }
    await _db
        .into(_db.medicineBarcodes)
        .insert(
          MedicineBarcodesCompanion.insert(
            id: _ids.next(),
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            medicineId: medicineId,
            code: c,
          ),
        );
  }

  @override
  Future<MedicineSummary?> findByCode(
    String code, {
    required DateTime today,
  }) async {
    final c = code.trim();
    if (c.isEmpty) return null;
    final id = await _codeOwner(c);
    if (id == null) return null;
    return (await medicinesById([id])).firstOrNull;
  }

  @override
  Stream<int> watchNeedsDetailsCount() => _db
      .customSelect(
        'SELECT COUNT(*) AS n FROM medicines '
        'WHERE incomplete = 1 AND deleted_at IS NULL',
        readsFrom: {_db.medicines},
      )
      .watchSingle()
      .map((r) => r.read<int>('n'));

  static String? _blankToNull(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();
}
