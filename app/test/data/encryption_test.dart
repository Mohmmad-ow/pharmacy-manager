import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/db/connection.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/test_db.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pm_enc_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('the loaded SQLite is SQLCipher', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    final rows = db.select('PRAGMA cipher_version');
    expect(rows, isNotEmpty);
    expect(rows.first.values.first, isA<String>());
  });

  test('the database file is unreadable without the key', () {
    final path = '${dir.path}/pharmacy.db';
    final db = sqlite3.open(path);
    configureEncryptedConnection(db, hexOf(testKey));
    db.execute('CREATE TABLE t (name TEXT)');
    db.execute("INSERT INTO t VALUES ('Panadol 500 mg')");
    db.close();

    final bytes = File(path).readAsBytesSync();
    expect(
      String.fromCharCodes(bytes.take(16)),
      isNot(startsWith('SQLite format 3')),
    );
    expect(String.fromCharCodes(bytes).contains('Panadol'), isFalse);

    final plain = sqlite3.open(path);
    addTearDown(plain.close);
    expect(
      () => plain.select('SELECT * FROM t'),
      throwsA(isA<SqliteException>()),
    );
  });

  test('a wrong key is refused', () {
    final path = '${dir.path}/pharmacy.db';
    final db = sqlite3.open(path);
    configureEncryptedConnection(db, hexOf(testKey));
    db.execute('CREATE TABLE t (x)');
    db.close();

    final wrong = Uint8List.fromList(List.filled(32, 7));
    final again = sqlite3.open(path);
    addTearDown(again.close);
    expect(
      () => configureEncryptedConnection(again, hexOf(wrong)),
      throwsA(isA<DatabaseOpenException>()),
    );
  });

  test('connections use WAL and full sync', () {
    final path = '${dir.path}/pharmacy.db';
    final db = sqlite3.open(path);
    addTearDown(db.close);
    configureEncryptedConnection(db, hexOf(testKey));
    expect(db.select('PRAGMA journal_mode').first.values.first, 'wal');
    expect(db.select('PRAGMA synchronous').first.values.first, 2); // FULL
    expect(db.select('PRAGMA foreign_keys').first.values.first, 1);
  });

  test('the key must be 32 bytes', () {
    expect(
      () => openEncryptedDatabase(File('${dir.path}/x.db'), Uint8List(16)),
      throwsArgumentError,
    );
  });
}
