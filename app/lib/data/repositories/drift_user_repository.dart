import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/repositories.dart';
import '../../domain/users/users.dart';
import '../db/app_database.dart';

/// Users and PINs (F12). PINs only unlock the app session; they never touch
/// the database key slots (docs/security/encryption.md).
class DriftUserRepository implements UserRepository {
  DriftUserRepository(
    this._db,
    this._ctx,
    this._settings,
    this._audit, {
    this._hasher = const PinHasher(),
    UlidGenerator? ids,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final SettingsRepository _settings;
  final AuditLogRepository _audit;
  final PinHasher _hasher;
  final UlidGenerator _ids;

  static const _rolesKey = 'roles_enabled';

  static AppUser _user(User u) => AppUser(
    id: u.id,
    name: u.name,
    role: Role.fromCode(u.role),
    active: u.active,
    hasPin: u.pinHash != null,
  );

  @override
  Future<bool> rolesEnabled() async => await _settings.read(_rolesKey) == '1';

  @override
  Future<List<AppUser>> users({bool includeInactive = false}) async {
    final q = _db.select(_db.users)
      ..where(
        (u) =>
            u.deletedAt.isNull() &
            (includeInactive ? const Constant(true) : u.active.equals(true)),
      );
    final rows = await q.get();
    final out = [for (final u in rows) _user(u)];
    // Owner first, then by name.
    out.sort((a, b) {
      if (a.isOwner != b.isOwner) return a.isOwner ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return out;
  }

  Future<User?> _row(String id) => (_db.select(
    _db.users,
  )..where((u) => u.id.equals(id) & u.deletedAt.isNull())).getSingleOrNull();

  @override
  Future<AppUser> enableRoles({
    required String ownerName,
    required String ownerPin,
  }) async {
    final name = ownerName.trim();
    if (name.isEmpty) throw ArgumentError('Owner name is required');
    if (!validPin(ownerPin)) throw ArgumentError('PIN must be 4 to 8 digits');
    final hash = await _hasher.hash(ownerPin);
    await _db.transaction(() async {
      final now = _ctx.nowMillis();
      final old = await _row(ownerUserId);
      if (old == null) {
        await _db
            .into(_db.users)
            .insert(
              UsersCompanion.insert(
                id: ownerUserId,
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                name: name,
                pinHash: Value(hash),
                role: Value(Role.owner.name),
              ),
            );
      } else {
        await (_db.update(
          _db.users,
        )..where((u) => u.id.equals(ownerUserId))).write(
          UsersCompanion(
            name: Value(name),
            pinHash: Value(hash),
            role: Value(Role.owner.name),
            active: const Value(true),
            updatedAt: Value(now),
            version: Value(old.version + 1),
          ),
        );
      }
      await _settings.write(_rolesKey, '1');
      await _audit.record(
        action: AuditAction.roleChange,
        userId: ownerUserId,
        before: '{"roles":false}',
        after: '{"roles":true}',
      );
    });
    return _user((await _row(ownerUserId))!);
  }

  @override
  Future<void> disableRoles({required String userId}) async {
    await _settings.write(_rolesKey, '0');
    await _audit.record(
      action: AuditAction.roleChange,
      userId: userId,
      before: '{"roles":true}',
      after: '{"roles":false}',
    );
  }

  @override
  Future<AppUser> addUser(
    String name,
    Role role,
    String pin, {
    required String userId,
  }) async {
    final n = name.trim();
    if (n.isEmpty) throw ArgumentError('Name is required');
    if (!validPin(pin)) throw ArgumentError('PIN must be 4 to 8 digits');
    final hash = await _hasher.hash(pin);
    final now = _ctx.nowMillis();
    final id = _ids.next();
    await _db
        .into(_db.users)
        .insert(
          UsersCompanion.insert(
            id: id,
            pharmacyId: _ctx.pharmacyId,
            deviceId: _ctx.deviceId,
            createdAt: now,
            updatedAt: now,
            name: n,
            pinHash: Value(hash),
            role: Value(role.name),
          ),
        );
    await _audit.record(
      action: AuditAction.userChange,
      userId: userId,
      entityType: 'users',
      entityId: id,
      after: '{"name":"${_json(n)}","role":"${role.name}"}',
    );
    return _user((await _row(id))!);
  }

  @override
  Future<void> setPin(String id, String pin, {required String userId}) async {
    if (!validPin(pin)) throw ArgumentError('PIN must be 4 to 8 digits');
    final old = await _row(id);
    if (old == null) throw StateError('No user $id');
    final hash = await _hasher.hash(pin);
    await (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        pinHash: Value(hash),
        updatedAt: Value(_ctx.nowMillis()),
        version: Value(old.version + 1),
      ),
    );
    await _audit.record(
      action: AuditAction.userChange,
      userId: userId,
      entityType: 'users',
      entityId: id,
      note: 'pin changed',
    );
  }

  @override
  Future<void> setActive(
    String id,
    bool active, {
    required String userId,
  }) async {
    if (id == ownerUserId && !active) {
      throw ArgumentError('The owner cannot be switched off');
    }
    final old = await _row(id);
    if (old == null) throw StateError('No user $id');
    await (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        active: Value(active),
        updatedAt: Value(_ctx.nowMillis()),
        version: Value(old.version + 1),
      ),
    );
    await _audit.record(
      action: AuditAction.userChange,
      userId: userId,
      entityType: 'users',
      entityId: id,
      before: '{"active":${old.active}}',
      after: '{"active":$active}',
    );
  }

  @override
  Future<AppUser?> signIn(String id, String pin) async {
    final u = await _row(id);
    if (u == null || !u.active || u.pinHash == null) return null;
    return await _hasher.verify(pin, u.pinHash!) ? _user(u) : null;
  }

  static String _json(String s) =>
      s.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
}
