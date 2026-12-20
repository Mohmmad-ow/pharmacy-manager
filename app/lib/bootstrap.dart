import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'data/db/app_database.dart';
import 'data/db/connection.dart';
import 'data/repositories/drift_audit_log_repository.dart';
import 'data/repositories/drift_catalogue_repository.dart';
import 'data/repositories/drift_movement_repository.dart';
import 'data/repositories/drift_purchase_repository.dart';
import 'data/repositories/drift_settings_repository.dart';
import 'data/repositories/drift_stock_report_repository.dart';
import 'domain/device_context.dart';
import 'domain/ids/ulid.dart';
import 'domain/repositories.dart';

/// Everything screens need, built once at start-up (the composition root).
class AppServices {
  AppServices({
    required this.database,
    required this.context,
    required this.catalogue,
    required this.purchases,
    required this.reports,
    required this.movements,
    required this.audit,
    required this.settings,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  factory AppServices.fromDatabase(
    AppDatabase db,
    DeviceContext ctx, {
    DateTime Function()? clock,
  }) {
    final movements = DriftMovementRepository(db, ctx);
    final audit = DriftAuditLogRepository(db, ctx);
    return AppServices(
      database: db,
      context: ctx,
      catalogue: DriftCatalogueRepository(db, ctx, audit),
      purchases: DriftPurchaseRepository(db, ctx, movements),
      reports: DriftStockReportRepository(db, movements, audit),
      movements: movements,
      audit: audit,
      settings: DriftSettingsRepository(db, ctx),
      clock: clock,
    );
  }

  final AppDatabase database;
  final DeviceContext context;
  final CatalogueRepository catalogue;
  final PurchaseRepository purchases;
  final StockReportRepository reports;
  final MovementRepository movements;
  final AuditLogRepository audit;
  final SettingsRepository settings;
  final DateTime Function() _clock;

  /// Signed-in user. Users and PINs arrive in M3 (issue #23); until then every
  /// action is recorded as the owner.
  String get userId => 'owner';

  /// Today's calendar date in local time, as UTC midnight.
  DateTime get today {
    final n = _clock();
    return DateTime.utc(n.year, n.month, n.day);
  }

  Future<String?> pharmacyName() => settings.read('pharmacy_name');
}

/// Opens the local encrypted database and builds the services.
///
/// TEMPORARY (issue #27): the data key is kept in a file next to the
/// database so the catalogue can be used during development. M4 replaces this
/// with the owner-PIN and master-key slots from docs/security/encryption.md.
Future<AppServices> openAppServices() async {
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  final ids = await _deviceIdentity(File(p.join(dir.path, 'device.json')));
  final key = await _devKey(File(p.join(dir.path, 'dev-data.key')));
  final db = AppDatabase(
    openEncryptedDatabase(File(p.join(dir.path, 'pharmacy.db')), key),
  );
  final ctx = DeviceContext(pharmacyId: ids.pharmacyId, deviceId: ids.deviceId);
  return AppServices.fromDatabase(db, ctx);
}

Future<({String pharmacyId, String deviceId})> _deviceIdentity(File f) async {
  if (await f.exists()) {
    final m = jsonDecode(await f.readAsString()) as Map<String, Object?>;
    return (
      pharmacyId: m['pharmacy_id'] as String,
      deviceId: m['device_id'] as String,
    );
  }
  // Activation (issue #26) will set the pharmacy ID from the licence.
  final out = (pharmacyId: ulids.next(), deviceId: ulids.next());
  await f.writeAsString(
    jsonEncode({'pharmacy_id': out.pharmacyId, 'device_id': out.deviceId}),
    flush: true,
  );
  return out;
}

Future<Uint8List> _devKey(File f) async {
  if (await f.exists()) {
    final bytes = await f.readAsBytes();
    if (bytes.length == 32) return bytes;
  }
  final r = Random.secure();
  final key = Uint8List.fromList(List.generate(32, (_) => r.nextInt(256)));
  await f.writeAsBytes(key, flush: true);
  return key;
}
