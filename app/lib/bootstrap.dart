import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'data/backup/backup_service.dart';
import 'data/db/app_database.dart' hide KeySlot;
import 'data/db/connection.dart';
import 'data/dev/demo_seed.dart';
import 'data/library/library_store.dart';
import 'data/printing/receipt_printer.dart';
import 'data/printing/windows_printers.dart';
import 'data/repositories/drift_accounts_repository.dart';
import 'data/repositories/drift_audit_log_repository.dart';
import 'data/repositories/drift_catalogue_repository.dart';
import 'data/repositories/drift_day_close_repository.dart';
import 'data/repositories/drift_instruction_repository.dart';
import 'data/repositories/drift_order_repository.dart';
import 'data/repositories/drift_library_repository.dart';
import 'data/repositories/drift_movement_repository.dart';
import 'data/repositories/drift_pricing_repository.dart';
import 'data/repositories/drift_purchase_repository.dart';
import 'data/repositories/drift_sales_repository.dart';
import 'data/repositories/drift_settings_repository.dart';
import 'data/repositories/drift_stock_report_repository.dart';
import 'data/repositories/drift_user_repository.dart';
import 'data/support/app_log.dart';
import 'domain/catalogue/catalogue.dart' show isoDate;
import 'domain/device_context.dart';
import 'domain/library/library.dart';
import 'domain/repositories.dart';
import 'domain/users/users.dart';
import 'security/key_slots.dart';
import 'security/public_keys.dart';
import 'security/vault.dart';

