import 'package:material_ui/material_ui.dart';

import '../accounts/accounts_screen.dart';
import '../close/backup_card.dart';
import '../../domain/stock/movement.dart';
import '../../domain/stock/reports.dart';
import '../gate/app_gate.dart';
import '../gate/security_card.dart';
import '../close/close_screen.dart';
import '../common/appearance_controls.dart';
import '../common/common.dart';
import '../common/pharmacy_logo.dart';
import '../l10n/app_localizations.dart';
import '../pricing/rates_screen.dart';
import '../labels/label_screen.dart';
import '../library/library_screen.dart';
import '../printing/printer_settings_card.dart';
import '../support/support_tile.dart';
import '../purchasing/receive_screen.dart';
import '../sales/sales_history_screen.dart';
import '../sales/sell_screen.dart';
import '../stock/expiry_screen.dart';
import '../stock/reorder_screen.dart';
import '../stock/stock_list_screen.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import '../today/today_screen.dart';
import '../users/users_ui.dart';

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

  /// Null until read; single-user mode never locks.
  bool? _rolesOn;
  bool _locked = false;
  static const _today = 0, _sell = 1, _sales = 2, _stock = 3, _receive = 4;
  static const _expiry = 5, _reorder = 6, _accounts = 7, _close = 8;

  /// A cart or a half-typed invoice survives a look at another page.
  static const _kept = {_sell, _receive};
  late final _opened = <int>{widget.initialIndex};

  /// What a page opened from Today starts on.
  ExpiryWindow _expiryWindow = ExpiryWindow.days30;
  PartyType _party = PartyType.supplier;

  void _select(
    int index, {
    ExpiryWindow expiry = ExpiryWindow.days30,
    PartyType party = PartyType.supplier,
  }) => setState(() {
    _index = index;
    _opened.add(index);
    _expiryWindow = expiry;
    _party = party;
  });

  void _openFromToday(TodayLink link) => switch (link) {
    TodayLink.sell => _select(_sell),
    TodayLink.sales => _select(_sales),
    TodayLink.receive => _select(_receive),
    TodayLink.expiring => _select(_expiry),
    TodayLink.expired => _select(_expiry, expiry: ExpiryWindow.expired),
    TodayLink.reorder => _select(_reorder),
    TodayLink.customers => _select(_accounts, party: PartyType.customer),
    TodayLink.close => _select(_close),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRoles());
  }

  /// At start-up roles mean the lock screen; when the owner switches them
  /// on in settings they are already signed in.
  Future<void> _checkRoles({bool lock = true}) async {
    final on = await context.services.users.rolesEnabled();
    if (!mounted) return;
    setState(() {
      _rolesOn = on;
      _locked = on && lock;
    });
  }

  void _switchUser() => setState(() => _locked = true);

  List<_Destination> get _destinations => [
    _Destination(
      Icons.today_outlined,
      Icons.today,
      (l) => l.navToday,
      () => TodayScreen(onOpen: _openFromToday),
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
      () => ExpiryScreen(initialWindow: _expiryWindow),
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
      () => AccountsScreen(initialType: _party),
      group: (l) => l.navAccounts,
    ),
    _Destination(
      Icons.lock_clock_outlined,
      Icons.lock_clock,
      (l) => l.navClose,
      () => const CloseScreen(),
    ),
    _Destination(
      Icons.settings_outlined,
      Icons.settings,
      (l) => l.navSettings,
      () => _SettingsPane(
        prefs: widget.prefs,
        onChanged: widget.onPrefsChanged,
        onRolesChanged: () => _checkRoles(lock: false),
      ),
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
                    _select(i);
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

  Widget? _userChip(BuildContext context) {
    if (_rolesOn != true) return null;
    final u = context.services.user;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ActionChip(
        key: const Key('switch-user'),
        avatar: Icon(u.isOwner ? Icons.verified_user : Icons.person, size: 18),
        label: Text(u.name),
        tooltip: context.l10n.switchUser,
        onPressed: _switchUser,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_locked) {
      return LockScreen(
        onSignedIn: (u) {
          context.services.currentUser.value = u;
          setState(() => _locked = false);
        },
      );
    }
    final l = context.l10n;
    final d = _destinations[_index];
    final chip = _userChip(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (!wide) {
      return _withDemo(
        context,
        Scaffold(
          appBar: AppBar(title: Text(d.label(l)), actions: [?chip]),
          drawer: Drawer(
            child: Builder(builder: (c) => _drawer(c, closeOnTap: true)),
          ),
          body: _pages(),
          bottomNavigationBar: _bottomBar(context),
        ),
      );
    }
    return _withDemo(
      context,
      Scaffold(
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
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            d.label(l),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        ?chip,
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: _pages()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The open page, with the kept ones alive but hidden behind it.
  Widget _pages() => Stack(
    fit: StackFit.expand,
    children: [
      for (final (i, d) in _destinations.indexed)
        if (i == _index || (_kept.contains(i) && _opened.contains(i)))
          Offstage(
            key: ValueKey('page-$i'),
            offstage: i != _index,
            // Hidden pages neither animate nor receive a scanner's keys.
            child: TickerMode(
              enabled: i == _index,
              child: ExcludeFocus(excluding: i != _index, child: d.build()),
            ),
          ),
    ],
  );

  /// The four pages used all day, one tap away on a phone. "More" opens the
  /// full menu. Left out on a phone on its side, where height is short.
  Widget? _bottomBar(BuildContext context) {
    if (MediaQuery.sizeOf(context).height < 500) return null;
    final l = context.l10n;
    final d = _destinations;
    const tabs = [_sell, _stock, _sales, _today];
    final labels = [l.navSell, l.navStockShort, l.navSalesShort, l.navToday];
    final at = tabs.indexOf(_index);
    return Builder(
      builder: (context) => NavigationBar(
        key: const Key('bottom-bar'),
        selectedIndex: at < 0 ? tabs.length : at,
        onDestinationSelected: (i) => i == tabs.length
            ? Scaffold.of(context).openDrawer()
            : _select(tabs[i]),
        destinations: [
          for (final (i, x) in tabs.indexed)
            NavigationDestination(
              icon: Icon(d[x].icon),
              selectedIcon: Icon(d[x].selectedIcon),
              label: labels[i],
            ),
          NavigationDestination(icon: const Icon(Icons.menu), label: l.navMore),
        ],
      ),
    );
  }

  /// Demo mode (D11) shows a banner and a way out on every screen.
  Widget _withDemo(BuildContext context, Widget child) {
    if (!context.services.demo) return child;
    final l = context.l10n;
    return Column(
      children: [
        // The banner is the top of the screen, so it makes room for the
        // phone's status bar and the screen below it does not.
        ColoredBox(
          color: PmTheme.of(context).tokens.surface,
          child: SafeArea(
            bottom: false,
            child: MaterialBanner(
              key: const Key('demo-banner'),
              content: Text(l.demoBanner),
              leading: const Icon(Icons.science_outlined),
              actions: [
                TextButton(
                  key: const Key('exit-demo'),
                  onPressed: () => GateScope.maybeOf(context)?.lock(),
                  child: Text(l.exitDemo),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child,
          ),
        ),
      ],
    );
  }
}

class _SettingsPane extends StatelessWidget {
  const _SettingsPane({
    required this.prefs,
    required this.onChanged,
    required this.onRolesChanged,
  });

  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onChanged;
  final VoidCallback onRolesChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final owner = context.services.user.isOwner;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ReadableWidth(
          maxWidth: 640,
          child: Card(
            child: AppearanceControls(prefs: prefs, onChanged: onChanged),
          ),
        ),
        if (owner) ...[
          const SizedBox(height: 12),
          const ReadableWidth(maxWidth: 640, child: PharmacyCard()),
        ],
        const SizedBox(height: 12),
        const ReadableWidth(maxWidth: 640, child: PrinterSettingsCard()),
        if (owner) ...[
          const SizedBox(height: 12),
          ReadableWidth(
            maxWidth: 640,
            child: UsersCard(onRolesChanged: onRolesChanged),
          ),
        ],
        if (owner && context.services.backups != null) ...[
          const SizedBox(height: 12),
          const ReadableWidth(maxWidth: 640, child: BackupCard()),
        ],
        if (owner && context.services.vault != null) ...[
          const SizedBox(height: 12),
          const ReadableWidth(maxWidth: 640, child: SecurityCard()),
        ],
        if (owner) const SizedBox(height: 12),
        if (owner)
          ReadableWidth(
            maxWidth: 640,
            child: Card(
              child: Column(
                children: [
                  if (context.services.library != null)
                    ListTile(
                      key: const Key('open-library'),
                      leading: const Icon(Icons.menu_book_outlined),
                      title: Text(l.medicineLibrary),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const LibraryScreen(),
                        ),
                      ),
                    ),
                  ListTile(
                    key: const Key('open-labels'),
                    leading: const Icon(Icons.label_outline),
                    title: Text(l.instructionLabel),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LabelScreen(),
                      ),
                    ),
                  ),
                  const SupportTile(),
                  ListTile(
                    key: const Key('open-rates'),
                    leading: const Icon(Icons.currency_exchange),
                    title: Text(l.openRates),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RatesScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
