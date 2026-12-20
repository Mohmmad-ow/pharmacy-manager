import 'package:material_ui/material_ui.dart';

import '../common/common.dart';
import '../l10n/app_localizations.dart';
import '../pricing/rates_screen.dart';
import '../printing/printer_settings_card.dart';
import '../purchasing/receive_screen.dart';
import '../sales/sales_history_screen.dart';
import '../sales/sell_screen.dart';
import '../stock/expiry_screen.dart';
import '../stock/reorder_screen.dart';
import '../stock/stock_list_screen.dart';
import '../theme/app_theme.dart';

class _Destination {
  const _Destination(
    this.icon,
    this.selectedIcon,
    this.label,
    this.build, {
    this.group,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String Function(AppLocalizations) label;
  final Widget Function() build;
  final String Function(AppLocalizations)? group;
}

/// Navigation frame: a permanent sidebar on wide screens (Windows, tablets in
/// landscape) and a drawer on phones. In Arabic the sidebar sits on the right.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.prefs,
    required this.onPrefsChanged,
    this.initialIndex = 1,
  });

  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onPrefsChanged;
  final int initialIndex;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late int _index = widget.initialIndex;

  List<_Destination> get _destinations => [
    _Destination(
      Icons.today_outlined,
      Icons.today,
      (l) => l.navToday,
      () => const _LaterPane(),
    ),
    _Destination(
      Icons.point_of_sale_outlined,
      Icons.point_of_sale,
      (l) => l.navSell,
      () => const SellScreen(),
    ),
    _Destination(
      Icons.receipt_long_outlined,
      Icons.receipt_long,
      (l) => l.navSales,
      () => const SalesHistoryScreen(),
    ),
    _Destination(
      Icons.medication_outlined,
      Icons.medication,
      (l) => l.navStock,
      () => const StockListScreen(),
      group: (l) => l.navStock,
    ),
    _Destination(
      Icons.local_shipping_outlined,
      Icons.local_shipping,
      (l) => l.navReceive,
      () => const ReceiveScreen(embedded: true),
    ),
    _Destination(
      Icons.event_busy_outlined,
      Icons.event_busy,
      (l) => l.navExpiry,
      () => const ExpiryScreen(),
    ),
    _Destination(
      Icons.playlist_add_check_outlined,
      Icons.playlist_add_check,
      (l) => l.navReorder,
      () => const ReorderScreen(),
    ),
    _Destination(
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_wallet,
      (l) => l.navAccounts,
      () => const _LaterPane(),
      group: (l) => l.navAccounts,
    ),
    _Destination(
      Icons.settings_outlined,
      Icons.settings,
      (l) => l.navSettings,
      () =>
          _SettingsPane(prefs: widget.prefs, onChanged: widget.onPrefsChanged),
    ),
  ];

  Widget _drawer(BuildContext context, {required bool closeOnTap}) {
    final l = context.l10n;
    final d = _destinations;
    final pm = PmTheme.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    return Material(
      color: pm.tokens.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
              child: Row(
                children: [
                  Icon(
                    Icons.local_pharmacy,
                    color: Theme.of(context).colorScheme.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.appTitle,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            for (final (i, x) in d.indexed) ...[
              if (x.group != null && i > 0)
                const Divider(indent: 12, endIndent: 12),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: ListTile(
                  selected: i == _index,
                  selectedColor: primary,
                  selectedTileColor: primary.withValues(alpha: .10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(pm.rMd),
                  ),
                  leading: Icon(i == _index ? x.selectedIcon : x.icon),
                  title: Text(
                    x.label(l),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    setState(() => _index = i);
                    if (closeOnTap) Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = _destinations[_index];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (!wide) {
      return Scaffold(
        appBar: AppBar(title: Text(d.label(l))),
        drawer: Drawer(
          child: Builder(builder: (c) => _drawer(c, closeOnTap: true)),
        ),
        body: KeyedSubtree(key: ValueKey(_index), child: d.build()),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          SizedBox(width: 260, child: _drawer(context, closeOnTap: false)),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    d.label(l),
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: KeyedSubtree(key: ValueKey(_index), child: d.build()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LaterPane extends StatelessWidget {
  const _LaterPane();

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: Icons.construction_outlined,
    title: context.l10n.comingLater,
  );
}

class _SettingsPane extends StatelessWidget {
  const _SettingsPane({required this.prefs, required this.onChanged});

  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ReadableWidth(
          maxWidth: 640,
          child: Card(
            child: Column(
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
                  onChanged: (v) =>
                      onChanged(prefs.copyWith(textScale: v ? 1.2 : 1)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const ReadableWidth(maxWidth: 640, child: PrinterSettingsCard()),
        const SizedBox(height: 12),
        ReadableWidth(
          maxWidth: 640,
          child: Card(
            child: ListTile(
              key: const Key('open-rates'),
              leading: const Icon(Icons.currency_exchange),
              title: Text(l.openRates),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RatesScreen()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
