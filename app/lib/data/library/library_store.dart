import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../domain/library/library.dart';
import '../../domain/money/money.dart';

enum LibraryProblem {
  /// Not a signed library file, or damaged.
  unreadable,

  /// Not signed with our key.
  badSignature,

  /// Made for a newer version of the app.
  newerFormat,

  /// Older than the library already installed.
  older,

  /// The internet check failed.
  offline,
}

class LibraryException implements Exception {
  const LibraryException(this.problem, [this.cause]);
  final LibraryProblem problem;
  final Object? cause;
  @override
  String toString() =>
      'LibraryException: ${problem.name}${cause == null ? '' : ' ($cause)'}';
}

/// A library read into memory.
class MedicineLibrary {
  MedicineLibrary(this.info, this.items);
  final LibraryInfo info;
  final List<LibraryItem> items;

  late final Map<String, LibraryItem> byId = {for (final i in items) i.id: i};

  LibraryItem? byCode(String code) =>
      items.where((i) => i.hasCode(code)).firstOrNull;
}

const _magic = 'PHLB';
const _headLength = 4 + 64;

/// Checks a `.phlib` file and returns the SQLite file inside it. Nothing in
/// the file is read as a database before its signature has been verified.
Future<Uint8List> verifyLibrary(Uint8List file, List<int> publicKey) async {
  if (file.length <= _headLength ||
      ascii.decode(file.sublist(0, 4), allowInvalid: true) != _magic) {
    throw const LibraryException(LibraryProblem.unreadable);
  }
  final db = Uint8List.sublistView(file, _headLength);
  final ok = await Ed25519().verify(
    [
      ...ascii.encode('pharmacy-manager/library/v1\n'),
      ...sha256.convert(db).bytes,
    ],
    signature: Signature(
      file.sublist(4, _headLength),
      publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519),
    ),
  );
  if (!ok) throw const LibraryException(LibraryProblem.badSignature);
  return db;
}

/// The installed library: one signed file on this device. It is not part of
/// backups; it can always be loaded again.
class LibraryStore {
  LibraryStore(this.dir, {required this.publicKey});

  final Directory dir;
  final List<int> publicKey;

  File get file => File(p.join(dir.path, 'library.phlib'));

  MedicineLibrary? _open;

  /// The installed library, or null when there is none or it no longer
  /// verifies (then it has to be loaded again).
  Future<MedicineLibrary?> installed() async {
    if (_open != null) return _open;
    if (!await file.exists()) return null;
    try {
      return _open = await _read(await file.readAsBytes());
    } on LibraryException {
      return null;
    }
  }

  /// Verifies and installs [bytes]. The old library stays when anything is
  /// wrong with the new one.
  Future<MedicineLibrary> install(Uint8List bytes) async {
    final lib = await _read(bytes);
    final old = await installed();
    if (old != null && lib.info.version.compareTo(old.info.version) < 0) {
      throw const LibraryException(LibraryProblem.older);
    }
    await dir.create(recursive: true);
    final tmp = File('${file.path}.new');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(file.path);
    return _open = lib;
  }

  Future<MedicineLibrary> _read(Uint8List bytes) async {
    final db = await verifyLibrary(bytes, publicKey);
    await dir.create(recursive: true);
    final tmp = File(p.join(dir.path, 'library.tmp.db'));
    await tmp.writeAsBytes(db, flush: true);
    try {
      return readLibraryDatabase(tmp.path);
    } on SqliteException catch (e) {
      throw LibraryException(LibraryProblem.unreadable, e);
    } finally {
      await tmp.delete();
    }
  }
}

/// Reads a library SQLite file (format in docs/operations/medicine-library.md).
MedicineLibrary readLibraryDatabase(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    final meta = {
      for (final r in db.select('SELECT key, value FROM meta'))
        r['key'] as String: r['value'] as String,
    };
    if (meta['format'] != '1') {
      throw const LibraryException(LibraryProblem.newerFormat);
    }
    final codes = <String, List<String>>{};
    for (final r in db.select('SELECT medicine_id, code FROM barcodes')) {
      codes
          .putIfAbsent(r['medicine_id'] as String, () => [])
          .add(r['code'] as String);
    }
    Iqd? money(Object? v) => v == null ? null : Iqd(v as int);
    final items = [
      for (final r in db.select(
        'SELECT m.*, p.price_iqd, p.official_price_iqd, p.priced_on '
        'FROM medicines m LEFT JOIN prices p ON p.medicine_id = m.id '
        'ORDER BY m.trade_name_en COLLATE NOCASE, m.trade_name_ar',
      ))
        LibraryItem(
          id: r['id'] as String,
          tradeNameAr: r['trade_name_ar'] as String,
          tradeNameEn: r['trade_name_en'] as String,
          scientificName: r['scientific_name'] as String,
          strength: r['strength'] as String,
          form: r['form'] as String,
          category: r['category'] as String?,
          baseUnit: r['base_unit'] as String,
          packSize: r['pack_size'] as int,
          stripSize: r['strip_size'] as int?,
          barcodes: codes[r['id']] ?? const [],
          packPrice: money(r['price_iqd']),
          officialPackPrice: money(r['official_price_iqd']),
          pricedOn: r['priced_on'] as String?,
          prescriptionOnly: r['prescription_only'] == 1,
          chronic: r['chronic'] == 1,
          keepCold: r['keep_cold'] == 1,
        ),
    ];
    return MedicineLibrary(
      LibraryInfo(
        version: meta['version'] ?? '',
        released: meta['released'] ?? '',
        items: items.length,
        source: meta['source'] ?? '',
      ),
      items,
    );
  } finally {
    db.close();
  }
}
