import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'receipt_printer.dart';

/// Prints through the Windows print queue (D17). One path covers USB
/// printers, paired Bluetooth printers and printers shared by another
/// computer: the bytes go to the queue as they are, so the printer's driver
/// does not touch them.
class WindowsPrintQueue implements SystemPrinters {
  const WindowsPrintQueue({this.watch = const Duration(seconds: 6)});

  /// How long to watch a job for trouble. The queue accepts a job even when
  /// the printer is off, so being accepted is not the same as printed.
  final Duration watch;

  @override
  Future<List<String>> list() => Isolate.run(_list);

  // Printer calls can block for seconds (a shared printer whose computer is
  // off), so they never run on the UI's isolate.
  @override
  Future<void> send(String printer, Uint8List bytes, {String? outputFile}) {
    final wait = watch;
    return Isolate.run(() => _send(printer, bytes, wait, outputFile));
  }
}

final _spool = DynamicLibrary.open('winspool.drv');

final _enumPrinters = _spool
    .lookupFunction<
      Int32 Function(
        Uint32,
        Pointer<Utf16>,
        Uint32,
        Pointer<Uint8>,
        Uint32,
        Pointer<Uint32>,
        Pointer<Uint32>,
      ),
      int Function(
        int,
        Pointer<Utf16>,
        int,
        Pointer<Uint8>,
        int,
        Pointer<Uint32>,
        Pointer<Uint32>,
      )
    >('EnumPrintersW');
final _openPrinter = _spool
    .lookupFunction<
      Int32 Function(Pointer<Utf16>, Pointer<IntPtr>, Pointer<Void>),
      int Function(Pointer<Utf16>, Pointer<IntPtr>, Pointer<Void>)
    >('OpenPrinterW');
final _getPrinter = _spool
    .lookupFunction<
      Int32 Function(IntPtr, Uint32, Pointer<Uint8>, Uint32, Pointer<Uint32>),
      int Function(int, int, Pointer<Uint8>, int, Pointer<Uint32>)
    >('GetPrinterW');
final _getDriver = _spool
    .lookupFunction<
      Int32 Function(
        IntPtr,
        Pointer<Utf16>,
        Uint32,
        Pointer<Uint8>,
        Uint32,
        Pointer<Uint32>,
      ),
      int Function(
        int,
        Pointer<Utf16>,
        int,
        Pointer<Uint8>,
        int,
        Pointer<Uint32>,
      )
    >('GetPrinterDriverW');
final _startDoc = _spool
    .lookupFunction<
      Uint32 Function(IntPtr, Uint32, Pointer<_DocInfo>),
      int Function(int, int, Pointer<_DocInfo>)
    >('StartDocPrinterW');
final _write = _spool
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<Uint8>, Uint32, Pointer<Uint32>),
      int Function(int, Pointer<Uint8>, int, Pointer<Uint32>)
    >('WritePrinter');
final _getJob = _spool
    .lookupFunction<
      Int32 Function(
        IntPtr,
        Uint32,
        Uint32,
        Pointer<Uint8>,
        Uint32,
        Pointer<Uint32>,
      ),
      int Function(int, int, int, Pointer<Uint8>, int, Pointer<Uint32>)
    >('GetJobW');
final _setJob = _spool
    .lookupFunction<
      Int32 Function(IntPtr, Uint32, Uint32, Pointer<Uint8>, Uint32),
      int Function(int, int, int, Pointer<Uint8>, int)
    >('SetJobW');

int Function(int) _simple(String name) =>
    _spool.lookupFunction<Int32 Function(IntPtr), int Function(int)>(name);
final _startPage = _simple('StartPagePrinter');
final _endPage = _simple('EndPagePrinter');
final _endDoc = _simple('EndDocPrinter');
final _close = _simple('ClosePrinter');

/// DOC_INFO_1W
final class _DocInfo extends Struct {
  external Pointer<Utf16> name;
  external Pointer<Utf16> outputFile;
  external Pointer<Utf16> dataType;
}

