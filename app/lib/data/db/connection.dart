import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

/// Thrown when the database cannot be opened with the given key, or when the
/// SQLCipher library is not the one loaded.
class DatabaseOpenException implements Exception {
  DatabaseOpenException(this.message);
  final String message;
  @override
  String toString() => 'DatabaseOpenException: $message';
}

/// Thrown when the integrity check on start finds a problem (D14).
class DatabaseIntegrityException implements Exception {
  DatabaseIntegrityException(this.result);
  final String result;
  @override
  String toString() => 'DatabaseIntegrityException: $result';
}

/// Opens the encrypted database at [file] with the 32-byte [key].
///
/// The key is passed as raw hex so SQLCipher skips its own key derivation;
/// the key itself is derived and wrapped by the key-slot code (issue #27).
QueryExecutor openEncryptedDatabase(
  File file,
  Uint8List key, {
  bool logStatements = false,
}) {
  if (key.length != 32) {
    throw ArgumentError.value(key.length, 'key', 'must be 32 bytes');
  }
  final hex = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return NativeDatabase.createInBackground(
    file,
    logStatements: logStatements,
    setup: (db) => configureEncryptedConnection(db, hex),
  );
}

/// Applies the key and the pragmas every connection needs. Public so tests can
/// open databases the same way.
void configureEncryptedConnection(Database db, String hexKey) {
  // Make sure the SQLCipher build was loaded, not a system SQLite without
  // encryption (see package:sqlite3 doc/hook.md).
  final cipher = db.select('PRAGMA cipher_version');
  if (cipher.isEmpty ||
      (cipher.first.values.first as String?)?.isEmpty != false) {
    throw DatabaseOpenException(
      'SQLCipher is not available; refusing to open an unencrypted database',
    );
  }
  db.execute("PRAGMA key = \"x'$hexKey'\"");
  try {
    // Reading the schema fails if the key is wrong.
    db.select('SELECT count(*) FROM sqlite_master');
  } on SqliteException {
    throw DatabaseOpenException('Wrong key or not a database');
  }
  configureConnection(db);
}

/// Pragmas for power-cut safety (D14): every committed transaction is on disk
/// before the commit returns.
void configureConnection(Database db) {
  db.execute('PRAGMA journal_mode = WAL');
  db.execute('PRAGMA synchronous = FULL');
  db.execute('PRAGMA foreign_keys = ON');
  final check = db.select('PRAGMA quick_check');
  final result = check.map((r) => r.values.first.toString()).join('; ');
  if (result != 'ok') throw DatabaseIntegrityException(result);
}
