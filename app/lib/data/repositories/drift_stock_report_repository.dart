import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/movement.dart';
import '../../domain/stock/orders.dart';
import '../../domain/stock/quantity.dart';
import '../../domain/stock/reports.dart';
import '../db/app_database.dart';

class DriftStockReportRepository implements StockReportRepository {
  DriftStockReportRepository(this._db, this._movements, this._audit);

  final AppDatabase _db;
  final MovementRepository _movements;
  final AuditLogRepository _audit;

  @override
  Future<List<ExpiryItem>> expiring(
    ExpiryWindow window, {
    required DateTime today,
  }) async {
    final rows = await _db
        .customSelect(
          '''
SELECT b.id, b.medicine_id, b.batch_no, b.expiry_date, b.cost_per_base_iqd,
  bs.qty_base, m.trade_name_ar, m.trade_name_en, m.strength, m.base_unit,
  s.name AS supplier_name
FROM batches b
INNER JOIN batch_stock bs ON bs.batch_id = b.id
INNER JOIN medicines m ON m.id = b.medicine_id
LEFT JOIN suppliers s ON s.id = b.supplier_id
WHERE bs.qty_base > 0 AND b.deleted_at IS NULL AND m.deleted_at IS NULL
ORDER BY b.expiry_date, m.trade_name_en
''',
          readsFrom: {_db.batches, _db.movements, _db.medicines, _db.suppliers},
        )
        .get();
    return [
      for (final r in rows)
        if (window.contains(parseIsoDate(r.read<String>('expiry_date')), today))
          ExpiryItem(
            batchId: r.read<String>('id'),
            medicineId: r.read<String>('medicine_id'),
            medicineNameAr: r.read<String>('trade_name_ar'),
            medicineNameEn: r.read<String>('trade_name_en'),
            strength: r.read<String>('strength'),
            baseUnit: r.read<String>('base_unit'),
            batchNo: r.read<String>('batch_no'),
            expiry: parseIsoDate(r.read<String>('expiry_date')),
            stock: Quantity(r.read<int>('qty_base')),
            costPerBase: Iqd(r.read<int>('cost_per_base_iqd')),
            supplierName: r.read<String?>('supplier_name'),
          ),
    ];
  }

  @override
  Future<void> writeOff(
    String batchId, {
    required String userId,
    String? note,
  }) => _db.transaction(() async {
    final stock = await _movements.batchStock(batchId);
    if (stock.base <= 0) {
      throw StateError('Batch $batchId has no stock to write off');
    }
    await _movements.append([
      NewMovement(
        kind: MovementKind.expire,
        batchId: batchId,
        qtyBase: -stock.base,
        refType: 'batch',
        refId: batchId,
        userId: userId,
      ),
    ]);
    await _audit.record(
      action: AuditAction.stockAdjusted,
      userId: userId,
      entityType: 'batches',
      entityId: batchId,
      before: '{"qty_base":${stock.base}}',
      after: '{"qty_base":0}',
      note: note ?? 'expired',
    );
  });

  @override
  Future<List<ReorderItem>> reorder() async {
    final rows = await _db
        .customSelect(
          '''
SELECT m.id, m.trade_name_ar, m.trade_name_en, m.strength, m.base_unit,
  m.min_stock_base, COALESCE(st.qty_base, 0) AS stock_base,
  (SELECT u.name FROM units u WHERE u.medicine_id = m.id AND u.deleted_at IS NULL
     ORDER BY u.base_per_unit DESC LIMIT 1) AS unit_name,
  (SELECT u.base_per_unit FROM units u WHERE u.medicine_id = m.id AND u.deleted_at IS NULL
     ORDER BY u.base_per_unit DESC LIMIT 1) AS unit_base,
  sup.id AS supplier_id, sup.name AS supplier_name, sup.phone AS supplier_phone
FROM medicines m
LEFT JOIN medicine_stock st ON st.medicine_id = m.id
LEFT JOIN suppliers sup ON sup.id = (
  SELECT b.supplier_id FROM batches b
  WHERE b.medicine_id = m.id AND b.supplier_id IS NOT NULL AND b.deleted_at IS NULL
  ORDER BY b.created_at DESC LIMIT 1)
WHERE m.deleted_at IS NULL AND m.min_stock_base > 0
  AND COALESCE(st.qty_base, 0) < m.min_stock_base
''',
          readsFrom: {
            _db.medicines,
            _db.units,
            _db.batches,
            _db.movements,
            _db.suppliers,
          },
        )
        .get();
    final items = [for (final r in rows) _reorderItem(r)];
    items.sort((a, b) {
      final urgency = compareUrgency(
        a.stock.base,
        a.minStockBase,
        b.stock.base,
        b.minStockBase,
      );
      return urgency != 0 ? urgency : a.nameEn.compareTo(b.nameEn);
    });
    return items;
  }

  ReorderItem _reorderItem(QueryRow r) {
    final unit = SaleUnit(
      name: r.read<String?>('unit_name') ?? UnitKind.unit.name,
      basePerUnit: r.read<int?>('unit_base') ?? 1,
    );
    final stock = Quantity(r.read<int>('stock_base'));
    final min = r.read<int>('min_stock_base');
    return ReorderItem(
      medicineId: r.read<String>('id'),
      nameAr: r.read<String>('trade_name_ar'),
      nameEn: r.read<String>('trade_name_en'),
      strength: r.read<String>('strength'),
      baseUnit: r.read<String>('base_unit'),
      stock: stock,
      minStockBase: min,
      orderUnit: unit,
      suggestedUnits: suggestOrder(
        stock: stock,
        minStockBase: min,
        orderUnit: unit,
      ),
      supplierId: r.read<String?>('supplier_id'),
      supplierName: r.read<String?>('supplier_name'),
      supplierPhone: r.read<String?>('supplier_phone'),
    );
  }
}
