import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
import 'package:pharmacy_manager/domain/library/library.dart';
import 'package:pharmacy_manager/security/public_keys.dart';
import 'package:sqlite3/sqlite3.dart';

/// RFC 8032 test key 1: a test key only.
const testSigningSeed =
    '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60';
const testSigningPublic =
    'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a';

/// Builds a signed library file the way library/build.py and the licensing
/// tool do.
Future<Uint8List> testLibraryFile(
  List<LibraryItem> items, {
  String version = '2026-12',
  String format = '1',
}) async {
  final dir = Directory.systemTemp.createTempSync('lib');
  try {
    final path = '${dir.path}/l.db';
    final db = sqlite3.open(path)
      ..execute('''
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE medicines (id TEXT PRIMARY KEY, trade_name_ar TEXT, trade_name_en TEXT,
  scientific_name TEXT, strength TEXT, form TEXT, category TEXT, base_unit TEXT,
  pack_size INTEGER, strip_size INTEGER, prescription_only INTEGER, chronic INTEGER, keep_cold INTEGER);
CREATE TABLE barcodes (code TEXT PRIMARY KEY, medicine_id TEXT);
CREATE TABLE prices (medicine_id TEXT PRIMARY KEY, price_iqd INTEGER, official_price_iqd INTEGER, priced_on TEXT);
''');
    for (final (k, v) in [
      ('format', format),
      ('version', version),
      ('released', '2026-12-01'),
      ('items', '${items.length}'),
      ('source', 'made up'),
    ]) {
      db.execute('INSERT INTO meta VALUES (?, ?)', [k, v]);
    }
    for (final i in items) {
      db.execute('INSERT INTO medicines VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)', [
        i.id,
        i.tradeNameAr,
        i.tradeNameEn,
        i.scientificName,
        i.strength,
        i.form,
        i.category,
        i.baseUnit,
        i.packSize,
        i.stripSize,
        i.prescriptionOnly ? 1 : 0,
        i.chronic ? 1 : 0,
        i.keepCold ? 1 : 0,
      ]);
      for (final b in i.barcodes) {
        db.execute('INSERT INTO barcodes VALUES (?, ?)', [b, i.id]);
      }
      db.execute('INSERT INTO prices VALUES (?,?,?,?)', [
        i.id,
        i.packPrice?.value,
        i.officialPackPrice?.value,
        i.pricedOn,
      ]);
    }
    db.close();
    final bytes = File(path).readAsBytesSync();
    final key = await Ed25519().newKeyPairFromSeed(hexBytes(testSigningSeed));
    final sig = await Ed25519().sign([
      ...'pharmacy-manager/library/v1\n'.codeUnits,
      ...sha256.convert(bytes).bytes,
    ], keyPair: key);
    return Uint8List.fromList([...'PHLB'.codeUnits, ...sig.bytes, ...bytes]);
  } finally {
    dir.deleteSync(recursive: true);
  }
}
