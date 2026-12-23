import 'package:material_ui/material_ui.dart';

import '../../domain/accounts/accounts.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/close/day_close.dart';
import '../../domain/money/money.dart';
import '../../domain/stock/movement.dart';
import '../../domain/stock/reports.dart';
import '../common/common.dart';
import '../services_scope.dart';
import '../stock/stock_list_screen.dart';
import '../gate/security_card.dart';
import '../theme/app_theme.dart';

/// Pages the Today screen leads to.
enum TodayLink {
  sell,
  sales,
  receive,
  expiring,
  expired,
  reorder,
  customers,
  close,
}

/// The day at a glance: sales, expected cash, what needs attention.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.onOpen});

  final ValueChanged<TodayLink> onOpen;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Stream<DaySummary>? _summary;
  Stream<int>? _needs;
  Stream<List<PartySummary>>? _customers;
  bool? _closed;

  /// Medicines to reorder and batches at risk; null until read.
  ({int reorder, int expiring, int expired})? _stock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_summary != null) return;
    final s = context.services;
    _summary = s.closes.watchSummary(s.today);
    _needs = s.catalogue.watchNeedsDetailsCount();
    _customers = s.accounts.watchParties(PartyType.customer);
    s.closes.closeOf(s.today).then((c) {
      if (mounted) setState(() => _closed = c != null);
    });
    _loadStock();
  }

  Future<void> _loadStock() async {
    final s = context.services;
    final reorder = await s.reports.reorder();
    final expiring = await s.reports.expiring(
      ExpiryWindow.days30,
      today: s.today,
    );
    final expired = await s.reports.expiring(
      ExpiryWindow.expired,
      today: s.today,
    );
    if (!mounted) return;
    setState(
      () => _stock = (
        reorder: reorder.length,
        expiring: expiring.length,
        expired: expired.length,
      ),
    );
  }

  void _openNeedsDetails() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (c) => Scaffold(
        appBar: AppBar(title: Text(c.l10n.needsDetails)),
        body: const StockListScreen(initialFilter: StockFilter.needsDetails),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _backupReminder(context),
      ReadableWidth(
        maxWidth: 1100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _actions(context),
            const SizedBox(height: 16),
            _numbers(context),
            const SizedBox(height: 16),
            _attention(context),
          ],
        ),
      ),
    ],
  );

  Widget _backupReminder(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final s = context.services;
    if (s.backups == null || !s.user.isOwner) return const SizedBox.shrink();
    return FutureBuilder<bool>(
      future: s.backups!.list().then(
        (b) => backupReminderDue(
          s.settings.read,
          DateTime.now().toUtc(),
          b.isNotEmpty,
        ),
      ),
      builder: (context, snap) => snap.data != true
          ? const SizedBox.shrink()
          : Card(
              key: const Key('backup-reminder'),
              margin: const EdgeInsets.only(bottom: 16),
              color: t.warning.withValues(alpha: .12),
              child: ListTile(
                leading: Icon(Icons.save_alt, color: t.warning),
                title: Text(l.backupReminder),
                trailing: FilledButton.tonal(
                  onPressed: () async {
                    if (await saveBackupCopy(context) && context.mounted) {
                      context.toast(l.backupCopySaved);
                    }
                  },
                  child: Text(l.saveBackupCopy),
                ),
              ),
            ),
    );
  }

  Widget _actions(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          key: const Key('today-sell'),
          onPressed: () => widget.onOpen(TodayLink.sell),
          icon: const Icon(Icons.point_of_sale_outlined),
          label: Text(l.startSale),
        ),
        OutlinedButton.icon(
          key: const Key('today-receive'),
          onPressed: () => widget.onOpen(TodayLink.receive),
          icon: const Icon(Icons.local_shipping_outlined),
          label: Text(l.navReceive),
        ),
      ],
    );
  }

  Widget _numbers(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    return StreamBuilder<DaySummary>(
      stream: _summary,
      builder: (context, snap) => StreamBuilder<List<PartySummary>>(
        stream: _customers,
        builder: (context, parties) {
          final d = snap.data;
          final owed = Iqd.sum(
            (parties.data ?? const <PartySummary>[])
                .where((p) => p.balance.value > 0)
                .map((p) => p.balance),
          );
          final tiles = [
            _tile(
              link: TodayLink.sales,
              Kpi(
                key: const Key('today-sales'),
                label: d == null
                    ? l.todaySales
                    : '${l.todaySales} · ${f.digits(l.salesCount(d.saleCount))}',
                value: f.money(d?.netSales ?? Iqd.zero),
              ),
            ),
            _tile(
              link: TodayLink.close,
              Kpi(
                label: l.expectedCash,
                value: f.money(d?.expectedCash ?? Iqd.zero),
              ),
            ),
            if (context.services.user.canSeeProfit && d != null)
              _tile(
                link: TodayLink.close,
                Kpi(
                  label: l.netProfit,
                  value: f.money(d.netProfit),
                  color: d.netProfit.isNegative ? t.danger : t.success,
                ),
              ),
            _tile(
              link: TodayLink.customers,
              Kpi(label: l.customersOwe, value: f.money(owed)),
            ),
          ];
          return LayoutBuilder(
            builder: (context, box) {
              // One column on a phone with large text, else two; one row on a
              // wide screen.
              final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
              final columns = (box.maxWidth / (165 * scale)).floor().clamp(
                1,
                box.maxWidth >= 800 ? tiles.length : 2,
              );
              final width = (box.maxWidth - 12 * (columns - 1)) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final x in tiles)
                    SizedBox(width: width.floorToDouble(), child: x),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _tile(Widget child, {required TodayLink link}) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => widget.onOpen(link),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );

  /// Only what has something to do; each row opens its page.
  Widget _attention(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final stock = _stock;
    return StreamBuilder<int>(
      stream: _needs,
      builder: (context, snap) {
        final needs = snap.data ?? 0;
        Widget row(
          IconData icon,
          Color color,
          String text,
          VoidCallback onTap, {
          Key? key,
        }) => ListTile(
          key: key,
          leading: Icon(icon, color: color),
          title: Text(text),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        );
        final rows = [
          if (stock != null && stock.expired > 0)
            row(
              Icons.event_busy_outlined,
              t.danger,
              f.digits(l.attentionExpired(stock.expired)),
              () => widget.onOpen(TodayLink.expired),
              key: const Key('today-expired'),
            ),
          if (stock != null && stock.expiring > 0)
            row(
              Icons.hourglass_bottom,
              t.warning,
              f.digits(l.attentionExpiring(stock.expiring)),
              () => widget.onOpen(TodayLink.expiring),
              key: const Key('today-expiring'),
            ),
          if (stock != null && stock.reorder > 0)
            row(
              Icons.playlist_add_check_outlined,
              t.warning,
              f.digits(l.attentionReorder(stock.reorder)),
              () => widget.onOpen(TodayLink.reorder),
              key: const Key('today-reorder'),
            ),
          if (needs > 0)
            row(
              Icons.edit_note,
              t.info,
              f.digits(l.needsDetailsCount(needs)),
              _openNeedsDetails,
              key: const Key('today-needs-details'),
            ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.needsAttention,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  if (stock != null && rows.isEmpty)
                    ListTile(
                      leading: Icon(
                        Icons.check_circle_outline,
                        color: t.success,
                      ),
                      title: Text(l.allGood),
                    ),
                  ...rows,
                  row(
                    _closed == true ? Icons.lock : Icons.lock_open,
                    _closed == true ? t.success : t.text2,
                    _closed == true ? l.dayClosed : l.dayOpen,
                    () => widget.onOpen(TodayLink.close),
                    key: const Key('today-close'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
