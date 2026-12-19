// Enforces the sync-ready checklist (docs/architecture/sync-ready.md) on every
// table, so a new table cannot quietly break later syncing.
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';

import '../support/test_db.dart';

/// Tables that are append-only: no version and no soft delete.
const appendOnly = {'movements', 'audit_log'};

void main() {
  late AppDatabase db;
  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  test('every table has the sync-ready columns', () {
    expect(db.allTables, isNotEmpty);
    for (final table in db.allTables) {
      final name = table.actualTableName;
      final cols = {for (final c in table.$columns) c.name: c};

      // Rule 1: text ULID primary key named id.
      expect(table.$primaryKey.map((c) => c.name), [
        'id',
      ], reason: '$name primary key');
      expect(cols['id']!.type, DriftSqlType.string, reason: '$name.id is text');

      // Rule 2: who and where.
      for (final c in ['pharmacy_id', 'device_id']) {
        expect(cols[c]?.type, DriftSqlType.string, reason: '$name.$c');
        expect(cols[c]!.$nullable, isFalse, reason: '$name.$c not null');
      }

      // Rule 9: UTC millisecond timestamps.
      for (final c in ['created_at', 'updated_at']) {
        expect(cols[c]?.type, DriftSqlType.int, reason: '$name.$c');
      }

      if (appendOnly.contains(name)) {
        expect(
          cols.containsKey('version'),
          isFalse,
          reason: '$name is append-only',
        );
        expect(
          cols.containsKey('deleted_at'),
          isFalse,
          reason: '$name is append-only',
        );
      } else {
        // Rules 3 and 4: version counter and soft delete.
        expect(
          cols['version']?.type,
          DriftSqlType.int,
          reason: '$name.version',
        );
        expect(
          cols['deleted_at']?.$nullable,
          isTrue,
          reason: '$name.deleted_at',
        );
      }

      // Rule 8: no floating point anywhere. Money is integer.
      for (final c in table.$columns) {
        expect(
          c.type,
          isNot(DriftSqlType.double),
          reason: '$name.${c.name} must not be REAL',
        );
      }
    }
  });

  test('no auto-increment keys', () async {
    final rows = await db
        .customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'table' AND sql LIKE '%AUTOINCREMENT%'",
        )
        .get();
    expect(rows, isEmpty);
  });

  test('movements are unique per device sequence', () async {
    final rows = await db
        .customSelect("SELECT sql FROM sqlite_master WHERE name = 'movements'")
        .get();
    expect(
      rows.single.read<String>('sql'),
      contains('UNIQUE ("device_id", "device_seq")'),
    );
  });

  test('balance views exist', () async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'view' ORDER BY name",
        )
        .get();
    expect(rows.map((r) => r.read<String>('name')), [
      'batch_stock',
      'medicine_stock',
      'party_balances',
    ]);
  });
}
