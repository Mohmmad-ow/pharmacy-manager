import 'package:drift/drift.dart';

import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/orders.dart';
import '../../domain/stock/quantity.dart';
import '../db/app_database.dart';

class DriftOrderRepository implements OrderRepository {
  DriftOrderRepository(this._db, this._ctx, {UlidGenerator? ids})
    : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final UlidGenerator _ids;

  @override
  Future<List<OrderTemplate>> templates() async {
    final heads = await _db
        .customSelect(
          'SELECT t.id, t.name, s.id AS supplier_id, s.name AS supplier_name '
          'FROM order_templates t '
          'LEFT JOIN suppliers s '
          'ON s.id = t.supplier_id AND s.deleted_at IS NULL '
          'WHERE t.deleted_at IS NULL ORDER BY t.name COLLATE NOCASE',
        )
        .get();
    final rows = await _db.customSelect('''
SELECT l.template_id, l.medicine_id, l.item_text, l.qty, l.unit,
  m.trade_name_ar, m.trade_name_en, m.strength, m.base_unit,
  m.min_stock_base, COALESCE(st.qty_base, 0) AS stock_base
FROM order_template_lines l
LEFT JOIN medicines m ON m.id = l.medicine_id
LEFT JOIN medicine_stock st ON st.medicine_id = l.medicine_id
WHERE l.deleted_at IS NULL
ORDER BY l.template_id, l.position
''').get();
    final lines = <String, List<OrderLine>>{};
    for (final r in rows) {
      final qty = r.read<int>('qty');
      final unit = r.read<String>('unit');
      final medicineId = r.read<String?>('medicine_id');
      lines
          .putIfAbsent(r.read<String>('template_id'), () => [])
          .add(
            medicineId == null
                ? OrderLine.text(
                    r.read<String?>('item_text') ?? '',
                    qty: qty,
                    unit: unit,
                  )
                : OrderLine(
                    medicineId: medicineId,
                    nameAr: r.read<String>('trade_name_ar'),
                    nameEn: r.read<String>('trade_name_en'),
                    strength: r.read<String>('strength'),
                    baseUnit: r.read<String>('base_unit'),
                    stock: Quantity(r.read<int>('stock_base')),
                    minStockBase: r.read<int>('min_stock_base'),
                    qty: qty,
                    unit: unit,
                  ),
          );
    }
    return [
      for (final h in heads)
        OrderTemplate(
          id: h.read<String>('id'),
          name: h.read<String>('name'),
          supplierId: h.read<String?>('supplier_id'),
          supplierName: h.read<String?>('supplier_name'),
          lines: lines[h.read<String>('id')] ?? const [],
        ),
    ];
  }

  @override
  Future<String> save(OrderTemplate t) => _db.transaction(() async {
    final name = t.name.trim();
    if (name.isEmpty) throw ArgumentError('A template needs a name');
    if (t.lines.isEmpty) throw ArgumentError('A template needs a line');
    final now = _ctx.nowMillis();
    final id = t.id ?? _ids.next();
    if (t.id == null) {
      await _db
          .into(_db.orderTemplates)
          .insert(
            OrderTemplatesCompanion.insert(
              id: id,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              name: name,
              supplierId: Value(t.supplierId),
            ),
          );
    } else {
      final old = await _row(id);
      await (_db.update(
        _db.orderTemplates,
      )..where((x) => x.id.equals(id))).write(
        OrderTemplatesCompanion(
          updatedAt: Value(now),
          version: Value(old.version + 1),
          name: Value(name),
          supplierId: Value(t.supplierId),
        ),
      );
    }

    // Lines are reused by position, so editing does not pile up old rows.
    final old =
        await (_db.select(_db.orderTemplateLines)
              ..where((x) => x.templateId.equals(id) & x.deletedAt.isNull())
              ..orderBy([(x) => OrderingTerm.asc(x.position)]))
            .get();
    for (final (i, l) in t.lines.indexed) {
      final text = l.medicineId == null ? l.nameEn.trim() : null;
      if (i < old.length) {
        await (_db.update(
          _db.orderTemplateLines,
        )..where((x) => x.id.equals(old[i].id))).write(
          OrderTemplateLinesCompanion(
            updatedAt: Value(now),
            version: Value(old[i].version + 1),
            medicineId: Value(l.medicineId),
            itemText: Value(text),
            qty: Value(l.qty),
            unit: Value(l.unit),
            position: Value(i),
          ),
        );
      } else {
        await _db
            .into(_db.orderTemplateLines)
            .insert(
              OrderTemplateLinesCompanion.insert(
                id: _ids.next(),
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                templateId: id,
                medicineId: Value(l.medicineId),
                itemText: Value(text),
                qty: l.qty,
                unit: l.unit,
                position: i,
              ),
            );
      }
    }
    for (final x in old.skip(t.lines.length)) {
      await (_db.update(
        _db.orderTemplateLines,
      )..where((y) => y.id.equals(x.id))).write(
        OrderTemplateLinesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          version: Value(x.version + 1),
        ),
      );
    }
    return id;
  });

  @override
  Future<void> delete(String id) async {
    final now = _ctx.nowMillis();
    final old = await _row(id);
    await (_db.update(_db.orderTemplates)..where((x) => x.id.equals(id))).write(
      OrderTemplatesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        version: Value(old.version + 1),
      ),
    );
  }

  Future<OrderTemplateRow> _row(String id) => (_db.select(
    _db.orderTemplates,
  )..where((t) => t.id.equals(id))).getSingle();
}
