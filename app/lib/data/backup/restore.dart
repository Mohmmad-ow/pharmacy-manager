import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../domain/audit/audit_entry.dart';
import '../../domain/device_context.dart';
import '../../security/key_slots.dart';
import '../../security/public_keys.dart';
import '../../security/vault.dart';
import '../db/app_database.dart' hide KeySlot;
import '../db/connection.dart';
import '../printing/receipt_printer.dart';
import '../repositories/drift_audit_log_repository.dart';
import 'backup_service.dart';

/// Why a restore was refused.
enum RestoreProblem {
  damaged,
  newerApp,
  wrongPassword,
  noPasswordSlot,
  notADatabase,
}

class RestoreException implements Exception {
  RestoreException(this.problem, [this.detail]);
  final RestoreProblem problem;
  final Object? detail;
  @override
  String toString() => 'RestoreException: ${problem.name} $detail';
}

/// Restores a backup file (F16, docs/operations/backup-transfer.md):
/// check it, open it in a new database next to the current one, migrate it,
/// and only then swap it in. If anything fails, the current data stays.
class Restorer {
  Restorer(this.vault);
  final Vault vault;

  /// Checks the whole file. Throws [RestoreException].
  Future<BackupHeader> inspect(File backup) async {
    try {
      final h = await verifyBackup(backup);
      if (h.schemaVersion > AppDatabase.currentSchema) {
        throw RestoreException(RestoreProblem.newerApp);
      }
      return h;
    } on BackupFormatException catch (e) {
      final newer = e.message.contains('newer');
      throw RestoreException(
        newer ? RestoreProblem.newerApp : RestoreProblem.damaged,
        e,
      );
    }
  }

  /// Opens the backup-password slot in the header.
  Future<Uint8List> keyFromPassword(BackupHeader h, String password) async {
    final slot = _slots(h).where((s) => s.kind == SlotKind.backupPassword);
    if (slot.isEmpty) throw RestoreException(RestoreProblem.noPasswordSlot);
    try {
      return await openWithSecret(slot.first, password);
    } on SlotOpenException {
      throw RestoreException(RestoreProblem.wrongPassword);
    }
  }

  List<KeySlot> _slots(BackupHeader h) => [
    for (final m in h.keySlots)
      KeySlot.fromJson((m! as Map).cast<String, Object?>()),
  ];

  /// Restores [backup] opened with [dataKey] and protects it with [pin].
  /// [backupPassword] re-seals the password slot (needed after a recovery
  /// key was used, or to change it); otherwise the backup's slot is kept.
  Future<void> restore(
    File backup,
    BackupHeader header,
    Uint8List dataKey, {
    required String pin,
    String? backupPassword,
    required String userId,
  }) async {
    final dir = vault.dir;
    await dir.create(recursive: true);
    final tmp = File(p.join(dir.path, 'restore.tmp.db'));
    await _deleteDb(tmp);
    await extractSnapshot(backup, tmp);

    // Open it once: the key must fit, the check must pass, and opening runs
    // the schema migration of an older backup.
    final id = await vault.identity();
    try {
      final db = AppDatabase(openEncryptedDatabase(tmp, dataKey));
      try {
        await db.customSelect('SELECT count(*) FROM medicines').get();
        await DriftAuditLogRepository(
          db,
          DeviceContext(pharmacyId: id.pharmacyId, deviceId: id.deviceId),
        ).record(
          action: AuditAction.backupRestored,
          entityType: 'backup',
          entityId: p.basename(backup.path),
          userId: userId,
          after: jsonEncode({
            'made_at': header.createdAt.toIso8601String(),
            'schema_version': header.schemaVersion,
            'from_device': header.deviceId,
          }),
        );
        // The printer belongs to the device that made the backup, not to this
        // one (D18). Backups from before that rule still carry it.
        for (final key in ReceiptPrinter.legacyKeys) {
          await db.customStatement(
            "UPDATE settings SET value = '' WHERE key = ?",
            [key],
          );
        }
        // Fold the WAL into the file before it moves.
        await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
      } finally {
        await db.close();
      }
    } on Object catch (e) {
      await _deleteDb(tmp);
      if (e is DatabaseOpenException) {
        throw RestoreException(RestoreProblem.wrongPassword, e);
      }
      throw RestoreException(RestoreProblem.notADatabase, e);
    }

    // New key slots, written beside the old ones first.
    final params = vault.kdf ?? await calibrateKdf();
    final fromBackup = _slots(header);
    final master = fromBackup.where((s) => s.kind == SlotKind.master);
    final password = fromBackup.where((s) => s.kind == SlotKind.backupPassword);
    final keys = KeyFile([
      await sealWithSecret(SlotKind.ownerPin, dataKey, pin, params: params),
      if (backupPassword != null || password.isEmpty)
        await sealWithSecret(
          SlotKind.backupPassword,
          dataKey,
          backupPassword ?? pin,
          params: params,
        )
      else
        password.first,
      if (master.isNotEmpty) master.first else await sealForMaster(dataKey),
    ]);
    final newKeys = File('${vault.keysFile.path}.new');
    await keys.write(newKeys);

    // Swap: keep the old database as .before-restore until the next one.
    final current = vault.databaseFile;
    final old = File('${current.path}.before-restore');
    await _deleteDb(old);
    if (await current.exists()) {
      await _moveDb(current, old);
    }
    await _moveDb(tmp, current);
    await newKeys.rename(vault.keysFile.path);
    if (await vault.legacyKeyFile.exists()) await vault.legacyKeyFile.delete();
  }

  static Future<void> _deleteDb(File f) async {
    for (final s in ['', '-wal', '-shm', '-journal']) {
      final x = File('${f.path}$s');
      if (await x.exists()) await x.delete();
    }
  }

  static Future<void> _moveDb(File from, File to) async {
    for (final s in ['', '-wal', '-shm']) {
      final x = File('${from.path}$s');
      if (await x.exists()) await x.rename('${to.path}$s');
    }
  }
}

/// After a recovery key was used: encrypt the database with a new data key
/// and write fresh slots, so the recovery key that was sent no longer opens
/// anything. Returns the new key.
Future<Uint8List> rekeyDatabase(
  AppDatabase db,
  Vault vault, {
  required String pin,
  required String backupPassword,
}) async {
  final key = newDataKey();
  await db.customStatement("PRAGMA rekey = \"x'${bytesHex(key)}'\"");
  await db.customSelect('SELECT count(*) FROM sqlite_master').get();
  await vault.createKeys(key, pin: pin, backupPassword: backupPassword);
  return key;
}
