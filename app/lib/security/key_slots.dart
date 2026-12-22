/// Key slots (docs/security/encryption.md, decisions D21 and D22).
///
/// The data key that encrypts the database is never stored as is. It is
/// wrapped three times:
/// - `owner_pin`: Argon2id(PIN) → AES-256-GCM. On the device only.
/// - `backup_password`: Argon2id(password) → AES-256-GCM. Device and backups.
/// - `master`: X25519 + HKDF-SHA256 + AES-256-GCM for the master public key.
///   Device and backups. Opened only by the licensing tool.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'crockford.dart';
import 'public_keys.dart';

enum SlotKind {
  ownerPin('owner_pin'),
  backupPassword('backup_password'),
  master('master');

  const SlotKind(this.code);
  final String code;
  static SlotKind byCode(String c) => values.firstWhere((k) => k.code == c);
}

/// Argon2id settings stored with each password slot, so they can change
/// without breaking older slots.
class KdfParams {
  const KdfParams({
    required this.memoryKib,
    required this.iterations,
    this.parallelism = 1,
  });

  /// About 0.5 s on a low-end tablet (encryption.md). Calibrated on the
  /// device at setup; this is the floor.
  static const standard = KdfParams(memoryKib: 32768, iterations: 2);

  /// Tests only.
  static const fast = KdfParams(memoryKib: 64, iterations: 1);

  final int memoryKib;
  final int iterations;
  final int parallelism;

  Map<String, Object?> toJson() => {
    'alg': 'argon2id',
    'm': memoryKib,
    't': iterations,
    'p': parallelism,
  };

  factory KdfParams.fromJson(Map<String, Object?> m) => KdfParams(
    memoryKib: m['m']! as int,
    iterations: m['t']! as int,
    parallelism: m['p']! as int,
  );
}

/// One wrapped copy of the data key.
class KeySlot {
  const KeySlot({
    required this.kind,
    required this.data,
    this.kdf,
    this.salt,
    this.nonce,
  });

  factory KeySlot.fromJson(Map<String, Object?> m) => KeySlot(
    kind: SlotKind.byCode(m['kind']! as String),
    data: base64.decode(m['data']! as String),
    kdf: m['kdf'] == null
        ? null
        : KdfParams.fromJson((m['kdf']! as Map).cast<String, Object?>()),
    salt: m['salt'] == null ? null : base64.decode(m['salt']! as String),
    nonce: m['nonce'] == null ? null : base64.decode(m['nonce']! as String),
  );

  final SlotKind kind;

  /// Sealed key and tag (password slots), or the whole master slot.
  final Uint8List data;
  final KdfParams? kdf;
  final Uint8List? salt;
  final Uint8List? nonce;

  Map<String, Object?> toJson() => {
    'kind': kind.code,
    'data': base64.encode(data),
    if (kdf != null) 'kdf': kdf!.toJson(),
    if (salt != null) 'salt': base64.encode(salt!),
    if (nonce != null) 'nonce': base64.encode(nonce!),
  };

  /// The master slot as a code the owner can send for recovery.
  String get recoveryRequest {
    assert(kind == SlotKind.master);
    return groupCode(crockfordEncode(data), 4);
  }
}

/// The wrong PIN or password, or a damaged slot.
class SlotOpenException implements Exception {
  @override
  String toString() => 'SlotOpenException: wrong secret or damaged slot';
}

final _aes = AesGcm.with256bits();
final _rng = Random.secure();

Uint8List randomBytes(int n) =>
    Uint8List.fromList(List.generate(n, (_) => _rng.nextInt(256)));

/// A new random data key.
Uint8List newDataKey() => randomBytes(32);

Future<SecretKey> _kek(String secret, List<int> salt, KdfParams p) => Argon2id(
  memory: p.memoryKib,
  iterations: p.iterations,
  parallelism: p.parallelism,
  hashLength: 32,
).deriveKey(secretKey: SecretKey(utf8.encode(secret)), nonce: salt);

/// Wraps [dataKey] with a PIN or password.
Future<KeySlot> sealWithSecret(
  SlotKind kind,
  List<int> dataKey,
  String secret, {
  KdfParams params = KdfParams.standard,
}) async {
  assert(kind != SlotKind.master);
  final salt = randomBytes(16);
  final nonce = randomBytes(12);
  final box = await _aes.encrypt(
    dataKey,
    secretKey: await _kek(secret, salt, params),
    nonce: nonce,
    aad: utf8.encode(kind.code),
  );
  return KeySlot(
    kind: kind,
    data: Uint8List.fromList([...box.cipherText, ...box.mac.bytes]),
    kdf: params,
    salt: salt,
    nonce: nonce,
  );
}