/// PRINTER_INFO_4W: the only level that lists shared printers without
/// contacting the computers they belong to.
final class _PrinterInfo4 extends Struct {
  external Pointer<Utf16> name;
  external Pointer<Utf16> server;
  @Uint32()
  external int attributes;
}

/// PRINTER_INFO_2W
final class _PrinterInfo2 extends Struct {
  external Pointer<Utf16> server;
  external Pointer<Utf16> name;
  external Pointer<Utf16> share;
  external Pointer<Utf16> port;
  external Pointer<Utf16> driver;
  external Pointer<Utf16> comment;
  external Pointer<Utf16> location;
  external Pointer<Void> devMode;
  external Pointer<Utf16> sepFile;
  external Pointer<Utf16> processor;
  external Pointer<Utf16> dataType;
  external Pointer<Utf16> parameters;
  external Pointer<Void> security;
  @Uint32()
  external int attributes;
  @Uint32()
  external int priority;
  @Uint32()
  external int defaultPriority;
  @Uint32()
  external int startTime;
  @Uint32()
  external int untilTime;
  @Uint32()
  external int status;
  @Uint32()
  external int jobs;
  @Uint32()
  external int averagePpm;
}

/// DRIVER_INFO_8W, up to the attributes.
final class _DriverInfo8 extends Struct {
  @Uint32()
  external int version;
  @Array(10)
  external Array<Pointer<Utf16>> names;
  @Uint64()
  external int driverDate;
  @Uint64()
  external int driverVersion;
  @Array(8)
  external Array<Pointer<Utf16>> details;
  @Uint32()
  external int attributes;
}

/// JOB_INFO_1W, up to the status.
final class _JobInfo1 extends Struct {
  @Uint32()
  external int id;
  external Pointer<Utf16> printer;
  external Pointer<Utf16> machine;
  external Pointer<Utf16> user;
  external Pointer<Utf16> document;
  external Pointer<Utf16> dataType;
  external Pointer<Utf16> statusText;
  @Uint32()
  external int status;
}

List<String> _list() => using((a) {
  const localAndConnected = 2 | 4;
  final needed = a<Uint32>();
  final count = a<Uint32>();
  _enumPrinters(localAndConnected, nullptr, 4, nullptr, 0, needed, count);
  if (needed.value == 0) return const <String>[];
  final size = needed.value;
  final buf = a<Uint8>(size);
  if (_enumPrinters(localAndConnected, nullptr, 4, buf, size, needed, count) ==
      0) {
    return const <String>[];
  }
  final infos = buf.cast<_PrinterInfo4>();
  return [
    for (var i = 0; i < count.value; i++) (infos + i).ref.name.toDartString(),
  ]..sort((x, y) => x.toLowerCase().compareTo(y.toLowerCase()));
});

/// What a PRINTER_STATUS_* and attributes pair means for us; null when it
/// can print.
PrinterProblem? windowsPrinterProblem(int status, int attributes) {
  const paperJam = 0x8, paperOut = 0x10, paperProblem = 0x40;
  const offline = 0x80, notAvailable = 0x1000, doorOpen = 0x400000;
  const workOffline = 0x400;
  if (status & (paperJam | paperOut | paperProblem | doorOpen) != 0) {
    return PrinterProblem.paper;
  }
  if (status & (offline | notAvailable) != 0 || attributes & workOffline != 0) {
    return PrinterProblem.offline;
  }
  return null;
}

/// The same for a JOB_STATUS_*.
PrinterProblem? windowsJobProblem(int status) {
  const error = 0x2, offline = 0x20, paperOut = 0x40;
  const blocked = 0x200, userIntervention = 0x400;
  if (status & (paperOut | userIntervention) != 0) return PrinterProblem.paper;
  if (status & (error | offline | blocked) != 0) return PrinterProblem.offline;
  return null;
}

