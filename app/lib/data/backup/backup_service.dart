import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../../domain/device_context.dart';
import '../../security/key_slots.dart';
import '../../version.dart';
import '../db/app_database.dart' hide KeySlot;

/// The start of every backup file.
const backupMagic = 'PHBK';

/// Bumped when the file layout changes; restore reads every older version.
const backupFormatVersion = 1;

/// What a backup file says about itself (docs/operations/backup-transfer.md).
class BackupHeader {
  const BackupHeader({
    required this.format,
    required this.appVersion,
    required this.schemaVersion,
    required this.pharmacyId,
    required this.deviceId,
    required this.createdAt,
    required this.reason,
    required this.bodyLength,
    this.day,
    this.keySlots = const [],
  });

  factory BackupHeader.fromJson(Map<String, Object?> m) => BackupHeader(
    format: m['format'] as int,
    appVersion: m['app_version'] as String,
    schemaVersion: m['schema_version'] as int,
    pharmacyId: m['pharmacy_id'] as String,
    deviceId: m['device_id'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      m['created_at'] as int,
      isUtc: true,
    ),
    reason: m['reason'] as String,
    bodyLength: m['body_length'] as int,
    day: m['day'] as String?,
    keySlots: (m['key_slots'] as List? ?? const []).cast<Object?>(),
  );

  final int format;
  final String appVersion;
  final int schemaVersion;
  final String pharmacyId;
  final String deviceId;
  final DateTime createdAt;

  /// `close` (automatic, after closing the day) or `manual`.
  final String reason;

  /// The closed day (ISO date) for automatic backups.
  final String? day;
  final int bodyLength;

  /// The backup-password and master slots that unlock the data key (D21).
  /// Empty in backups made before key slots existed.
  final List<Object?> keySlots;

  Map<String, Object?> toJson() => {
    'format': format,
    'app_version': appVersion,
    'schema_version': schemaVersion,
    'pharmacy_id': pharmacyId,
    'device_id': deviceId,
    'created_at': createdAt.millisecondsSinceEpoch,
    'reason': reason,
    'day': day,
    'body_length': bodyLength,
    'key_slots': keySlots,
  };
}

/// A backup file on the device.
class BackupInfo {
  const BackupInfo(this.file, this.header);
  final File file;
  final BackupHeader header;
}

/// The outcome of the latest backup attempt, for the screens to show.
class BackupStatus {
  const BackupStatus.saved(BackupInfo this.backup, this.at) : error = null;
  const BackupStatus.failed(Object this.error, this.at) : backup = null;
  final BackupInfo? backup;
  final Object? error;
  final DateTime at;
  bool get ok => backup != null;
}

/// Thrown when a file is not a backup, or is damaged.
class BackupFormatException implements Exception {
  BackupFormatException(this.message);
  final String message;
  @override
  String toString() => 'BackupFormatException: $message';
}

/// Writes and checks backup files (F16).
///
/// File layout: `PHBK`, a 4-byte big-endian header length, the header as
/// UTF-8 JSON, the body, then the SHA-256 of the body (32 bytes). The body is
/// a consistent snapshot of the database taken with `VACUUM INTO`; SQLCipher
/// writes it encrypted with the same data key (AES-256, with an HMAC on every
/// page), so the snapshot never touches the disk unencrypted.
class BackupService {
  BackupService(
    this._db,
    this._ctx,
    this.directory, {
    this.keep = 14,
    DateTime Function()? clock,
    this.slots,
  }) : _clock = clock ?? DateTime.now;

  /// The key slots that travel in each backup (D21): backup password and
  /// master. Null in tests that do not need them.
  final Future<List<KeySlot>> Function()? slots;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final Directory directory;

  /// How many backups stay on the device; older ones are deleted.
  final int keep;
  final DateTime Function() _clock;

  /// The latest attempt in this run of the app.
  final ValueNotifier<BackupStatus?> lastStatus = ValueNotifier(null);

  /// Takes a backup now. Never throws: a failure is returned and kept in
  /// [lastStatus], because a failed backup must not undo the close.
  Future<BackupStatus> create({String reason = 'manual', String? day}) async {
    final at = _clock();
    try {
      final info = await _write(reason, day, at);
      await _prune();
      return lastStatus.value = BackupStatus.saved(info, at);
    } catch (e) {
      return lastStatus.value = BackupStatus.failed(e, at);
    }
  }

