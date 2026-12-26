import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/library/library_store.dart';
import 'package:pharmacy_manager/data/printing/receipt_printer.dart';
import 'package:pharmacy_manager/domain/users/users.dart';
import 'package:pharmacy_manager/ui/app.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import 'test_db.dart';

/// Services over an encrypted in-memory database with a fixed clock.
AppServices testServices({
  LibraryStore? library,
  ReceiptPrinter? printer,
  bool demo = false,
  AppDatabase? db,
}) {
  final clock = TestClock();
  return AppServices.fromDatabase(
    db ?? openTestDatabase(),
    testContext(clock),
    clock: () => clock.now,
    hasher: const PinHasher.fast(),
    library: library,
    printer: printer,
    demo: demo,
  );
}

/// Pumps the app on a desktop-sized screen.
Future<AppServices> pumpApp(
  WidgetTester tester, {
  ThemePrefs prefs = const ThemePrefs(),
  AppServices? services,
  Size size = const Size(1400, 900),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final s = services ?? testServices();
  // Unmount first so stream queries are cancelled, then close the database
  // outside the fake clock; closing it inside fake time never completes.
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(s.database.close);
  });
  await tester.pumpWidget(PharmacyApp(services: s, initialPrefs: prefs));
  await tester.pumpAndSettle();
  return s;
}
