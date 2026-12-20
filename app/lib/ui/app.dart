import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import 'l10n/app_localizations.dart';
import 'services_scope.dart';
import 'shell/home_shell.dart';
import 'theme/app_theme.dart';

/// Root widget. Holds the theme preferences (moved into the settings table in
/// a later milestone) and provides the services to every screen.
class PharmacyApp extends StatefulWidget {
  const PharmacyApp({
    super.key,
    required this.services,
    this.initialPrefs = const ThemePrefs(),
  });

  final AppServices services;
  final ThemePrefs initialPrefs;

  @override
  State<PharmacyApp> createState() => _PharmacyAppState();
}

class _PharmacyAppState extends State<PharmacyApp> {
  late ThemePrefs _prefs = widget.initialPrefs;

  void _update(ThemePrefs p) => setState(() => _prefs = p);

  @override
  Widget build(BuildContext context) {
    return ServicesScope(
      services: widget.services,
      child: MaterialApp(
        onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
        debugShowCheckedModeBanner: false,
        locale: _prefs.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        // Material, Cupertino and widget delegates from material_ui; the
        // generated AppLocalizations list uses deprecated copies.
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        themeMode: _prefs.mode,
        theme: buildTheme(_prefs, Brightness.light),
        darkTheme: buildTheme(_prefs, Brightness.dark),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(_prefs.textScale)),
          child: child!,
        ),
        home: HomeShell(prefs: _prefs, onPrefsChanged: _update),
      ),
    );
  }
}