/// Everything screens need, built once at start-up (the composition root).
class AppServices {
  AppServices({
    required this.database,
    required this.context,
    required this.catalogue,
    required this.purchases,
    required this.reports,
    required this.sales,
    required this.pricing,
    required this.accounts,
    required this.closes,
    required this.users,
    required this.printer,
    required this.movements,
    required this.audit,
    required this.settings,
    required this.libraryLinks,
    required this.instructions,
    required this.orders,
    this.log,
    this.library,
    this.backups,
    this.vault,
    this.dataKey,
    this.demo = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  factory AppServices.fromDatabase(
    AppDatabase db,
    DeviceContext ctx, {
    DateTime Function()? clock,
    PinHasher hasher = const PinHasher(),
    Directory? backupDir,
    Future<List<KeySlot>> Function()? backupSlots,
    Vault? vault,
    Uint8List? dataKey,
    LibraryStore? library,
    AppLog? log,
    ReceiptPrinter? printer,
    bool demo = false,
  }) {
    final movements = DriftMovementRepository(db, ctx);
    final audit = DriftAuditLogRepository(db, ctx);
    final settings = DriftSettingsRepository(db, ctx);
    final catalogue = DriftCatalogueRepository(
      db,
      ctx,
      audit,
      movements: movements,
    );
    final backups = backupDir == null
        ? null
        : BackupService(db, ctx, backupDir, clock: clock, slots: backupSlots);
    return AppServices(
      database: db,
      context: ctx,
      catalogue: catalogue,
      purchases: DriftPurchaseRepository(db, ctx, movements),
      reports: DriftStockReportRepository(db, movements, audit),
      sales: DriftSalesRepository(db, ctx, catalogue, movements, audit),
      pricing: DriftPricingRepository(db, ctx, settings, audit),
      accounts: DriftAccountsRepository(db, ctx, movements),
      closes: DriftDayCloseRepository(
        db,
        ctx,
        afterClose: backups == null
            ? null
            : (c) => backups.create(reason: 'close', day: isoDate(c.day)),
      ),
      users: DriftUserRepository(db, ctx, settings, audit, hasher: hasher),
      printer: printer ?? ReceiptPrinter(legacy: settings),
      movements: movements,
      audit: audit,
      settings: settings,
      libraryLinks: DriftLibraryRepository(db, ctx, catalogue, audit),
      library: library,
      instructions: DriftInstructionRepository(db, ctx),
      orders: DriftOrderRepository(db, ctx),
      log: log,
      backups: backups,
      vault: vault,
      dataKey: dataKey,
      demo: demo,
      clock: clock,
    );
  }

  final AppDatabase database;
  final DeviceContext context;
  final CatalogueRepository catalogue;
  final PurchaseRepository purchases;
  final StockReportRepository reports;
  final SalesRepository sales;
  final PricingRepository pricing;
  final AccountsRepository accounts;
  final DayCloseRepository closes;
  final UserRepository users;
  final ReceiptPrinter printer;
  final MovementRepository movements;
  final AuditLogRepository audit;
  final SettingsRepository settings;
  final LibraryRepository libraryLinks;
  final InstructionRepository instructions;
  final OrderRepository orders;

  /// Errors on this device, for the support file (F20).
  final AppLog? log;

  /// The installed medicine library (F13); null in demo mode and in tests
  /// that do not need it.
  final LibraryStore? library;

  /// Verifies and installs a library file, then applies the merge rules to
  /// the pharmacy's medicines. Loading the same file again is safe.
  Future<LibraryMergeResult> installLibrary(Uint8List bytes) async {
    final lib = await library!.install(bytes);
    return libraryLinks.merge(lib.items, userId: userId);
  }

  /// Backups on this device (F16). Null in tests that do not need them.
  final BackupService? backups;

  /// The device's key files; null in tests and demo mode.
  final Vault? vault;

  /// The open data key, kept in memory only, for rewriting key slots.
  final Uint8List? dataKey;

  /// Demo mode (D11): made-up data, no backups.
  final bool demo;
  final DateTime Function() _clock;

  /// The signed-in user. In single-user mode (the default, D5) this is always
  /// the owner; with roles on, the lock screen sets it.
  final ValueNotifier<AppUser> currentUser = ValueNotifier(AppUser.soleOwner);

  /// Who every action is recorded as.
  String get userId => currentUser.value.id;
  AppUser get user => currentUser.value;

  /// Today's calendar date in local time, as UTC midnight.
  DateTime get today {
    final n = _clock();
    return DateTime.utc(n.year, n.month, n.day);
  }

  Future<String?> pharmacyName() => settings.read('pharmacy_name');

  static const _logoKey = 'pharmacy_logo';

  /// The logo printed on receipts, as PNG. It is kept in the settings table,
  /// so it is encrypted and travels in every backup.
  Future<Uint8List?> pharmacyLogo() async {
    final v = await settings.read(_logoKey);
    if (v == null || v.isEmpty) return null;
    try {
      return base64Decode(v);
    } on FormatException {
      return null;
    }
  }

  Future<void> savePharmacyLogo(Uint8List? png) =>
      settings.write(_logoKey, png == null ? '' : base64Encode(png));
}

/// Opens the encrypted database with [dataKey] and builds the services.
Future<AppServices> openAppServices(Vault vault, Uint8List dataKey) async {
  final id = await vault.identity();
  final db = AppDatabase(openEncryptedDatabase(vault.databaseFile, dataKey));
  final ctx = DeviceContext(pharmacyId: id.pharmacyId, deviceId: id.deviceId);
  final printer = devicePrinter(
    vault.dir,
    legacy: DriftSettingsRepository(db, ctx),
  );
  // Moves a choice saved before D18 out of the database on the first start.
  await printer.load();
  return AppServices.fromDatabase(
    db,
    ctx,
    backupDir: vault.backupDir,
    backupSlots: () async => (await vault.keys()).forBackup,
    vault: vault,
    dataKey: dataKey,
    printer: printer,
    log: AppLog(File(p.join(vault.dir.path, 'errors.log'))),
    library: LibraryStore(vault.dir, publicKey: hexBytes(signingPublicKeyHex)),
  );
}

/// This device's printer (D18), kept beside the database, not in it.
ReceiptPrinter devicePrinter(Directory dir, {SettingsRepository? legacy}) =>
    ReceiptPrinter(
      file: File(p.join(dir.path, 'printer.json')),
      legacy: legacy,
      system: Platform.isWindows ? const WindowsPrintQueue() : null,
    );

/// The demo key. Not a secret: demo data is made up (D11) and the demo
/// database is a separate file.
final _demoKey = Uint8List.fromList(List.generate(32, (i) => 0xD0 ^ i));

/// Demo mode (D11): a separate database with made-up data and no backups.
/// It starts fresh every time and marks what it prints, so it cannot stand in
/// for a real pharmacy.
Future<AppServices> openDemoServices(Directory dir) async {
  await dir.create(recursive: true);
  final file = File(p.join(dir.path, 'demo.db'));
  for (final suffix in ['', '-wal', '-shm']) {
    final f = File('${file.path}$suffix');
    if (await f.exists()) await f.delete();
  }
  final db = AppDatabase(openEncryptedDatabase(file, _demoKey));
  final s = AppServices.fromDatabase(
    db,
    DeviceContext(pharmacyId: 'DEMO', deviceId: 'DEMO'),
    // In memory: trying the demo does not change the pharmacy's printer.
    printer: ReceiptPrinter(
      system: Platform.isWindows ? const WindowsPrintQueue() : null,
    ),
    demo: true,
  );
  await seedDemoData(
    catalogue: s.catalogue,
    purchases: s.purchases,
    settings: s.settings,
    today: s.today,
    userId: s.userId,
  );
  return s;
}
