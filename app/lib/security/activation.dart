/// Activation codes (F01, docs/security/licensing.md): a CBOR payload signed
/// with Ed25519, written as Crockford Base32. Checked offline with the public
/// key built into the app.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';

import 'cbor.dart';
import 'crockford.dart';
import 'public_keys.dart';

/// What an activation code grants.
class Licence {
  const Licence({
    required this.device,
    required this.pharmacyId,
    required this.pharmacyName,
    required this.edition,
    required this.maxDevices,
    required this.supportUntil,
    required this.issuedAt,
    required this.code,
  });

  factory Licence.fromJson(Map<String, Object?> m) => Licence(
    device: m['device'] as String,
    pharmacyId: m['pharmacy_id'] as String,
    pharmacyName: m['pharmacy_name'] as String,
    edition: m['edition'] as String,
    maxDevices: m['max_devices'] as int,
    supportUntil: m['support_until'] as String,
    issuedAt: m['issued_at'] as String,
    code: m['code'] as String,
  );

  /// The device code it was issued for, without dashes.
  final String device;
  final String pharmacyId;
  final String pharmacyName;

  /// `offline`, `multi` or `cloud`.
  final String edition;
  final int maxDevices;

  /// ISO date. The app keeps working after it; only library updates stop.
  final String supportUntil;
  final String issuedAt;

  /// The code as entered, kept so the licence can be checked again.
  final String code;

  Map<String, Object?> toJson() => {
    'device': device,
    'pharmacy_id': pharmacyId,
    'pharmacy_name': pharmacyName,
    'edition': edition,
    'max_devices': maxDevices,
    'support_until': supportUntil,
    'issued_at': issuedAt,
    'code': code,
  };
}

/// Why a code was refused.
enum ActivationProblem { unreadable, badSignature, otherDevice }

class ActivationException implements Exception {
  ActivationException(this.problem);
  final ActivationProblem problem;
  @override
  String toString() => 'ActivationException: ${problem.name}';
}

/// The device code: the first 10 bytes of SHA-256(install ID ‖ fingerprint),
/// as Crockford Base32 in groups of four (`7KQ2-M9XA-4TPC-HW3D`).
String deviceCode(List<int> installId, String fingerprint) {
  final digest = hashes.sha256.convert([
    ...installId,
    ...utf8.encode(fingerprint),
  ]);
  return groupCode(crockfordEncode(digest.bytes.sublist(0, 10)), 4);
}

/// Checks [text] and returns the licence it grants to [device].
/// Throws [ActivationException].
Future<Licence> verifyActivation(
  String text,
  String device, {
  List<int>? publicKey,
}) async {
  final Uint8List raw;
  try {
    raw = crockfordDecode(text);
  } on FormatException {
    throw ActivationException(ActivationProblem.unreadable);
  }
  if (raw.length <= 64) throw ActivationException(ActivationProblem.unreadable);
  final body = raw.sublist(0, raw.length - 64);
  final sig = raw.sublist(raw.length - 64);
  final ok = await Ed25519().verify(
    body,
    signature: Signature(
      sig,
      publicKey: SimplePublicKey(
        publicKey ?? hexBytes(signingPublicKeyHex),
        type: KeyPairType.ed25519,
      ),
    ),
  );
  if (!ok) throw ActivationException(ActivationProblem.badSignature);
  final Map<Object?, Object?> m;
  try {
    m = decodeCbor(body)! as Map<Object?, Object?>;
  } on Object {
    throw ActivationException(ActivationProblem.unreadable);
  }
  final licence = Licence(
    device: crockfordEncode(m['d']! as Uint8List),
    pharmacyId: _ulid(m['p']! as Uint8List),
    pharmacyName: m['n']! as String,
    edition: m['e']! as String,
    maxDevices: m['m']! as int,
    supportUntil: _date(m['s']! as int),
    issuedAt: _date(m['i']! as int),
    code: groupCode(crockfordEncode(raw), 5),
  );
  if (licence.device != device.replaceAll('-', '').toUpperCase()) {
    throw ActivationException(ActivationProblem.otherDevice);
  }
  return licence;
}

String _date(int n) =>
    '${(n ~/ 10000).toString().padLeft(4, '0')}-'
    '${(n ~/ 100 % 100).toString().padLeft(2, '0')}-'
    '${(n % 100).toString().padLeft(2, '0')}';

/// A ULID's 16 bytes as its 26-character text.
String _ulid(Uint8List b) {
  // 128 bits → 26 characters: two zero bits in front.
  var big = BigInt.zero;
  for (final x in b) {
    big = (big << 8) | BigInt.from(x);
  }
  const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  final out = List.filled(26, '0');
  for (var i = 25; i >= 0; i--) {
    out[i] = alphabet[(big & BigInt.from(31)).toInt()];
    big >>= 5;
  }
  return out.join();
}
