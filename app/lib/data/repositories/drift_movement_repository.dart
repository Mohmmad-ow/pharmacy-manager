import 'package:drift/drift.dart';

import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/movement.dart';
import '../../domain/stock/quantity.dart';
import '../db/app_database.dart';

/// Append-only movement storage. Exposes no update or delete on purpose.
class DriftMovementRepository implements MovementRepository {
  DriftMovementRepository(this._db, this._ctx, {UlidGenerator? ids})
    : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final UlidGenerator _ids;

  @override
  Future<List<String>> append(List<NewMovement> movements) {
    if (movements.isEmpty) return Future.value(const []);
    return _db.transaction(() async {
      final maxSeq = _db.movements.deviceSeq.max();
      final row =
          await (_db.selectOnly(_db.movements)
                ..addColumns([maxSeq])
                ..where(_db.movements.deviceId.equals(_ctx.deviceId)))
              .getSingle();
      var seq = row.read(maxSeq) ?? 0;
      final now = _ctx.nowMillis();
      final ids = <String>[];
      for (final m in movements) {
        final id = _ids.next();
        ids.add(id);
        await _db
            .into(_db.movements)
            .insert(
              MovementsCompanion.insert(
                id: id,
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                deviceSeq: ++seq,
                kind: m.kind.code,
                batchId: Value(m.batchId),
                partyType: Value(m.partyType?.name),
                partyId: Value(m.partyId),
                qtyBase: Value(m.qtyBase),
                amountIqd: Value(m.amountIqd),
                refType: m.refType,
                refId: m.refId,
                userId: m.userId,
              ),
            );
      }
      return ids;
    });
  }

  @override
  Future<Quantity> batchStock(String batchId) async {
    final row = await (_db.select(
      _db.batchStock,
    )..where((v) => v.batchId.equals(batchId))).getSingleOrNull();
    return Quantity(row?.qtyBase ?? 0);
  }

  @override
  Future<Quantity> medicineStock(String medicineId) async {
    final row = await (_db.select(
      _db.medicineStock,
    )..where((v) => v.medicineId.equals(medicineId))).getSingleOrNull();
    return Quantity(row?.qtyBase ?? 0);
  }

  @override
  Future<Iqd> partyBalance(PartyType type, String partyId) async {
    final row =
        await (_db.select(_db.partyBalances)..where(
              (v) => v.partyType.equals(type.name) & v.partyId.equals(partyId),
            ))
            .getSingleOrNull();
    return Iqd(row?.amountIqd ?? 0);
  }
}
