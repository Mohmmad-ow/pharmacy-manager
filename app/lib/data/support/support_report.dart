import 'dart:io';

import '../../bootstrap.dart';
import '../../version.dart';
import '../db/app_database.dart';
import 'app_log.dart';

/// The support file (F20): versions, sizes and logged errors. Never names,
/// phone numbers, prices or sales; the owner reads it before sending it.
Future<String> supportReport(AppServices s, {AppLog? log}) async {
  final v = s.vault;
  final db = s.database;
  Future<Object?> one(String sql) async {
    try {
      return (await db.customSelect(sql).getSingle()).data.values.first;
    } on Object catch (e) {
      return 'error ${e.runtimeType}';
    }
  }

  final licence = await v?.licence();
  final library = await s.library?.installed();
  final backups = await s.backups?.list();
  final size = v != null && await v.databaseFile.exists()
      ? await v.databaseFile.length()
      : null;
  final printer = await s.printer.load();
  final lines = <String, Object?>{
    'made': DateTime.now().toUtc().toIso8601String(),
    'app': appVersion,
    'system': '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
    'device code': v == null ? null : (await v.identity()).code,
    'pharmacy id': licence?.pharmacyId,
    'edition': licence?.edition,
    'support until': licence?.supportUntil,
    'demo': s.demo,
    'schema':
        '${await one('PRAGMA user_version')} '
        '(app ${AppDatabase.currentSchema})',
    'integrity': await one('PRAGMA quick_check'),
    'database bytes': size,
    'medicines': await one('SELECT count(*) FROM medicines'),
    'movements': await one('SELECT count(*) FROM movements'),
    'library': library?.info.version,
    'backups': backups?.length,
    'latest backup': backups == null || backups.isEmpty
        ? null
        : backups.first.header.createdAt.toUtc().toIso8601String(),
    'printer': printer.configured
        ? '${printer.connection.name}, ${printer.paper.name}'
        : 'none',
  };
  final errors = log?.read().trim() ?? '';
  return [
    'Pharmacy Manager support file',
    for (final e in lines.entries) '${e.key}: ${e.value ?? '-'}',
    '',
    'Errors:',
    errors.isEmpty ? 'none' : errors,
    '',
  ].join('\n');
}
