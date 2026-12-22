import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/data/printing/receipt_printer.dart';
import 'package:pharmacy_manager/ui/gate/app_gate.dart';
import 'package:pharmacy_manager/ui/l10n/app_localizations.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import '../support/test_app.dart';

class _FakeQueue implements SystemPrinters {
  List<String> printers = ['Office A4', 'POS-58'];
  final sent = <(String, int)>[];
  PrinterProblem? problem;

  @override
  Future<List<String>> list() async => printers;

  @override
  Future<void> send(String printer, Uint8List bytes) async {
    if (problem != null) throw PrinterException(problem!);
    sent.add((printer, bytes.length));
  }
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<ReceiptPrinter> _pump(WidgetTester t, _FakeQueue? queue) async {
  t.view.physicalSize = const Size(360, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final printer = ReceiptPrinter(system: queue);
  final s = testServices(printer: printer);
  addTearDown(() async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(s.database.close);
  });
  const prefs = ThemePrefs(locale: Locale('en'));
  await t.pumpWidget(
    MaterialApp(
      locale: prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: buildTheme(prefs, Brightness.light),
      home: PrinterStep(services: s, onOpen: () {}),
    ),
  );
  await t.pumpAndSettle();
  return printer;
}

void main() {
  testWidgets('Windows: choose an installed printer and print', (t) async {
    final queue = _FakeQueue();
    final printer = await _pump(t, queue);
    expect(find.byKey(const Key('printer-host')), findsNothing);
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('POS-58').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('printer-test')));
    await _settle(t);
    expect((await printer.load()).windowsPrinter, 'POS-58');

    queue.problem = PrinterProblem.offline;
    await t.tap(find.byKey(const Key('print')));
    await _settle(t);
    expect(queue.sent, isEmpty);
    expect(find.textContaining('off or not connected'), findsOneWidget);

    queue.problem = null;
    await t.tap(find.byKey(const Key('print')));
    await _settle(t);
    expect(queue.sent.single.$1, 'POS-58');
    expect(queue.sent.single.$2, greaterThan(1000));
  });

  testWidgets('a saved printer that Windows lost is still shown', (t) async {
    final queue = _FakeQueue();
    final printer = await _pump(t, queue);
    await printer.save(
      const PrinterSettings(
        connection: PrinterConnection.windows,
        windowsPrinter: 'POS-58',
      ),
    );
    queue.printers = ['Office A4'];
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('POS-58').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('printer-refresh')));
    await t.pumpAndSettle();
    expect(find.text('POS-58'), findsOneWidget);
    expect(find.textContaining('no longer has this printer'), findsOneWidget);
    // The network option is still there.
    await t.tap(find.byKey(const Key('printer-network')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('printer-host')), findsOneWidget);
  });

  testWidgets('without a print queue only the network is offered', (t) async {
    await _pump(t, null);
    expect(find.byKey(const Key('printer-windows')), findsNothing);
    expect(find.byKey(const Key('printer-host')), findsOneWidget);
  });
}
