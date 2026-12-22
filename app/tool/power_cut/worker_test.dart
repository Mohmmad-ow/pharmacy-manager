// ignore_for_file: avoid_print
// Power-cut worker (issue #29). Not part of the normal test run: the runner
// (run.dart) starts it, kills it partway through, and starts it again.
//
// PC_DIR  folder with the vault (keys.json, pharmacy.db)
// PC_MODE seed | sell | check
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/dev/demo_seed.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/sales/sale.dart';
import 'package:pharmacy_manager/security/key_slots.dart';
import 'package:pharmacy_manager/security/vault.dart';

const pin = '424242';

void main() {
  final dir = Directory(Platform.environment['PC_DIR']!);
  final mode = Platform.environment['PC_MODE']!;
  final vault = Vault(
    dir,
    fingerprint: () async => 'power-cut-test',
    kdf: KdfParams.fast,
  );
  final log = File('${dir.path}/committed.log');

  test('power cut: $mode', () async {
    if (mode == 'seed') {
      await dir.create(recursive: true);
      final key = newDataKey();
      await vault.createKeys(key, pin: pin, backupPassword: 'power cut pw');
      final s = await openAppServices(vault, key);
      await seedDemoData(
        catalogue: s.catalogue,
        purchases: s.purchases,
        settings: s.settings,
        today: s.today,
        userId: s.userId,
      );
      await s.database.close();
      print('SEEDED');
      return;
    }

    final s = await openAppServices(vault, await vault.unlock(pin));
    if (mode == 'check') {
      final problems = await check(s, log);
      await s.database.close();
      print(problems.isEmpty ? 'CHECK OK' : 'CHECK FAILED $problems');
      expect(problems, isEmpty);
      return;
    }

    // sell: one-tablet sales across the stock until killed.
    final meds = await s.catalogue.watchMedicines(today: s.today).first;
    final sink = log.openSync(mode: FileMode.append);
    print('SELLING');
    for (var i = 0; ; i++) {
      final m = meds[i % meds.length];
      final units = await s.catalogue.units(m.id);
      final u = units.last;
      try {
        final id = await s.sales.commit(
          SaleDraft(
            lines: [
              CartLine(
                medicineId: m.id,
                nameAr: m.tradeNameAr,
                nameEn: m.tradeNameEn,
                strength: m.strength,
                unitId: u.id,
                unit: u.draft.saleUnit,
                qty: 1,
                price: const Iqd(250),
              ),
            ],
          ),
          userId: s.userId,
          today: s.today,
        );
        // Written only after the commit returned: every line here must be
        // in the database after any kill.
        final r = await s.sales.sale(id);
        sink.writeStringSync('${r!.record.receiptNo}\n');
        sink.flushSync();
      } on Object catch (e) {
        if ('$e'.contains('stock') || '$e'.contains('Stock')) continue;
        rethrow;
      }
    }
  }, timeout: Timeout.none);
}

/// What must hold after any kill.
Future<List<String>> check(AppServices s, File log) async {
  final db = s.database;
  final problems = <String>[];
  Future<int> n(String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first as int;
  Future<List<String>> col(String sql) async => [
    for (final r in await db.customSelect(sql).get()) '${r.data.values.first}',
  ];

  final integrity = await col('PRAGMA integrity_check');
  if (integrity.join() != 'ok') problems.add('integrity: $integrity');
  final fk = await col('PRAGMA foreign_key_check');
  if (fk.isNotEmpty) problems.add('foreign keys: $fk');
  if (await n(
        'SELECT count(*) FROM sales s WHERE NOT EXISTS '
        '(SELECT 1 FROM sale_lines l WHERE l.sale_id = s.id)',
      ) >
      0) {
    problems.add('a sale without lines');
  }
  if (await n(
        'SELECT count(*) FROM sale_lines l WHERE NOT EXISTS '
        "(SELECT 1 FROM movements m WHERE m.ref_type = 'sale_line' "
        'AND m.ref_id = l.id)',
      ) >
      0) {
    problems.add('a sale line without its stock movement');
  }
  if (await n(
        "SELECT count(*) FROM movements m WHERE m.ref_type = 'sale_line' "
        'AND NOT EXISTS (SELECT 1 FROM sale_lines l WHERE l.id = m.ref_id)',
      ) >
      0) {
    problems.add('a stock movement for a sale line that is not there');
  }
  if (await n(
        'SELECT count(*) FROM (SELECT receipt_no FROM sales '
        'GROUP BY receipt_no HAVING count(*) > 1)',
      ) >
      0) {
    problems.add('a receipt number used twice');
  }
  if (await n(
        'SELECT count(*) FROM (SELECT device_id FROM movements GROUP BY '
        'device_id HAVING max(device_seq) != count(*))',
      ) >
      0) {
    problems.add('a gap in the movement sequence');
  }
  final logged = log.existsSync()
      ? log.readAsLinesSync().where((l) => l.isNotEmpty).toSet()
      : <String>{};
  final stored = (await col('SELECT receipt_no FROM sales')).toSet();
  final lost = logged.difference(stored);
  if (lost.isNotEmpty) problems.add('lost committed sales: $lost');
  print(jsonEncode({'sales': stored.length, 'logged': logged.length}));
  return problems;
}
