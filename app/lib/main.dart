import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'bootstrap.dart';
import 'data/dev/demo_seed.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final services = await openAppServices();
    // Debug builds only: `flutter run --dart-define=SEED_DEMO=true` fills an
    // empty database with demo data for manual testing.
    if (kDebugMode && const bool.fromEnvironment('SEED_DEMO')) {
      final r = await seedDemoData(
        catalogue: services.catalogue,
        purchases: services.purchases,
        settings: services.settings,
        today: services.today,
        userId: services.userId,
      );
      debugPrint(r.skipped ? 'Demo data: database not empty, skipped' : '$r');
    }
    runApp(PharmacyApp(services: services));
  } catch (e) {
    runApp(_StartupError(error: '$e'));
  }
}

/// Shown when the database cannot be opened (wrong key, damaged file).
/// Restore from backup arrives with M4.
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
