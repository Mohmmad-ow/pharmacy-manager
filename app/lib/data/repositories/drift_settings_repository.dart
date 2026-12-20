import 'package:drift/drift.dart';

import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/repositories.dart';
import '../db/app_database.dart';

/// Key/value settings stored in the `settings` table. Each write raises the
/// row's version so a later sync can merge by "latest change wins".
class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db, this._ctx, {UlidGenerator? ids})
    : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final UlidGenerator _ids;

  @override
  Future<String?> read(String key) async {
    final row =
        await (_db.select(_db.settings)
              ..where((s) => s.key.equals(key) & s.deletedAt.isNull()))
            .getSingleOrNull();
    return row?.value;
  }

  @override
  Future<void> write(String key, String value) => _db.transaction(() async {
    final now = _ctx.nowMillis();
    final existing = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    if (existing == null) {
      await _db
          .into(_db.settings)
          .insert(
            SettingsCompanion.insert(
              id: _ids.next(),
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              key: key,
              value: value,
            ),
          );
    } else if (existing.value != value || existing.deletedAt != null) {
      await (_db.update(
        _db.settings,
      )..where((s) => s.id.equals(existing.id))).write(
        SettingsCompanion(
          value: Value(value),
          updatedAt: Value(now),
          version: Value(existing.version + 1),
          deletedAt: const Value(null),
        ),
      );
    }
  });
}