/// Opens a PIN or password slot. Throws [SlotOpenException].
Future<Uint8List> openWithSecret(KeySlot slot, String secret) async {
  final d = slot.data;
  if (slot.kdf == null || slot.salt == null || slot.nonce == null) {
    throw SlotOpenException();
  }
  try {
    final key = await _aes.decrypt(
      SecretBox(
        d.sublist(0, d.length - 16),
        nonce: slot.nonce!,
        mac: Mac(d.sublist(d.length - 16)),
      ),
      secretKey: await _kek(secret, slot.salt!, slot.kdf!),
      aad: utf8.encode(slot.kind.code),
    );
    return Uint8List.fromList(key);
  } on SecretBoxAuthenticationError {
    throw SlotOpenException();
  }
}

const _masterInfo = 'pharmacy-manager/master-slot/v1';

/// Seals [dataKey] for the master public key (D22). [random] fixes the
/// ephemeral key and nonce in tests.
Future<KeySlot> sealForMaster(
  List<int> dataKey, {
  List<int>? masterPublic,
  Uint8List Function(int n) random = randomBytes,
}) async {
  final mpub = masterPublic ?? hexBytes(masterPublicKeyHex);
  final eph = await X25519().newKeyPairFromSeed(random(32));
  final ephPub = (await eph.extractPublicKey()).bytes;
  final shared = await X25519().sharedSecretKey(
    keyPair: eph,
    remotePublicKey: SimplePublicKey(mpub, type: KeyPairType.x25519),
  );
  final k = await Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(
    secretKey: shared,
    nonce: [...ephPub, ...mpub],
    info: utf8.encode(_masterInfo),
  );
  final nonce = random(12);
  final head = [1, ...ephPub];
  final box = await _aes.encrypt(
    dataKey,
    secretKey: k,
    nonce: nonce,
    aad: head,
  );
  return KeySlot(
    kind: SlotKind.master,
    data: Uint8List.fromList([
      ...head,
      ...nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]),
  );
}

/// Reads a recovery key from the licensing tool (`license recover`).
/// Throws [FormatException] when it is not 32 bytes.
Uint8List parseRecoveryKey(String text) {
  final b = crockfordDecode(text);
  if (b.length != 32) throw const FormatException('Not a recovery key');
  return b;
}

/// The key slots of this device, kept in `keys.json` beside the database
/// (D21): the database cannot be read until one of them is opened.
class KeyFile {
  const KeyFile(this.slots, {this.version = 1});

  factory KeyFile.fromJson(Map<String, Object?> m) => KeyFile([
    for (final s in m['slots']! as List)
      KeySlot.fromJson((s as Map).cast<String, Object?>()),
  ], version: m['version']! as int);

  final int version;
  final List<KeySlot> slots;

  KeySlot? slot(SlotKind k) {
    for (final s in slots) {
      if (s.kind == k) return s;
    }
    return null;
  }

  /// Slots that travel in backups: never the PIN slot (D21).
  List<KeySlot> get forBackup =>
      slots.where((s) => s.kind != SlotKind.ownerPin).toList();

  KeyFile replace(KeySlot s) =>
      KeyFile([...slots.where((x) => x.kind != s.kind), s], version: version);

  Map<String, Object?> toJson() => {
    'version': version,
    'slots': [for (final s in slots) s.toJson()],
  };

  static Future<KeyFile?> read(File f) async {
    if (!await f.exists()) return null;
    return KeyFile.fromJson(
      jsonDecode(await f.readAsString()) as Map<String, Object?>,
    );
  }

  /// Writes through a temporary file, so a power cut leaves the old file or
  /// the new one, never half of one (D14).
  Future<void> write(File f) async {
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(toJson()), flush: true);
    await tmp.rename(f.path);
  }
}

/// Finds Argon2id settings that take about [target] here, never below
/// [KdfParams.standard].
Future<KdfParams> calibrateKdf({
  Duration target = const Duration(milliseconds: 500),
}) async {
  var p = KdfParams.standard;
  final sw = Stopwatch()..start();
  await _kek('calibration', randomBytes(16), p);
  final took = sw.elapsedMilliseconds.clamp(1, 1 << 30);
  final factor = target.inMilliseconds / took;
  if (factor >= 2) {
    p = KdfParams(
      memoryKib: p.memoryKib,
      iterations: min(10, (p.iterations * factor).floor()),
    );
  }
  return p;
}
