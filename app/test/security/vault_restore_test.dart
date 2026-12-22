import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/backup/backup_service.dart';
import 'package:pharmacy_manager/data/backup/restore.dart';
import 'package:pharmacy_manager/data/db/app_database.dart' hide KeySlot;
import 'package:pharmacy_manager/data/db/connection.dart';
import 'package:pharmacy_manager/domain/audit/audit_entry.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/security/activation.dart';
import 'package:pharmacy_manager/security/key_slots.dart';
import 'package:pharmacy_manager/security/public_keys.dart';
import 'package:pharmacy_manager/security/vault.dart';

final _v = jsonDecode(
  File('test/fixtures/licensing_vectors.json').readAsStringSync(),
) as Map<String, Object?>;

/// A vault whose device code is the one the test vector was issued for is
/// not possible (the code comes from a hash), so these tests check
/// activation against another device and use [activateForTest] otherwise.
Vault testVault(Directory dir) => Vault(
  dir,
  fingerprint: () async => 'test-machine',
  signingPublicKey: hexBytes(_v['signing_public']! as String),
  kdf: KdfParams.fast,
);

/// Writes a licence file as activation would, for this vault's device.
Future<void> activateForTest(Vault v) async {
  final id = await v.identity();
  await v.licenceFile.writeAsString(
    jsonEncode(
      Licence(
        device: id.code.replaceAll('-', ''),
        pharmacyId: 'PHARM',
        pharmacyName: 'Test',
        edition: 'offline',
        maxDevices: 1,
        supportUntil: '2027-12-31',
        issuedAt: '2026-12-21',
        code: _v['activation_code']! as String,
      ).toJson(),
    ),
  );
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('vault'));
  tearDown(() => dir.delete(recursive: true));

  test('a fresh device must be activated; a code for another device '
      'is refused', () async {
    final v = testVault(dir);
    expect(await v.stage(), VaultStage.activate);
    final code = (await v.identity()).code;
    expect(code, matches(RegExp(r'^\w{4}-\w{4}-\w{4}-\w{4}$')));
    // The same device keeps its code.
    expect((await testVault(dir).identity()).code, code);
    await expectLater(
      v.activate(_v['activation_code']! as String),
      throwsA(
        isA<ActivationException>().having(
          (e) => e.problem,
          'problem',
          ActivationProblem.otherDevice,
        ),
      ),
    );
    // A copied licence file does not pass the check either.
    await activateForTest(v);
    expect(await v.stage(), VaultStage.activate);
  });

  test('setup, unlock with the PIN, change the PIN', () async {
    final v = testVault(dir);
    final key = newDataKey();
    await v.createKeys(key, pin: '123456', backupPassword: 'long password');
    expect(await v.unlock('123456'), key);
    await expectLater(v.unlock('000000'), throwsA(isA<SlotOpenException>()));
    final before = await v.keys();
    await v.changeSecret(SlotKind.ownerPin, key, '654321');
    final after = await v.keys();
    expect(await v.unlock('654321'), key);
    // Only the PIN slot changed.
    for (final k in [SlotKind.backupPassword, SlotKind.master]) {
      expect(after.slot(k)!.data, before.slot(k)!.data);
    }
  });

  Future<(AppServices, Uint8List)> openNew(Vault v) async {
    final key = newDataKey();
    await v.createKeys(key, pin: '123456', backupPassword: 'long password');
    return (await openAppServices(v, key), key);
  }

  test('backup carries the password and master slots, never the PIN; '
      'restore on a new device with the backup password', () async {
    final a = testVault(Directory('${dir.path}/a'));
    final (s, key) = await openNew(a);
    await s.catalogue.quickAdd(
      const QuickMedicine(name: 'Panadol', packPrice: Iqd(3000)),
      userId: 'owner',
    );
    await s.savePharmacyLogo(Uint8List.fromList([1, 2, 3]));
    // As in a backup from before the printer moved out of the database.
    await s.settings.write('printer_host', '10.0.0.9');
    final st = await s.backups!.create();
    await s.database.close();
    final file = st.backup!.file;
    final header = await readBackupHeader(file);
    expect(header.keySlots.map((m) => (m! as Map)['kind']), [
      'backup_password',
      'master',
    ]);

    // Device B: a different folder, a different device.
    final b = testVault(Directory('${dir.path}/b'));
    final r = Restorer(b);
    final h = await r.inspect(file);
    await expectLater(
      r.keyFromPassword(h, 'wrong'),
      throwsA(isA<RestoreException>()),
    );
    final k = await r.keyFromPassword(h, 'long password');
    expect(k, key);
    await r.restore(file, h, k, pin: '111111', userId: 'owner');
    expect(await b.unlock('111111'), key);
    final sb = await openAppServices(b, key);
    final meds = await sb.catalogue.watchMedicines(today: sb.today).first;
    final audit = await sb.audit.list(action: AuditAction.backupRestored);
    final logo = await sb.pharmacyLogo();
    // Device A's printer does not come along (D18).
    expect((await sb.printer.load()).configured, isFalse);
    expect(await sb.settings.read('printer_host'), '');
    await sb.database.close();
    expect(logo, [1, 2, 3]);
    expect(meds, hasLength(1));
    expect(audit, hasLength(1));
    // The backup password still works for the next backup's slot.
    expect(
      await openWithSecret(
        (await b.keys()).slot(SlotKind.backupPassword)!,
        'long password',
      ),
      key,
    );
  });

  test('a failed restore leaves the current data alone', () async {
    final v = testVault(dir);
    final (s, key) = await openNew(v);
    final st = await s.backups!.create();
    await s.database.close();
    final bytes = await st.backup!.file.readAsBytes();
    final bad = File('${dir.path}/bad.phbk')
      ..writeAsBytesSync([...bytes]..[bytes.length ~/ 2] ^= 1);
    await expectLater(
      Restorer(v).inspect(bad),
      throwsA(
        isA<RestoreException>().having(
          (e) => e.problem,
          'problem',
          RestoreProblem.damaged,
        ),
      ),
    );
    // A wrong key (recovery key typo) is caught before the swap.
    final h = await Restorer(v).inspect(st.backup!.file);
    await expectLater(
      Restorer(v).restore(
        st.backup!.file,
        h,
        newDataKey(),
        pin: '222222',
        userId: 'owner',
      ),
      throwsA(isA<RestoreException>()),
    );
    expect(await v.unlock('123456'), key);
    expect(File('${dir.path}/restore.tmp.db').existsSync(), isFalse);
  });

  test('after recovery the database gets a new key', () async {
    final v = testVault(dir);
    final (s, oldKey) = await openNew(v);
    final newKey = await rekeyDatabase(
      s.database,
      v,
      pin: '333333',
      backupPassword: 'new password',
    );
    await s.database.close();
    expect(newKey, isNot(oldKey));
    expect(await v.unlock('333333'), newKey);
    // The old (sent) recovery key no longer opens the database.
    expect(() async {
      final db = AppDatabase(openEncryptedDatabase(v.databaseFile, oldKey));
      try {
        await db.customSelect('SELECT 1').get();
      } finally {
        await db.close();
      }
    }(), throwsA(anything));
    final s2 = await openAppServices(v, newKey);
    expect(await s2.catalogue.watchMedicines(today: s2.today).first, isEmpty);
    await s2.database.close();
  });
}
