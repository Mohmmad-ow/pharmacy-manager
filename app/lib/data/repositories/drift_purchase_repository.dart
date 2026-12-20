import 'package:drift/drift.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/purchasing/purchase.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/movement.dart';
import '../db/app_database.dart';

class DriftPurchaseRepository implements PurchaseRepository {
  DriftPurchaseRepository(
    this._db,
    this._ctx,
    this._movements, {
    UlidGenerator? ids,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final MovementRepository _movements;
  final UlidGenerator _ids;

  @override
  Future<String> receive(PurchaseDraft d, {required String userId}) {
    final problems = d.validate();
    if (problems.isNotEmpty) {
      throw ArgumentError('Invalid purchase: ${problems.join(', ')}');
    }
    return _db.transaction(() async {
      final now = _ctx.nowMillis();
      final purchaseId = _ids.next();
      final total = d.totalIqd;
      await _db
          .into(_db.purchases)
          .insert(
            PurchasesCompanion.insert(
              id: purchaseId,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              supplierId: d.supplierId,
              invoiceNo: d.invoiceNo.trim(),
              invoiceDate: isoDate(d.invoiceDate),
              currency: d.currency.code,
              iqdPerUsdX100: Value(d.rate?.iqdPerUsdX100),
              totalIqd: total.value,
            ),
          );

      final movements = <NewMovement>[];
      for (final l in d.lines) {
        final lineId = _ids.next();
        await _db
            .into(_db.purchaseLines)
            .insert(
              PurchaseLinesCompanion.insert(
                id: lineId,
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                purchaseId: purchaseId,
                medicineId: l.medicineId,
                unitId: l.unitId,
                qty: l.qty,
                bonusQty: Value(l.bonusQty),
                unitCost: l.unitCost,
              ),
            );
        final batchId = await _batchFor(d, l, lineId, now);
        movements.add(
          NewMovement(
            kind: MovementKind.purchase,
            batchId: batchId,
            qtyBase: l.paidBase.base,
            refType: 'purchase_line',
            refId: lineId,
            userId: userId,
          ),
        );
        if (l.bonusQty > 0) {
          movements.add(
            NewMovement(
              kind: MovementKind.bonus,
              batchId: batchId,
              qtyBase: l.bonusBase.base,
              refType: 'purchase_line',
              refId: lineId,
              userId: userId,
            ),
          );
        }
      }
      movements.add(
        NewMovement(
          kind: MovementKind.purchase,
          partyType: PartyType.supplier,
          partyId: d.supplierId,
          amountIqd: total.value,
          refType: 'purchase',
          refId: purchaseId,
          userId: userId,
        ),
      );
      await _movements.append(movements);
      return purchaseId;
    });
  }

  /// Finds the batch with the same medicine, batch number and expiry and tops
  /// it up (cost becomes the weighted average), or creates a new batch.
  Future<String> _batchFor(
    PurchaseDraft d,
    PurchaseLineDraft l,
    String lineId,
    int now,
  ) async {
    final cost = d.realCostPerBase(l).value;
    final expiry = isoDate(l.expiry);
    final existing =
        await (_db.select(_db.batches)..where(
              (b) =>
                  b.medicineId.equals(l.medicineId) &
                  b.batchNo.equals(l.batchNo.trim()) &
                  b.expiryDate.equals(expiry) &
                  b.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    if (existing == null) {
      final id = _ids.next();
      await _db
          .into(_db.batches)
          .insert(
            BatchesCompanion.insert(
              id: id,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              medicineId: l.medicineId,
              batchNo: l.batchNo.trim(),
              expiryDate: expiry,
              costPerBaseIqd: cost,
              supplierId: Value(d.supplierId),
              purchaseLineId: Value(lineId),
            ),
          );
      return id;
    }
    final stock = (await _movements.batchStock(existing.id)).base;
    final have = stock < 0 ? 0 : stock;
    final add = l.totalBase.base;
    final avg =
        (have * existing.costPerBaseIqd + add * cost + (have + add) ~/ 2) ~/
        (have + add);
    await (_db.update(
      _db.batches,
    )..where((b) => b.id.equals(existing.id))).write(
      BatchesCompanion(
        costPerBaseIqd: Value(avg),
        supplierId: Value(d.supplierId),
        updatedAt: Value(now),
        version: Value(existing.version + 1),
      ),
    );
    return existing.id;
  }
}
