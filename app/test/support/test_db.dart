import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/db/connection.dart';
import 'package:pharmacy_manager/domain/device_context.dart';

/// A fixed test key. Never used outside tests.
final testKey = Uint8List.fromList(List.generate(32, (i) => i));

String hexOf(Uint8List key) =>
    key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// An encrypted in-memory database configured like the real one.
AppDatabase openTestDatabase() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(
    NativeDatabase.memory(
      setup: (db) => configureEncryptedConnection(db, hexOf(testKey)),
    ),
  );
}

/// A device context with a controllable clock.
class TestClock {
  TestClock([DateTime? start]) : now = start ?? DateTime.utc(2026, 12, 19, 9);
  DateTime now;
  void advance(Duration d) => now = now.add(d);
}

DeviceContext testContext(TestClock clock, {String deviceId = 'DEV-A'}) =>
    DeviceContext(
      pharmacyId: 'PHARM-1',
      deviceId: deviceId,
      clock: () => clock.now,
    );
