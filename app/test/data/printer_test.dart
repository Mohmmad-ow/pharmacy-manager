import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/printing/receipt_printer.dart';
import 'package:pharmacy_manager/data/printing/windows_printers.dart';
import 'package:pharmacy_manager/domain/printing/escpos.dart';

import '../support/test_app.dart';

Matcher problem(PrinterProblem p) =>
    throwsA(isA<PrinterException>().having((e) => e.problem, 'problem', p));

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('printer'));
  tearDown(() => dir.deleteSync(recursive: true));
  File file() => File('${dir.path}/printer.json');

  test('the choice is kept on the device', () async {
    await ReceiptPrinter(file: file()).save(
      const PrinterSettings(
        connection: PrinterConnection.windows,
        windowsPrinter: 'POS-58',
        paper: PaperWidth.mm58,
      ),
    );
    final s = await ReceiptPrinter(file: file()).load();
    expect(
      (s.connection, s.windowsPrinter, s.paper, s.configured),
      (PrinterConnection.windows, 'POS-58', PaperWidth.mm58, true),
    );
    file().writeAsStringSync('{damaged');
    expect((await ReceiptPrinter(file: file()).load()).configured, isFalse);
  });

  test('a choice saved in the database moves to the device once', () async {
    final db = testServices();
    addTearDown(db.database.close);
    await db.settings.write('printer_host', '10.0.0.9');
    await db.settings.write('printer_port', '9101');
    await db.settings.write('printer_paper', 'mm58');
    final p = ReceiptPrinter(file: file(), legacy: db.settings);
    final s = await p.load();
    expect((s.host, s.port, s.paper), ('10.0.0.9', 9101, PaperWidth.mm58));
    for (final k in ReceiptPrinter.legacyKeys) {
      expect(await db.settings.read(k), '');
    }
    // From now on the file decides, whatever the database says.
    await db.settings.write('printer_host', '10.0.0.77');
    final again = ReceiptPrinter(file: file(), legacy: db.settings);
    expect((await again.load()).host, '10.0.0.9');
  });

  test('network: the bytes arrive; a printer that is off says so', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final got = <int>[];
    final done = server.first.then((s) => s.forEach(got.addAll));
    final p = ReceiptPrinter();
    final s = PrinterSettings(host: '127.0.0.1', port: server.port);
    await p.send(Uint8List.fromList([27, 64, 1, 2]), settings: s);
    await done;
    expect(got, [27, 64, 1, 2]);
    await server.close();
    await expectLater(
      p.send(Uint8List(1), settings: s),
      problem(PrinterProblem.offline),
    );
  });

  test('Windows status flags become problems the user can act on', () {
    expect(windowsPrinterProblem(0, 0), isNull);
    // Busy, printing and power save are not problems.
    expect(windowsPrinterProblem(0x200 | 0x400 | 0x1000000, 0x40), isNull);
    expect(windowsPrinterProblem(0x80, 0), PrinterProblem.offline);
    expect(windowsPrinterProblem(0, 0x400), PrinterProblem.offline);
    expect(windowsPrinterProblem(0x10, 0), PrinterProblem.paper);
    expect(windowsJobProblem(0x8 | 0x10), isNull);
    expect(windowsJobProblem(0x2), PrinterProblem.offline);
    expect(windowsJobProblem(0x40 | 0x2), PrinterProblem.paper);
  });

  group('the real Windows queue', () {
    const queue = WindowsPrintQueue();

    test('lists printers, and an unknown name is not found', () async {
      expect(await queue.list(), isA<List<String>>());
      await expectLater(
        queue.send('No such printer 7KQ2', Uint8List(4)),
        problem(PrinterProblem.notFound),
      );
    });

    test('raw bytes reach the queue unchanged', () async {
      const pdf = 'Microsoft Print to PDF';
      if (!(await queue.list()).contains(pdf)) {
        markTestSkipped('needs "$pdf"');
        return;
      }
      // Sent to a file, so nothing is printed and no dialog opens.
      final out = File('${dir.path}\\out.bin');
      final bytes = Uint8List.fromList(
        List.generate(100000, (i) => (i * 7) & 0xFF),
      );
      await queue.send(pdf, bytes, outputFile: out.path);
      expect(out.readAsBytesSync(), bytes);
    });
  }, skip: Platform.isWindows ? false : 'Windows only');
}
