import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/backup/backup_service.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/db/connection.dart';
import 'package:pharmacy_manager/domain/close/day_close.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/users/users.dart';
import 'package:pharmacy_manager/version.dart';

import '../support/test_db.dart';

void main() {
  late Directory tmp;
  late Directory backups;
  late TestClock clock;
  late AppServices s;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('pm-backup');
    backups = Directory('${tmp.path}/backups');
    clock = TestClock();
    final db = AppDatabase(
      openEncryptedDatabase(File('${tmp.path}/pharmacy.db'), testKey),
    );
    s = AppServices.fromDatabase(
      db,
      testContext(clock),
      clock: () => clock.now,
      hasher: const PinHasher.fast(),
      backupDir: backups,
    );
  });

  tearDown(() async {
    await s.database.close();
    await tmp.delete(recursive: true);
  });

  Future<File> closeToday() async {
    await s.closes.addExpense(
      ExpenseDraft(
        kind: ExpenseKind.generator,
        amount: const Iqd(25000),
        day: s.today,
      ),
      userId: 'owner',
    );
    await s.closes.close(s.today, Iqd.zero, userId: 'owner');
    final st = s.backups!.lastStatus.value!;
    expect(st.ok, isTrue, reason: '${st.error}');
    return st.backup!.file;
  }

  test('closing the day saves a backup that holds the close', () async {
    final f = await closeToday();
    expect(f.path, endsWith('pharmacy-2026-12-19-0900.phbk'));
    final header = await verifyBackup(f);
    expect(header.reason, 'close');
    expect(header.day, '2026-12-19');
    expect(header.schemaVersion, s.database.schemaVersion);
    expect(header.appVersion, appVersion);
    expect(header.pharmacyId, 'PHARM-1');
    expect(header.deviceId, 'DEV-A');

    // No temporary files are left behind.
    final names = backups.listSync().map(
      (e) => e.path.split(RegExp(r'[\\/]')).last,
    );
    expect(names, ['pharmacy-2026-12-19-0900.phbk']);

    // The body is still encrypted: it is not a plain SQLite file.
    final snap = File('${tmp.path}/restored.db');
    await extractSnapshot(f, snap);
    final start = String.fromCharCodes((await snap.readAsBytes()).take(15));
    expect(start, isNot('SQLite format 3'));

    // It opens with the data key and holds the day's records.
    final restored = AppDatabase(openEncryptedDatabase(snap, testKey));
    final closes = await restored.select(restored.dayCloses).get();
    final expenses = await restored.select(restored.expenses).get();
    await restored.close();
    expect(closes.single.day, '2026-12-19');
    expect(expenses.single.amountIqd, 25000);
  });

  test('a damaged or cut file is refused', () async {
    final f = await closeToday();
    final bytes = await f.readAsBytes();

    final flipped = File('${tmp.path}/flipped.phbk')
      ..writeAsBytesSync([...bytes]..[bytes.length ~/ 2] ^= 0xff);
    await expectLater(
      verifyBackup(flipped),
      throwsA(isA<BackupFormatException>()),
    );

    final cut = File('${tmp.path}/cut.phbk')
      ..writeAsBytesSync(bytes.sublist(0, bytes.length - 100));
    await expectLater(verifyBackup(cut), throwsA(isA<BackupFormatException>()));

    final other = File('${tmp.path}/other.phbk')..writeAsStringSync('hello');
    await expectLater(
      verifyBackup(other),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('only the newest 14 are kept', () async {
    for (var i = 0; i < 16; i++) {
      final st = await s.backups!.create();
      expect(st.ok, isTrue);
      clock.advance(const Duration(hours: 1));
    }
    final list = await s.backups!.list();
    expect(list, hasLength(14));
    // The two oldest (09:00 and 10:00) are gone.
    expect(list.last.file.path, endsWith('pharmacy-2026-12-19-1100.phbk'));
    expect(list.first.file.path, endsWith('pharmacy-2026-12-20-0000.phbk'));
  });

  test('two backups in the same minute get separate files', () async {
    await s.backups!.create();
    final second = await s.backups!.create();
    expect(
      second.backup!.file.path,
      endsWith('pharmacy-2026-12-19-0900-2.phbk'),
    );
    expect(await s.backups!.list(), hasLength(2));
  });

  test('a failed backup never undoes the close', () async {
    // A file where the backup folder should be makes every write fail.
    await File(backups.path).writeAsString('in the way');
    await s.closes.close(s.today, Iqd.zero, userId: 'owner');
    expect(await s.closes.closeOf(s.today), isNotNull);
    final st = s.backups!.lastStatus.value!;
    expect(st.ok, isFalse);
    expect(st.error, isNotNull);
  });
}
