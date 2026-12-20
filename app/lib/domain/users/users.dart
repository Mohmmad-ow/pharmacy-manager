/// Users and the optional owner / clerk roles (F12, D5).
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

enum Role {
  owner,
  clerk;

  static Role fromCode(String code) => values.asNameMap()[code] ?? Role.clerk;
}

/// The ID every record used before roles were switched on. The owner keeps
/// it, so old sales and movements stay attributed to them.
const ownerUserId = 'owner';

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.role,
    this.active = true,
    this.hasPin = false,
  });

  /// The single user when roles are off.
  static const soleOwner = AppUser(id: ownerUserId, name: '', role: Role.owner);

  final String id;
  final String name;
  final Role role;
  final bool active;
  final bool hasPin;

  bool get isOwner => role == Role.owner;

  /// Clerks cannot change prices, void sales, see profit or manage users.
  bool get canChangePrices => isOwner;
  bool get canVoidSales => isOwner;
  bool get canSeeProfit => isOwner;
  bool get canManageUsers => isOwner;
}

/// A PIN is 4 to 8 digits.
bool validPin(String pin) => RegExp(r'^\d{4,8}$').hasMatch(pin);

/// Argon2id PIN hashes in the PHC string format
/// (`$argon2id$v=19$m=…,t=…,p=…$salt$hash`).
///
/// The parameters target about half a second on a low-end tablet
/// (docs/security/encryption.md). Hashes keep their own parameters, so
/// changing the defaults later does not break existing PINs.
class PinHasher {
  const PinHasher({
    this.memoryKib = 19456,
    this.iterations = 2,
    this.parallelism = 1,
  });

  /// Light parameters for tests only.
  const PinHasher.fast() : memoryKib = 64, iterations = 1, parallelism = 1;

  final int memoryKib;
  final int iterations;
  final int parallelism;

  Future<String> hash(String pin, {Uint8List? salt}) async {
    final s = salt ?? _salt();
    final h = await _derive(pin, s, memoryKib, iterations, parallelism);
    return '\$argon2id\$v=19\$m=$memoryKib,t=$iterations,p=$parallelism'
        '\$${_b64(s)}\$${_b64(h)}';
  }

  Future<bool> verify(String pin, String encoded) async {
    final parts = encoded.split('\$');
    // ['', 'argon2id', 'v=19', 'm=…,t=…,p=…', salt, hash]
    if (parts.length != 6 || parts[1] != 'argon2id') return false;
    final params = {
      for (final kv in parts[3].split(','))
        kv.split('=').first: int.tryParse(kv.split('=').last) ?? 0,
    };
    final m = params['m'] ?? 0, t = params['t'] ?? 0, p = params['p'] ?? 0;
    if (m <= 0 || t <= 0 || p <= 0) return false;
    final salt = _unb64(parts[4]);
    final want = _unb64(parts[5]);
    final got = await _derive(pin, salt, m, t, p);
    if (got.length != want.length) return false;
    var diff = 0;
    for (var i = 0; i < got.length; i++) {
      diff |= got[i] ^ want[i];
    }
    return diff == 0;
  }

  static Future<List<int>> _derive(
    String pin,
    List<int> salt,
    int m,
    int t,
    int p,
  ) async {
    final algo = Argon2id(
      memory: m,
      iterations: t,
      parallelism: p,
      hashLength: 32,
    );
    final key = await algo.deriveKey(
      secretKey: SecretKey(utf8.encode(pin)),
      nonce: salt,
    );
    return key.extractBytes();
  }

  static Uint8List _salt() {
    final r = Random.secure();
    return Uint8List.fromList(List.generate(16, (_) => r.nextInt(256)));
  }

  static String _b64(List<int> b) => base64.encode(b).replaceAll('=', '');

  static List<int> _unb64(String s) =>
      base64.decode(s.padRight((s.length + 3) ~/ 4 * 4, '='));
}
