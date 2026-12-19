import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/repositories.dart';
import '../db/app_database.dart';

/// Writes audit log entries. Like movements, entries are never changed.
class DriftAuditLogRepository implements AuditLogRepository {
  DriftAuditLogRepository(this._db, this._ctx, {UlidGenerator? ids})
    : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final UlidGenerator _ids;

  @override
  Future<AuditEntry> record({
    required AuditAction action,
    required String userId,
    String? entityType,
    String? entityId,
    String? before,
    String? after,
    String? note,
  }) async {
    final id = _ids.next();
    final now = _ctx.nowMillis();
    await _db
        .into(_db.auditLog)
        .insert(
          AuditLogCompanion.insert(
            id: id,
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            userId: userId,
            action: action.code,
            entityType: Value(entityType),
            entityId: Value(entityId),
            beforeValue: Value(before),
            afterValue: Value(after),
            note: Value(note),
          ),
        );
    return AuditEntry(
      id: id,
      action: action,
      userId: userId,
      at: DateTime.fromMillisecondsSinceEpoch(now, isUtc: true),
      entityType: entityType,
      entityId: entityId,
      before: before,
      after: after,
      note: note,
    );
  }

  @override
  Future<List<AuditEntry>> list({
    AuditAction? action,
    String? userId,
    DateTime? from,
    DateTime? to,
    int limit = 200,
  }) async {
    final q = _db.select(_db.auditLog)
      ..where((a) {
        Expression<bool> e = const Constant(true);
        if (action != null) e = e & a.action.equals(action.code);
        if (userId != null) e = e & a.userId.equals(userId);
        if (from != null) {
          final ms = from.toUtc().millisecondsSinceEpoch;
          e = e & a.createdAt.isBiggerOrEqualValue(ms);
        }
        if (to != null) {
          final ms = to.toUtc().millisecondsSinceEpoch;
          e = e & a.createdAt.isSmallerThanValue(ms);
        }
        return e;
      })
      ..orderBy([
        (a) => OrderingTerm.desc(a.createdAt),
        (a) => OrderingTerm.desc(a.id),
      ])
      ..limit(limit);
    final rows = await q.get();
    return [
      for (final r in rows)
        AuditEntry(
          id: r.id,
          action: AuditAction.fromCode(r.action),
          userId: r.userId,
          at: DateTime.fromMillisecondsSinceEpoch(r.createdAt, isUtc: true),
          entityType: r.entityType,
          entityId: r.entityId,
          before: r.beforeValue,
          after: r.afterValue,
          note: r.note,
        ),
    ];
  }
}