void _send(String printer, Uint8List bytes, Duration watch, String? file) =>
    using((a) {
      final h = a<IntPtr>();
      if (_openPrinter(printer.toNativeUtf16(allocator: a), h, nullptr) == 0) {
        throw const PrinterException(PrinterProblem.notFound);
      }
      final handle = h.value;
      try {
        // Nothing is queued for a printer known to be off: old receipts would
        // all come out when it is switched on again.
        final problem = _printerProblem(a, handle);
        if (problem != null) throw PrinterException(problem);
        final job = _queue(a, handle, bytes, file);
        _watch(a, handle, job, watch);
      } finally {
        _close(handle);
      }
    });

PrinterProblem? _printerProblem(Arena a, int handle) {
  final needed = a<Uint32>();
  _getPrinter(handle, 2, nullptr, 0, needed);
  if (needed.value == 0) return null;
  final size = needed.value;
  final buf = a<Uint8>(size);
  if (_getPrinter(handle, 2, buf, size, needed) == 0) return null;
  final info = buf.cast<_PrinterInfo2>().ref;
  return windowsPrinterProblem(info.status, info.attributes);
}

/// The data type that reaches the printer untouched. XPS-based drivers (all
/// "v4" ones) put RAW data through their own converter, which swallows
/// ESC/POS; for them it is XPS_PASS.
String _rawType(Arena a, int handle) {
  const xpsDriver = 0x2; // PRINTER_DRIVER_XPS
  final needed = a<Uint32>();
  _getDriver(handle, nullptr, 8, nullptr, 0, needed);
  if (needed.value == 0) return 'RAW';
  final size = needed.value;
  final buf = a<Uint8>(size);
  if (_getDriver(handle, nullptr, 8, buf, size, needed) == 0) return 'RAW';
  final driver = buf.cast<_DriverInfo8>().ref;
  return driver.attributes & xpsDriver != 0 ? 'XPS_PASS' : 'RAW';
}

int _queue(Arena a, int handle, Uint8List bytes, String? file) {
  final doc = a<_DocInfo>();
  doc.ref
    ..name = 'Pharmacy Manager'.toNativeUtf16(allocator: a)
    ..outputFile = file == null ? nullptr : file.toNativeUtf16(allocator: a)
    ..dataType = _rawType(a, handle).toNativeUtf16(allocator: a);
  final job = _startDoc(handle, 1, doc);
  if (job == 0) throw const PrinterException(PrinterProblem.refused);
  var ok = false;
  try {
    if (_startPage(handle) == 0) {
      throw const PrinterException(PrinterProblem.refused);
    }
    final data = a<Uint8>(bytes.length);
    data.asTypedList(bytes.length).setAll(0, bytes);
    final written = a<Uint32>();
    var at = 0;
    while (at < bytes.length) {
      if (_write(handle, data + at, bytes.length - at, written) == 0 ||
          written.value == 0) {
        throw const PrinterException(PrinterProblem.refused);
      }
      at += written.value;
    }
    _endPage(handle);
    ok = true;
  } finally {
    if (!ok) _cancel(handle, job);
    _endDoc(handle);
  }
  return job;
}

/// Follows the job until it leaves the queue. A job in trouble is taken out,
/// so pressing Print again does not print it twice.
void _watch(Arena a, int handle, int job, Duration watch) {
  final clock = Stopwatch()..start();
  final needed = a<Uint32>();
  const size = 8192;
  final buf = a<Uint8>(size);
  while (clock.elapsed < watch) {
    // Gone from the queue: printed.
    if (_getJob(handle, job, 1, buf, size, needed) == 0) return;
    final problem = windowsJobProblem(buf.cast<_JobInfo1>().ref.status);
    if (problem != null) {
      _cancel(handle, job);
      throw PrinterException(problem);
    }
    sleep(const Duration(milliseconds: 200));
  }
  // Still printing without trouble (a long receipt on a slow printer).
}

void _cancel(int handle, int job) {
  const delete = 5; // JOB_CONTROL_DELETE
  _setJob(handle, job, 0, nullptr, delete);
}
