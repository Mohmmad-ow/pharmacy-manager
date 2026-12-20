import 'dart:io';
import 'dart:typed_data';

import '../../domain/printing/escpos.dart';
import '../../domain/repositories.dart';

/// Where receipts go. Network (Wi-Fi or Ethernet) printers on port 9100 work
/// on Windows and Android without any plugin; Bluetooth and USB printing
/// arrive once the test printers are chosen (#52).
class PrinterSettings {
  const PrinterSettings({
    this.host,
    this.port = 9100,
    this.paper = PaperWidth.mm80,
  });

  /// IP address or name of a network printer; null when none is set up.
  final String? host;
  final int port;
  final PaperWidth paper;

  bool get configured => host != null && host!.isNotEmpty;

  PrinterSettings copyWith({String? host, int? port, PaperWidth? paper}) =>
      PrinterSettings(
        host: host ?? this.host,
        port: port ?? this.port,
        paper: paper ?? this.paper,
      );
}

class PrinterNotConfigured implements Exception {
  const PrinterNotConfigured();
  @override
  String toString() => 'No receipt printer is set up';
}

class ReceiptPrinter {
  ReceiptPrinter(this._settings, {this.timeout = const Duration(seconds: 5)});

  final SettingsRepository _settings;
  final Duration timeout;

  static const _host = 'printer_host';
  static const _port = 'printer_port';
  static const _paper = 'printer_paper';

  Future<PrinterSettings> load() async {
    final host = await _settings.read(_host);
    return PrinterSettings(
      host: host == null || host.isEmpty ? null : host,
      port: int.tryParse(await _settings.read(_port) ?? '') ?? 9100,
      paper: PaperWidth.fromCode(await _settings.read(_paper)),
    );
  }

  Future<void> save(PrinterSettings s) async {
    await _settings.write(_host, s.host?.trim() ?? '');
    await _settings.write(_port, '${s.port}');
    await _settings.write(_paper, s.paper.name);
  }

  /// Sends raw ESC/POS bytes to the configured printer.
  Future<void> send(Uint8List bytes, {PrinterSettings? settings}) async {
    final s = settings ?? await load();
    if (!s.configured) throw const PrinterNotConfigured();
    final socket = await Socket.connect(s.host, s.port, timeout: timeout);
    try {
      socket.add(bytes);
      await socket.flush().timeout(timeout);
    } finally {
      await socket.close();
      socket.destroy();
    }
  }
}
