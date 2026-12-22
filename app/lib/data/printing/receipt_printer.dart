import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/printing/escpos.dart';
import '../../domain/repositories.dart';

/// How the bytes reach the printer (D17).
enum PrinterConnection {
  /// A network printer (Wi-Fi or cable) on port 9100.
  network,

  /// A printer installed in Windows: USB, paired Bluetooth or shared.
  windows,
}

class PrinterSettings {
  const PrinterSettings({
    this.connection = PrinterConnection.network,
    this.host,
    this.port = 9100,
    this.windowsPrinter,
    this.paper = PaperWidth.mm80,
  });

  factory PrinterSettings.fromJson(Map<String, Object?> m) => PrinterSettings(
    connection:
        PrinterConnection.values.asNameMap()[m['connection']] ??
        PrinterConnection.network,
    host: m['host'] as String?,
    port: m['port'] as int? ?? 9100,
    windowsPrinter: m['windows_printer'] as String?,
    paper: PaperWidth.fromCode(m['paper'] as String?),
  );

  Map<String, Object?> toJson() => {
    'connection': connection.name,
    'host': host,
    'port': port,
    'windows_printer': windowsPrinter,
    'paper': paper.name,
  };

  final PrinterConnection connection;

  /// IP address or name of a network printer.
  final String? host;
  final int port;

  /// The printer's name in Windows.
  final String? windowsPrinter;
  final PaperWidth paper;

  bool get configured =>
      (switch (connection) {
                PrinterConnection.network => host,
                PrinterConnection.windows => windowsPrinter,
              } ??
              '')
          .isNotEmpty;
}

class PrinterNotConfigured implements Exception {
  const PrinterNotConfigured();
  @override
  String toString() => 'No receipt printer is set up';
}

enum PrinterProblem {
  /// Off, unplugged or out of reach.
  offline,

  /// Out of paper, jammed, or its cover is open.
  paper,

  /// Windows no longer has a printer with this name.
  notFound,

  /// Windows would not take the job.
  refused,
}

class PrinterException implements Exception {
  const PrinterException(this.problem);
  final PrinterProblem problem;
  @override
  String toString() => 'PrinterException: ${problem.name}';
}

/// Printers installed in the operating system.
abstract interface class SystemPrinters {
  Future<List<String>> list();
  Future<void> send(String printer, Uint8List bytes);
}

/// Sends receipts and labels to this device's printer.
///
/// The choice is kept in [file] on the device and never in the database, so
/// backup and transfer cannot carry one device's printer to another (D18).
class ReceiptPrinter {
  ReceiptPrinter({
    this.file,
    this.legacy,
    this.system,
    this.timeout = const Duration(seconds: 5),
  });

  /// Null keeps the choice in memory only (tests).
  final File? file;

  /// Where versions before D18 kept the choice; moved to [file] once.
  final SettingsRepository? legacy;

  /// Null where the system has no print queue we can use (Android).
  final SystemPrinters? system;
  final Duration timeout;

  PrinterSettings? _current;

  /// The keys used in the shared settings table before D18.
  static const legacyKeys = ['printer_host', 'printer_port', 'printer_paper'];

  Future<PrinterSettings> load() async => _current ??= await _read();

  Future<PrinterSettings> _read() async {
    final f = file;
    if (f != null && await f.exists()) {
      try {
        return PrinterSettings.fromJson(
          jsonDecode(await f.readAsString()) as Map<String, Object?>,
        );
      } on Object {
        // A damaged file only means choosing the printer again.
        return const PrinterSettings();
      }
    }
    return await _moveLegacy() ?? const PrinterSettings();
  }

  Future<PrinterSettings?> _moveLegacy() async {
    final old = legacy;
    if (old == null) return null;
    final [host, port, paper] = [
      for (final k in legacyKeys) await old.read(k) ?? '',
    ];
    if (host.isEmpty && paper.isEmpty) return null;
    final s = PrinterSettings(
      host: host.isEmpty ? null : host,
      port: int.tryParse(port) ?? 9100,
      paper: PaperWidth.fromCode(paper),
    );
    // The file first: a power cut in between repeats the move, never loses it.
    await save(s);
    for (final k in legacyKeys) {
      await old.write(k, '');
    }
    return s;
  }

  Future<void> save(PrinterSettings s) async {
    final f = file;
    if (f != null) {
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.new');
      await tmp.writeAsString(jsonEncode(s.toJson()), flush: true);
      await tmp.rename(f.path);
    }
    _current = s;
  }

  /// Sends raw ESC/POS bytes to the configured printer. Throws a
  /// [PrinterException] when it cannot print.
  Future<void> send(Uint8List bytes, {PrinterSettings? settings}) async {
    final s = settings ?? await load();
    if (!s.configured) throw const PrinterNotConfigured();
    switch (s.connection) {
      case PrinterConnection.network:
        await _sendNetwork(s, bytes);
      case PrinterConnection.windows:
        final sys = system;
        if (sys == null) throw const PrinterNotConfigured();
        await sys.send(s.windowsPrinter!, bytes);
    }
  }

  Future<void> _sendNetwork(PrinterSettings s, Uint8List bytes) async {
    try {
      final socket = await Socket.connect(s.host, s.port, timeout: timeout);
      try {
        socket.add(bytes);
        await socket.flush().timeout(timeout);
        await socket.close().timeout(timeout);
      } finally {
        socket.destroy();
      }
    } on SocketException {
      throw const PrinterException(PrinterProblem.offline);
    } on TimeoutException {
      throw const PrinterException(PrinterProblem.offline);
    }
  }
}
