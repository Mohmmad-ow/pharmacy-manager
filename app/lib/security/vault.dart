/// The files beside the database that decide how the app starts
/// (docs/security): the device identity, the licence and the key slots.
///
/// - `device.json`: install ID, pharmacy ID and device ID.
/// - `licence.json`: the accepted activation code, checked again each start.
/// - `keys.json`: the key slots (D21).
/// - `pharmacy.db`: the encrypted database.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../domain/ids/ulid.dart';
import 'activation.dart';
import 'key_slots.dart';
import 'public_keys.dart';

/// Where the app is in its start-up.
enum VaultStage {
  /// No valid activation code on this device.
  activate,

  /// Activated; no data yet. Set up or restore.
  setup,

  /// A database from before key slots (development builds) waits to be
  /// protected with a PIN.
  secureExisting,

  /// Set up; the owner PIN opens the data.
  locked,
}

class DeviceIdentity {
  const DeviceIdentity({
    required this.installId,
    required this.pharmacyId,
    required this.deviceId,
    required this.code,
  });

  final Uint8List installId;
  final String pharmacyId;
  final String deviceId;

  /// What the owner reads out to get an activation code.
  final String code;
}

class Vault {
  Vault(
    this.dir, {
    Future<String> Function()? fingerprint,
    this.signingPublicKey,
    this.kdf,
  }) : _fingerprint = fingerprint ?? readFingerprint;

  final Directory dir;
  final Future<String> Function() _fingerprint;

  /// Overrides the built-in keys and Argon2id settings in tests.
  final List<int>? signingPublicKey;
  final KdfParams? kdf;

  File get databaseFile => File(p.join(dir.path, 'pharmacy.db'));
  File get keysFile => File(p.join(dir.path, 'keys.json'));
  File get licenceFile => File(p.join(dir.path, 'licence.json'));
  File get _deviceFile => File(p.join(dir.path, 'device.json'));
  File get legacyKeyFile => File(p.join(dir.path, 'dev-data.key'));
  Directory get backupDir => Directory(p.join(dir.path, 'backups'));

  Future<DeviceIdentity>? _identity;

  /// Read once per run; screens asking at the same time share one read, so
  /// `device.json` is never written twice at once.
  Future<DeviceIdentity> identity() => _identity ??= _loadIdentity();

  Future<DeviceIdentity> _loadIdentity() async {
    await dir.create(recursive: true);
    Map<String, Object?> m = {};
    if (await _deviceFile.exists()) {
      m = jsonDecode(await _deviceFile.readAsString()) as Map<String, Object?>;
    }
    var changed = false;
    if (m['install_id'] == null) {
      m['install_id'] = bytesHex(randomBytes(16));
      changed = true;
    }
    if (m['pharmacy_id'] == null) {
      // Replaced by the licence's pharmacy ID on activation.
      m['pharmacy_id'] = ulids.next();
      changed = true;
    }
    if (m['device_id'] == null) {
      m['device_id'] = ulids.next();
      changed = true;
    }
    if (changed) await _writeDevice(m);
    final install = Uint8List.fromList(hexBytes(m['install_id']! as String));
    return DeviceIdentity(
      installId: install,
      pharmacyId: m['pharmacy_id']! as String,
      deviceId: m['device_id']! as String,
      code: deviceCode(install, await _fingerprint()),
    );
  }

  Future<void> _writeDevice(Map<String, Object?> m) async {
    final tmp = File('${_deviceFile.path}.tmp');
    await tmp.writeAsString(jsonEncode(m), flush: true);
    await tmp.rename(_deviceFile.path);
  }

  /// The accepted licence, checked again against the key and this device.
  Future<Licence?> licence() async {
    if (!await licenceFile.exists()) return null;
    try {
      final saved = Licence.fromJson(
        jsonDecode(await licenceFile.readAsString()) as Map<String, Object?>,
      );
      return await verifyActivation(
        saved.code,
        (await identity()).code,
        publicKey: signingPublicKey,
      );
    } on Object {
      return null;
    }
  }

  /// Checks [code] and stores it. Throws [ActivationException].
  Future<Licence> activate(String code) async {
    final id = await identity();
    final l = await verifyActivation(
      code,
      id.code,
      publicKey: signingPublicKey,
    );
    final m =
        jsonDecode(await _deviceFile.readAsString()) as Map<String, Object?>;
    m['pharmacy_id'] = l.pharmacyId;
    await _writeDevice(m);
    _identity = null;
    final tmp = File('${licenceFile.path}.tmp');
    await tmp.writeAsString(jsonEncode(l.toJson()), flush: true);
    await tmp.rename(licenceFile.path);
    return l;
  }

  Future<VaultStage> stage() async {
    if (await licence() == null) return VaultStage.activate;
    if (await keysFile.exists()) return VaultStage.locked;
    if (await legacyKeyFile.exists() && await databaseFile.exists()) {
      return VaultStage.secureExisting;
    }
    return VaultStage.setup;
  }

  Future<KeyFile> keys() async => (await KeyFile.read(keysFile))!;

  /// Opens the PIN slot. Throws [SlotOpenException] for a wrong PIN.
  Future<Uint8List> unlock(String pin) async =>
      openWithSecret((await keys()).slot(SlotKind.ownerPin)!, pin);

  Future<KdfParams> _params() async => kdf ?? await calibrateKdf();

  /// Writes all three slots for [dataKey].
  Future<KeyFile> createKeys(
    Uint8List dataKey, {
    required String pin,
    required String backupPassword,
  }) async {
    final params = await _params();
    final file = KeyFile([
      await sealWithSecret(SlotKind.ownerPin, dataKey, pin, params: params),
      await sealWithSecret(
        SlotKind.backupPassword,
        dataKey,
        backupPassword,
        params: params,
      ),
      await sealForMaster(dataKey),
    ]);
    await file.write(keysFile);
    return file;
  }

  /// Rewrites one password slot; the data and the other slots are untouched.
  Future<KeyFile> changeSecret(
    SlotKind kind,
    Uint8List dataKey,
    String secret,
  ) async {
    final file = (await keys()).replace(
      await sealWithSecret(kind, dataKey, secret, params: await _params()),
    );
    await file.write(keysFile);
    return file;
  }

  /// The development key file from before key slots, if any.
  Future<Uint8List?> legacyKey() async {
    if (!await legacyKeyFile.exists()) return null;
    final b = await legacyKeyFile.readAsBytes();
    return b.length == 32 ? b : null;
  }
}

const _channel = MethodChannel('pharmacy_manager/device');

/// A stable property of the machine: the Windows machine GUID or the Android
/// ID. Empty when it cannot be read; the install ID still makes the device
/// code unique.
Future<String> readFingerprint() async {
  try {
    if (Platform.isWindows) {
      final r = await Process.run('reg', [
        'query',
        r'HKLM\SOFTWARE\Microsoft\Cryptography',
        '/v',
        'MachineGuid',
      ]);
      final m = RegExp(r'MachineGuid\s+REG_SZ\s+(\S+)')
          .firstMatch('${r.stdout}');
      return m?.group(1) ?? '';
    }
    if (Platform.isAndroid) {
      return await _channel.invokeMethod<String>('androidId') ?? '';
    }
  } on Object {
    // Fall through.
  }
  return '';
}
