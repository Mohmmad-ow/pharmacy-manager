// Search on a large catalogue (issue #14): 20,000 medicines in an encrypted
// file, opened the same way as in the app.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/db/connection.dart';

import '../support/test_app.dart';

const count = 20000;

/// Fills [db] with [count] medicines, each with three units, two batches and
/// six movements, using SQL so that it takes seconds and not minutes.
Future<void> fill(AppDatabase db) async {
  const base = "'p', 'd', 1766000000000, 1766000000000";
  const cols = 'pharmacy_id, device_id, created_at, updated_at';
  String numbers(int n) =>
      'WITH RECURSIVE n(i) AS (SELECT 0 UNION ALL SELECT i + 1 FROM n '
      'WHERE i < ${n - 1}) ';
  String pick(String i, List<String> xs) =>
      "CASE $i % ${xs.length} ${[for (final (k, x) in xs.indexed) "WHEN $k THEN '$x'"].join(' ')} END";
  const ar = [
    'بنا',
    'أمو',
    'فول',
    'كون',
    'زير',
    'لوس',
    'نور',
    'إيب',
    'دكسا',
    'مترو',
    'سيف',
  ];
  const ar2 = ['دول', 'كسيل', 'تارين', 'كور', 'تك', 'يك', 'فاسك'];
  const en = [
    'Pana',
    'Amo',
    'Vol',
    'Con',
    'Zyr',
    'Los',
    'Nor',
    'Ibu',
    'Dexa',
    'Metro',
    'Cef',
  ];
  const en2 = ['dol', 'xil', 'taren', 'cor', 'tec', 'ec', 'vasc'];
  const sci = [
    'paracetamol',
    'amoxicillin',
    'diclofenac',
    'bisoprolol',
    'cetirizine',
    'omeprazole',
    'amlodipine',
    'ibuprofen',
    'dexamethasone',
    'metronidazole',
    'cefixime',
    'azithromycin',
    'metformin',
  ];
  await db.transaction(() async {
    await db.customStatement(
      '${numbers(count)}INSERT INTO medicines (id, $cols, trade_name_ar, '
      'trade_name_en, scientific_name, strength, form, base_unit, price_iqd, '
      'barcode, min_stock_base, category) '
      "SELECT printf('M%06d', i), $base, "
      "${pick('i', ar)} || ${pick('(i / 11)', ar2)} || ' ' || i, "
      "${pick('i', en)} || ${pick('(i / 11)', en2)} || ' ' || i, "
      "${pick('i', sci)}, (i % 9 + 1) * 50 || ' mg', 'tablet', 'tablet', "
      "100 + i % 900, printf('629%010d', i), 20, 'c' || (i % 12) FROM n",
    );
    for (final (kind, size, sale) in [
      ('box', 20, 1),
      ('strip', 10, 0),
      ('unit', 1, 0),
    ]) {
      await db.customStatement(
        '${numbers(count)}INSERT INTO units (id, $cols, medicine_id, name, '
        'base_per_unit, is_default_sale) '
        "SELECT printf('U$kind%06d', i), $base, printf('M%06d', i), '$kind', $size, $sale FROM n",
      );
    }
    await db.customStatement(
      '${numbers(count * 2)}INSERT INTO batches (id, $cols, medicine_id, '
      'batch_no, expiry_date, cost_per_base_iqd) '
      "SELECT printf('B%06d', i), $base, printf('M%06d', i / 2), 'L' || i, "
      "date('2027-01-01', '+' || (i % 700) || ' days'), 80 FROM n",
    );
    await db.customStatement(
      '${numbers(count * 6)}INSERT INTO movements (id, $cols, device_seq, kind, ref_type, ref_id, user_id, batch_id, qty_base) '
      "SELECT printf('V%07d', i), $base, i + 1, 'adjust', 'adjust', 'x', 'u', printf('B%06d', i / 3), "
      'CASE i % 3 WHEN 0 THEN 100 ELSE -10 END FROM n',
    );
  });
}

void main() {
  late Directory dir;
  late AppServices s;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('pm_speed');
    final db = AppDatabase(
      openEncryptedDatabase(File('${dir.path}/speed.db'), Uint8List(32)),
    );
    s = testServices(db: db);
    await fill(db);
  });

  tearDownAll(() async {
    await s.database.close();
    await dir.delete(recursive: true);
  });

  /// The middle of five runs, in milliseconds.
  Future<int> ms(Future<void> Function() f) async {
    final all = <int>[];
    for (var i = 0; i < 5; i++) {
      // Let drift forget the last result; each run must do the work.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final w = Stopwatch()..start();
      await f();
      all.add(w.elapsedMilliseconds);
    }
    return (all..sort())[2];
  }

  // The goal is 100 ms on a tablet. The bound is wide because build servers
  // are slow and busy; without the indexes a search takes minutes.
  test('searching $count medicines is quick', () async {
    final times = <String, int>{};
    Future<void> measure(String name, Future<void> Function() f) async =>
        times[name] = await ms(f);
    Future<void> search(String q, {int? limit = 100}) => s.catalogue
        .watchMedicines(query: q, limit: limit, today: s.today)
        .first;

    for (final q in ['p', 'بنادول', 'panadol 12', '6290000012345', 'zzzz']) {
      await measure(q, () => search(q));
    }
    await measure('stock page: pana', () => search('pana', limit: null));
    await measure('stock page: p', () => search('p', limit: null));
    await measure(
      'barcode',
      () => s.sales.findByBarcode('6290000012345', today: s.today),
    );
    await measure('batches', () => s.catalogue.batches('M000007'));
    // ignore: avoid_print
    print(times);
    for (final e in times.entries) {
      expect(
        e.value,
        lessThan(e.key == 'stock page: p' ? 3000 : 600),
        reason: e.key,
      );
    }
    expect(
      (await s.sales.findByBarcode('6290000012345', today: s.today))?.id,
      'M012345',
    );
  });
}
