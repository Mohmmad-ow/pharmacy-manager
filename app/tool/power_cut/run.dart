// ignore_for_file: avoid_print
// Power-cut harness (issue #29): kills the app's data layer in the middle
// of sales again and again, then checks that the data is whole.
//
//   dart run tool/power_cut/run.dart [rounds]
//
// Run from app/. The kill is a hard process kill (taskkill /F on Windows,
// SIGKILL elsewhere): the process gets no chance to finish anything. It does
// not drop the operating system's write cache; a real power cut does. That
// part is covered by the manual protocol in docs/security/power-cut-test.md.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

Future<void> main(List<String> args) async {
  final rounds = args.isEmpty ? 10 : int.parse(args.first);
  final dir = await Directory.systemTemp.createTemp('power-cut');
  final rnd = Random();
  final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
  print('Data folder: ${dir.path}');

  Future<int> run(String mode) async {
    final p = await Process.start(
      flutter,
      ['test', 'tool/power_cut/worker_test.dart', '--reporter', 'expanded'],
      environment: {'PC_DIR': dir.path, 'PC_MODE': mode},
      runInShell: Platform.isWindows,
    );
    final out = StringBuffer();
    p.stdout.transform(utf8.decoder).listen(out.write);
    p.stderr.transform(utf8.decoder).listen(out.write);
    final code = await p.exitCode;
    if (code != 0) print(out);
    for (final l in LineSplitter.split('$out')) {
      if (l.startsWith('{') || l.startsWith('CHECK')) print('  $l');
    }
    return code;
  }

  Future<void> sellAndKill() async {
    final p = await Process.start(
      flutter,
      ['test', 'tool/power_cut/worker_test.dart', '--reporter', 'expanded'],
      environment: {'PC_DIR': dir.path, 'PC_MODE': 'sell'},
      runInShell: Platform.isWindows,
    );
    final selling = Completer<void>();
    p.stdout.transform(utf8.decoder).listen((s) {
      if (s.contains('SELLING') && !selling.isCompleted) selling.complete();
    });
    unawaited(p.stderr.drain<void>());
    await selling.future.timeout(const Duration(minutes: 3));
    // Let some sales through, then cut at a random moment.
    await Future<void>.delayed(Duration(milliseconds: 300 + rnd.nextInt(2500)));
    if (Platform.isWindows) {
      await Process.run('taskkill', ['/F', '/T', '/PID', '${p.pid}']);
    } else {
      p.kill(ProcessSignal.sigkill);
    }
    await p.exitCode;
  }

  if (await run('seed') != 0) exit(1);
  var failed = 0;
  for (var i = 1; i <= rounds; i++) {
    print('Round $i of $rounds');
    await sellAndKill();
    if (await run('check') != 0) failed++;
  }
  print(failed == 0 ? 'All $rounds rounds whole.' : '$failed rounds FAILED.');
  if (failed == 0) await dir.delete(recursive: true);
  exit(failed == 0 ? 0 : 1);
}