  Future<BackupInfo> _write(String reason, String? day, DateTime at) async {
    await directory.create(recursive: true);
    final stamp = _stamp(at);
    var target = File(p.join(directory.path, 'pharmacy-$stamp.phbk'));
    for (var n = 2; await target.exists(); n++) {
      target = File(p.join(directory.path, 'pharmacy-$stamp-$n.phbk'));
    }
    final snapshot = File('${target.path}.snapshot');
    final part = File('${target.path}.part');
    try {
      if (await snapshot.exists()) await snapshot.delete();
      await _db.customStatement('VACUUM INTO ?', [snapshot.path]);
      final length = await snapshot.length();
      final header = BackupHeader(
        format: backupFormatVersion,
        appVersion: appVersion,
        schemaVersion: _db.schemaVersion,
        pharmacyId: _ctx.pharmacyId,
        deviceId: _ctx.deviceId,
        createdAt: at.toUtc(),
        reason: reason,
        day: day,
        bodyLength: length,
        keySlots: [
          for (final k in await slots?.call() ?? const <KeySlot>[]) k.toJson(),
        ],
      );
      final headerBytes = utf8.encode(jsonEncode(header.toJson()));
      final out = part.openWrite();
      try {
        out.add(ascii.encode(backupMagic));
        out.add(_uint32(headerBytes.length));
        out.add(headerBytes);
        final digest = _DigestSink();
        final hash = sha256.startChunkedConversion(digest);
        await for (final chunk in snapshot.openRead()) {
          out.add(chunk);
          hash.add(chunk);
        }
        hash.close();
        out.add(digest.value!.bytes);
        await out.flush();
      } finally {
        await out.close();
      }
      // Only a complete file gets the .phbk name.
      await part.rename(target.path);
      return BackupInfo(target, header);
    } finally {
      for (final f in [snapshot, part]) {
        if (await f.exists()) await f.delete();
      }
    }
  }

  /// The backups on the device, newest first.
  Future<List<BackupInfo>> list() async {
    if (!await directory.exists()) return const [];
    final out = <BackupInfo>[];
    await for (final e in directory.list()) {
      if (e is! File || !e.path.endsWith('.phbk')) continue;
      try {
        out.add(BackupInfo(e, await readBackupHeader(e)));
      } on Object {
        // Not readable as a backup; leave it alone.
      }
    }
    out.sort((a, b) => b.header.createdAt.compareTo(a.header.createdAt));
    return out;
  }

  Future<void> _prune() async {
    final all = await list();
    for (final old in all.skip(keep)) {
      await old.file.delete();
    }
  }

  static String _stamp(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)}-${two(t.hour)}${two(t.minute)}';
  }
}

Uint8List _uint32(int v) =>
    Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.big);

class _DigestSink implements Sink<Digest> {
  Digest? value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

/// Reads the header without checking the body.
Future<BackupHeader> readBackupHeader(File f) async {
  final raf = await f.open();
  try {
    final start = await raf.read(8);
    if (start.length < 8 || ascii.decode(start.sublist(0, 4)) != backupMagic) {
      throw BackupFormatException('Not a backup file');
    }
    final len = ByteData.sublistView(start, 4).getUint32(0, Endian.big);
    if (len > 1 << 20) throw BackupFormatException('Header too large');
    final bytes = await raf.read(len);
    if (bytes.length != len) throw BackupFormatException('Header cut short');
    final header = BackupHeader.fromJson(
      jsonDecode(utf8.decode(bytes)) as Map<String, Object?>,
    );
    if (header.format > backupFormatVersion) {
      throw BackupFormatException('Made by a newer version of the app');
    }
    return header;
  } on FormatException catch (e) {
    throw BackupFormatException('Damaged header: ${e.message}');
  } finally {
    await raf.close();
  }
}

/// Checks the file end to end: header, body length and SHA-256. Throws
/// [BackupFormatException] when anything is wrong. Restore (issue #28) runs
/// this before touching the current data.
Future<BackupHeader> verifyBackup(File f) async {
  final header = await readBackupHeader(f);
  final bodyStart = await _bodyStart(f);
  final total = await f.length();
  if (total != bodyStart + header.bodyLength + 32) {
    throw BackupFormatException('File is cut short or has extra data');
  }
  final digest = _DigestSink();
  final hash = sha256.startChunkedConversion(digest);
  await for (final chunk in f.openRead(
    bodyStart,
    bodyStart + header.bodyLength,
  )) {
    hash.add(chunk);
  }
  hash.close();
  final stored = await f
      .openRead(bodyStart + header.bodyLength)
      .fold<List<int>>([], (a, b) => a..addAll(b));
  if (!listEquals(stored, digest.value!.bytes)) {
    throw BackupFormatException('Checksum does not match');
  }
  return header;
}

/// Writes the database snapshot inside a verified backup to [dest].
Future<BackupHeader> extractSnapshot(File backup, File dest) async {
  final header = await verifyBackup(backup);
  final start = await _bodyStart(backup);
  final sink = dest.openWrite();
  try {
    await sink.addStream(backup.openRead(start, start + header.bodyLength));
  } finally {
    await sink.close();
  }
  return header;
}

Future<int> _bodyStart(File f) async {
  final raf = await f.open();
  try {
    final start = await raf.read(8);
    return 8 + ByteData.sublistView(start, 4).getUint32(0, Endian.big);
  } finally {
    await raf.close();
  }
}
