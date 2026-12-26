// Schema migrations run on databases already in use. This builds a schema 1
// database (the M2 release) and opens it with the current code.
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/db/connection.dart';

import '../support/test_db.dart';

AppDatabase open(File f) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(
    NativeDatabase(
      f,
      setup: (db) => configureEncryptedConnection(db, hexOf(testKey)),
    ),
  );
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('pm_mig_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('schema 1 → 5 keeps data and adds what came later', () async {
    final f = File('${dir.path}/pharmacy.db');

    // Create the current schema, then strip what schema 2 added so the file
    // looks like an M2 database with a medicine in it.
    var db = open(f);
    await db.customStatement('SELECT 1');
    for (final sql in const [
      'DROP TABLE order_template_lines',
      'DROP TABLE order_templates',
      'DROP TABLE medicine_barcodes',
      'DROP TABLE payments',
      'DROP TABLE day_closes',
      'DROP INDEX idx_movements_created',
      'DROP INDEX idx_units_medicine',
      'DROP INDEX idx_sales_created',
      'DROP INDEX idx_sale_lines_sale',
      'DROP INDEX idx_sale_lines_batch',
      'ALTER TABLE medicines DROP COLUMN incomplete',
      'ALTER TABLE medicines DROP COLUMN library_base',
      'ALTER TABLE medicines DROP COLUMN library_removed',
      'ALTER TABLE expenses DROP COLUMN from_cash',
      'ALTER TABLE expenses DROP COLUMN user_id',
      'PRAGMA user_version = 1',
    ]) {
      await db.customStatement(sql);
    }
    await db.customStatement(
      'INSERT INTO medicines (id, pharmacy_id, device_id, created_at, '
      'updated_at, trade_name_ar, trade_name_en, scientific_name, strength, '
      "form, base_unit, price_iqd) VALUES ('M1', 'P', 'D', 0, 0, 'أموكسيل', "
      "'Amoxil', 'Amoxicillin', '500 mg', 'capsule', 'capsule', 250)",
    );
    await db.customStatement(
      'INSERT INTO expenses (id, pharmacy_id, device_id, created_at, '
      "updated_at, kind, amount_iqd, spent_on) VALUES ('E1', 'P', 'D', 0, 0, "
      "'rent', 1000, '2026-12-19')",
    );
    await db.close();

    db = open(f);
    addTearDown(db.close);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, 5);

    final m = await db.select(db.medicines).getSingle();
    expect(m.tradeNameEn, 'Amoxil');
    expect(m.incomplete, isFalse);
    expect(m.libraryBase, isNull);
    expect(m.libraryRemoved, isFalse);
    final e = await db.select(db.expenses).getSingle();
    expect(e.fromCash, isTrue);
    expect(e.userId, 'owner');
    for (final t in [
      'medicine_barcodes',
      'payments',
      'day_closes',
      'order_templates',
      'order_template_lines',
    ]) {
      final rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
            variables: [Variable.withString(t)],
          )
          .get();
      expect(rows, hasLength(1), reason: t);
    }
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name IN "
          "('idx_units_medicine', 'idx_medicine_barcodes_medicine', "
          "'idx_sales_created', 'idx_sale_lines_sale', 'idx_sale_lines_batch')",
        )
        .get();
    expect(indexes, hasLength(5));
  });
}
