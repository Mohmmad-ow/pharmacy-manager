import 'dart:io';

/// Errors on this device, for the support file (F20). Only the kind of error
/// and where in the code it happened are kept. The message is left out on
/// purpose: it can hold customer names or other data.
class AppLog {
  AppLog(this.file);
  final File file;

  static const maxBytes = 128 * 1024;
  static const _frames = 15;

  static final _codeFrame = RegExp(r'\((package|dart):[^)]*\)');

  void record(Object error, StackTrace? stack, {DateTime? at}) {
    try {
      final b = StringBuffer(
        '${(at ?? DateTime.now()).toUtc().toIso8601String()} '
        '${error.runtimeType}\n',
      );
      final frames = '${stack ?? ''}'
          .split('\n')
          .where(_codeFrame.hasMatch)
          .take(_frames);
      for (final f in frames) {
        b.writeln('  ${f.trim()}');
      }
      file.parent.createSync(recursive: true);
      if (file.existsSync() && file.lengthSync() > maxBytes) {
        final text = file.readAsStringSync();
        final half = text.substring(text.length ~/ 2);
        file.writeAsStringSync(half.substring(half.indexOf('\n') + 1));
      }
      file.writeAsStringSync('$b', mode: FileMode.append);
    } on Object {
      // Logging must never cause an error of its own.
    }
  }

  String read() {
    try {
      return file.existsSync() ? file.readAsStringSync() : '';
    } on Object {
      return '';
    }
  }
}
