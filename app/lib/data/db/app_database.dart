import 'package:drift/drift.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Medicines,
    MedicineBarcodes,
    Units,
    Batches,
    Suppliers,
    Customers,
    Purchases,
    PurchaseLines,
    Sales,
    SaleLines,
    Movements,
    Payments,
    DayCloses,
    Users,
    Expenses,
    PriceRules,
    InstructionTemplates,
    OrderTemplates,
    OrderTemplateLines,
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
  int get schemaVersion => currentSchema;

  /// The schema this build writes; restore refuses newer backups.
  static const currentSchema = 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createIndexes();
    },
    onUpgrade: (m, from, to) async {
      // 1 → 2 (M3): quick add, payments, daily close, expense details.
      if (from < 2) {
        await m.addColumn(medicines, medicines.incomplete);
        await m.addColumn(expenses, expenses.fromCash);
        await m.addColumn(expenses, expenses.userId);
        await m.createTable(medicineBarcodes);
        await m.createTable(payments);
        await m.createTable(dayCloses);
        await customStatement(_idxMovementsCreated);
        await customStatement(_idxExtraBarcodes);
      }
      // 2 → 3 (M5): medicine library.
      if (from < 3) {
        await m.addColumn(medicines, medicines.libraryBase);
        await m.addColumn(medicines, medicines.libraryRemoved);
      }
      // 3 → 4: order templates.
      if (from < 4) {
        await m.createTable(orderTemplates);
        await m.createTable(orderTemplateLines);
      }
      // 4 → 5: indexes that keep a large catalogue fast.
      if (from < 5) {
        for (final sql in _idxLargeCatalogue) {
          await customStatement(sql);
        }
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static const _idxMovementsCreated =
      'CREATE INDEX idx_movements_created ON movements (created_at)';

  static const _idxExtraBarcodes =
      'CREATE INDEX idx_medicine_barcodes_code ON medicine_barcodes (code)';

  static const _idxLargeCatalogue = [
    'CREATE INDEX idx_units_medicine ON units (medicine_id)',
    'CREATE INDEX idx_medicine_barcodes_medicine ON medicine_barcodes (medicine_id)',
    'CREATE INDEX idx_sales_created ON sales (created_at)',
    'CREATE INDEX idx_sale_lines_sale ON sale_lines (sale_id)',
    'CREATE INDEX idx_sale_lines_batch ON sale_lines (batch_id)',
  ];

  Future<void> _createIndexes() async {
    for (final sql in const [
      'CREATE INDEX idx_movements_batch ON movements (batch_id)',
      'CREATE INDEX idx_movements_party ON movements (party_type, party_id)',
      'CREATE INDEX idx_batches_medicine ON batches (medicine_id, expiry_date)',
      'CREATE INDEX idx_medicines_barcode ON medicines (barcode)',
      'CREATE INDEX idx_medicines_scientific ON medicines (scientific_name, strength, form)',
      'CREATE INDEX idx_audit_log_created ON audit_log (created_at)',
      _idxMovementsCreated,
      _idxExtraBarcodes,
      ..._idxLargeCatalogue,
    ]) {
      await customStatement(sql);
    }
  }
}
