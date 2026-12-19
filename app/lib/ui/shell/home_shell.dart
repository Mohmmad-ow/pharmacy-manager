import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Navigation frame: a rail on wide screens (Windows), a bottom bar on phones.
/// Directions follow the locale, so in Arabic the rail sits on the right.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.prefs,
    required this.onPrefsChanged,
  });

  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onPrefsChanged;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final destinations = [
      (Icons.today_outlined, Icons.today, l.navToday),
      (Icons.point_of_sale_outlined, Icons.point_of_sale, l.navSell),
      (Icons.medication_outlined, Icons.medication, l.navStock),
      (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet,
        l.navAccounts,
      ),
      (Icons.settings_outlined, Icons.settings, l.navSettings),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final body = _index == destinations.length - 1
        ? _SettingsPane(prefs: widget.prefs, onChanged: widget.onPrefsChanged)
        : const _FoundationPane();

    if (!wide) {
      return Scaffold(
        appBar: AppBar(title: Text(destinations[_index].$3)),
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: [
            for (final d in destinations)
              NavigationDestination(
                icon: Icon(d.$1),
                selectedIcon: Icon(d.$2),
                label: d.$3,
              ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Icon(
                Icons.local_pharmacy,
                color: Theme.of(context).colorScheme.primary,
                size: 32,
              ),
            ),
            destinations: [
              for (final d in destinations)
                NavigationRailDestination(
                  icon: Icon(d.$1),
                  selectedIcon: Icon(d.$2),
                  label: Text(d.$3),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _FoundationPane extends StatelessWidget {
  const _FoundationPane();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final pm = PmTheme.of(context);
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(pm.space(24)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.foundationTitle,
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: pm.space(8)),
                Text(
                  l.foundationBody,
                  style: text.bodyLarge?.copyWith(color: pm.tokens.text2),
                ),
                SizedBox(height: pm.space(16)),
                Chip(
                  avatar: Icon(Icons.lock, size: 18, color: pm.tokens.success),
                  label: Text(l.databaseEncrypted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsPane extends StatelessWidget {
  const _SettingsPane({required this.prefs, required this.onChanged});

  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          title: Text(l.language),
          trailing: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ar', label: Text('العربية')),
              ButtonSegment(value: 'en', label: Text('English')),
            ],
            selected: {prefs.locale.languageCode},
            onSelectionChanged: (s) =>
                onChanged(prefs.copyWith(locale: Locale(s.first))),
          ),
        ),
        SwitchListTile(
          title: Text(l.darkMode),
          value: prefs.mode == ThemeMode.dark,
          onChanged: (v) => onChanged(
            prefs.copyWith(mode: v ? ThemeMode.dark : ThemeMode.light),
          ),
        ),
        SwitchListTile(
          title: Text(l.largeText),
          value: prefs.textScale > 1,
          onChanged: (v) => onChanged(prefs.copyWith(textScale: v ? 1.2 : 1)),
        ),
      ],
    );
  }
}
