import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/quantity.dart';
import '../../domain/stock/reports.dart';
import '../db/app_database.dart';

class DriftCatalogueRepository implements CatalogueRepository {
  DriftCatalogueRepository(
    this._db,
    this._ctx,
    this._audit, {
    UlidGenerator? ids,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final AuditLogRepository _audit;
  final UlidGenerator _ids;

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

  static const _summarySql = '''
SELECT m.*,
  COALESCE(s.qty_base, 0) AS stock_base,
  (SELECT MIN(b.expiry_date) FROM batches b
     INNER JOIN batch_stock bs ON bs.batch_id = b.id
     WHERE b.medicine_id = m.id AND b.deleted_at IS NULL AND bs.qty_base > 0) AS nearest_expiry,
  (SELECT u.name FROM units u WHERE u.medicine_id = m.id AND u.deleted_at IS NULL
     ORDER BY u.base_per_unit DESC LIMIT 1) AS big_unit,
  (SELECT u.base_per_unit FROM units u WHERE u.medicine_id = m.id AND u.deleted_at IS NULL
     ORDER BY u.base_per_unit DESC LIMIT 1) AS big_unit_base
FROM medicines m
LEFT JOIN medicine_stock s ON s.medicine_id = m.id
WHERE m.deleted_at IS NULL
ORDER BY m.trade_name_en COLLATE NOCASE, m.trade_name_ar
''';

  @override
  Stream<List<MedicineSummary>> watchMedicines({
    String query = '',
    StockFilter filter = StockFilter.all,
    String? category,
    required DateTime today,
  }) {
    final q = normalizeSearch(query);
    return _db
        .customSelect(
          _summarySql,
          readsFrom: {_db.medicines, _db.units, _db.batches, _db.movements},
        )
        .watch()
        .map((rows) {
          final out = <MedicineSummary>[];
          for (final r in rows) {
            final m = _db.medicines.map(r.data);
            final summary = _summary(m, r);
            if (category != null && summary.category != category) continue;
            if (q.isNotEmpty && !_matches(m, q)) continue;
            final keep = switch (filter) {
              StockFilter.all => true,
              StockFilter.low => summary.isLow,
              StockFilter.out => summary.isOut,
              StockFilter.expiring =>
                summary.nearestExpiry != null &&
                    daysUntil(summary.nearestExpiry!, today) <= 90,
            };
            if (keep) out.add(summary);
          }
          return out;
        });
  }

  static MedicineSummary _summary(Medicine m, QueryRow r) {
    final nearest = r.read<String?>('nearest_expiry');
    final bigName = r.read<String?>('big_unit');
    final bigBase = r.read<int?>('big_unit_base');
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
    );
  }

  static bool _matches(Medicine m, String q) {
    if (m.barcode != null && m.barcode == q) return true;
    for (final field in [m.tradeNameAr, m.tradeNameEn, m.scientificName]) {
      if (normalizeSearch(field).contains(q)) return true;
    }
    return false;
  }

  @override
  Future<List<BatchSummary>> batches(
    String medicineId, {
    bool inStockOnly = false,
  }) async {
    final rows = await _db
        .customSelect(
          '''
SELECT b.*, COALESCE(bs.qty_base, 0) AS stock_base, s.name AS supplier_name
FROM batches b
LEFT JOIN batch_stock bs ON bs.batch_id = b.id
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

  static String? _blankToNull(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();
}
