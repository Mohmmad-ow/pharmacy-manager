import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/security/activation.dart';
import 'package:pharmacy_manager/security/crockford.dart';
import 'package:pharmacy_manager/security/key_slots.dart';
import 'package:pharmacy_manager/security/public_keys.dart';

/// The vectors come from the Go licensing tool (tools/licensing,
/// `go test -update`), so both sides agree byte for byte.
final _v = jsonDecode(
  File('test/fixtures/licensing_vectors.json').readAsStringSync(),
) as Map<String, Object?>;

void main() {
  test('Base32 matches the Go tool', () {
    for (final c in (_v['base32']! as List).cast<Map<String, Object?>>()) {
      expect(crockfordEncode(hexBytes(c['hex'] as String)), c['text']);
      expect(bytesHex(crockfordDecode(c['text'] as String)), c['hex']);
    }
    expect(crockfordDecode('o1-l1'), crockfordDecode('0111'));
    expect(() => crockfordDecode('U'), throwsFormatException);
  });

  group('activation', () {
    final pub = hexBytes(_v['signing_public']! as String);
    final code = _v['activation_code']! as String;
    final want = (_v['activation']! as Map).cast<String, Object?>();

    test('a code from the tool verifies and reads back', () async {
      final l = await verifyActivation(
        code,
        '7KQ2-M9XA-4TPC-HW3D',
        publicKey: pub,
      );
      expect(l.device, want['device']);
      expect(l.pharmacyId, want['pharmacy_id']);
      expect(l.pharmacyName, 'صيدلية النور');
      expect(l.edition, 'offline');
      expect(l.maxDevices, 1);
      expect(l.supportUntil, '2027-12-31');
      expect(l.issuedAt, '2026-12-21');
      // Pasted from WhatsApp: lower case, spaces, line breaks.
      final pasted = code.toLowerCase().replaceAll('-', ' \n');
      expect(
        (await verifyActivation(
          pasted,
          '7KQ2M9XA4TPCHW3D',
          publicKey: pub,
        )).pharmacyId,
        want['pharmacy_id'],
      );
    });

    Future<ActivationProblem> problem(String c, String device) async {
      try {
        await verifyActivation(c, device, publicKey: pub);
      } on ActivationException catch (e) {
        return e.problem;
      }
      fail('accepted');
    }

    test('codes are refused clearly', () async {
      expect(
        await problem(code, 'ABCD-EFGH-JKMN-PQRS'),
        ActivationProblem.otherDevice,
      );
      final changed = code.replaceRange(7, 8, code[7] == 'A' ? 'B' : 'A');
      expect(
        await problem(changed, '7KQ2-M9XA-4TPC-HW3D'),
        ActivationProblem.badSignature,
      );
      expect(await problem('hello!', 'x'), ActivationProblem.unreadable);
      expect(await problem('ABCD', 'x'), ActivationProblem.unreadable);
      // The app's own (dev) key does not accept a test-key code.
      try {
        await verifyActivation(code, '7KQ2-M9XA-4TPC-HW3D');
        fail('accepted');
      } on ActivationException catch (e) {
        expect(e.problem, ActivationProblem.badSignature);
      }
    });

    test('device code is four groups of four', () {
      final c = deviceCode(List.filled(16, 1), 'machine-guid');
      expect(c, matches(RegExp(r'^[0-9A-Z]{4}(-[0-9A-Z]{4}){3}$')));
      expect(deviceCode(List.filled(16, 1), 'machine-guid'), c);
      expect(deviceCode(List.filled(16, 2), 'machine-guid'), isNot(c));
    });
  });

  group('key slots', () {
    final dataKey = Uint8List.fromList(hexBytes(_v['data_key']! as String));

    test('the master slot is byte for byte the Go one', () async {
      var n = 0;
      Uint8List fixed(int len) =>
          Uint8List.fromList(List.generate(len, (_) => 0x42 + n++));
      final slot = await sealForMaster(
        dataKey,
        masterPublic: hexBytes(_v['master_public']! as String),
        random: fixed,
      );
      expect(bytesHex(slot.data), _v['master_slot']);
      expect(groupCode(crockfordEncode(dataKey), 4), _v['recovery_text']);
      expect(parseRecoveryKey(_v['recovery_text']! as String), dataKey);
    });

    test('PIN and password slots open only with their secret', () async {
      final pin = await sealWithSecret(
        SlotKind.ownerPin,
        dataKey,
        '123456',
        params: KdfParams.fast,
      );
      expect(await openWithSecret(pin, '123456'), dataKey);
      await expectLater(
        openWithSecret(pin, '654321'),
        throwsA(isA<SlotOpenException>()),
      );
      // A PIN slot cannot be passed off as a password slot.
      final moved = KeySlot(
        kind: SlotKind.backupPassword,
        data: pin.data,
        kdf: pin.kdf,
        salt: pin.salt,
        nonce: pin.nonce,
      );
      await expectLater(
        openWithSecret(moved, '123456'),
        throwsA(isA<SlotOpenException>()),
      );
    });

    test('key file round trip; backups never carry the PIN slot', () async {
      final dir = await Directory.systemTemp.createTemp('keys');
      addTearDown(() => dir.delete(recursive: true));
      final f = File('${dir.path}/keys.json');
      final file = KeyFile([
        await sealWithSecret(
          SlotKind.ownerPin,
          dataKey,
          '123456',
          params: KdfParams.fast,
        ),
        await sealWithSecret(
          SlotKind.backupPassword,
          dataKey,
          'long backup password',
          params: KdfParams.fast,
        ),
        await sealForMaster(dataKey),
      ]);
      await file.write(f);
      final back = (await KeyFile.read(f))!;
      expect(
        await openWithSecret(back.slot(SlotKind.ownerPin)!, '123456'),
        dataKey,
      );
      expect(back.forBackup.map((s) => s.kind), [
        SlotKind.backupPassword,
        SlotKind.master,
      ]);
      expect(File('${f.path}.tmp').existsSync(), isFalse);
    });
  });
}
