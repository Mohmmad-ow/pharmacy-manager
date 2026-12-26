import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'data/support/app_log.dart';
import 'security/vault.dart';
import 'ui/gate/app_gate.dart';
import 'ui/theme/prefs_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'IBM Plex Sans Arabic',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  try {
    final dir = await getApplicationSupportDirectory();
    final log = AppLog(File(p.join(dir.path, 'errors.log')));
    final show = FlutterError.onError;
    FlutterError.onError = (d) {
      log.record(d.exception, d.stack);
      show?.call(d);
    };
    PlatformDispatcher.instance.onError = (e, stack) {
      log.record(e, stack);
      return false; // still printed as usual
    };
    final prefs = PrefsStore(File(p.join(dir.path, 'prefs.json')));
    runApp(
      AppGate(
        vault: Vault(dir),
        prefs: prefs,
        initialPrefs: await prefs.read(),
      ),
    );
  } catch (e) {
    runApp(_StartupError(error: '$e'));
  }
}

/// Shown when the database cannot be opened (wrong key, damaged file).
class _StartupError extends StatelessWidget {
  const _StartupError({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Text(
                'تعذّر فتح قاعدة البيانات\nThe database could not be opened',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              SelectableText(error, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    ),
  );
}
