import 'package:drift/drift.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Medicines,
    Units,
    Batches,
    Suppliers,
    Customers,
    Purchases,
    PurchaseLines,
    Sales,
    SaleLines,
    Movements,
    Users,
    Expenses,
    PriceRules,
    InstructionTemplates,
    AuditLog,
    Settings,
    License,
    KeySlots,
    SyncState,
  ],
  include: {'views.drift'},
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Drift schema version. Migrations are numbered and never edited after
  /// release; each release note lists this number (docs/build/versions.md).
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  Future<void> _createIndexes() async {
    for (final sql in const [
      'CREATE INDEX idx_movements_batch ON movements (batch_id)',
      'CREATE INDEX idx_movements_party ON movements (party_type, party_id)',
      'CREATE INDEX idx_batches_medicine ON batches (medicine_id, expiry_date)',
      'CREATE INDEX idx_medicines_barcode ON medicines (barcode)',
      'CREATE INDEX idx_medicines_scientific ON medicines (scientific_name, strength, form)',
      'CREATE INDEX idx_audit_log_created ON audit_log (created_at)',
    ]) {
      await customStatement(sql);
    }
  }
}
