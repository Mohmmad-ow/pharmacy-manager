import 'package:material_ui/material_ui.dart';

import '../../domain/accounts/accounts.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/close/day_close.dart';
import '../../domain/money/money.dart';
import '../../domain/stock/movement.dart';
import '../common/common.dart';
import '../services_scope.dart';
import '../stock/stock_list_screen.dart';
import '../theme/app_theme.dart';

/// The day at a glance: sales, expected cash, what needs attention.
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, this.onOpenClose});

  /// Switches the shell to the close screen.
  final VoidCallback? onOpenClose;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Stream<DaySummary>? _summary;
  Stream<int>? _needs;
  Stream<List<PartySummary>>? _customers;
  bool? _closed;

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
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    Widget tile(Widget child, {VoidCallback? onTap, Key? key}) => SizedBox(
      width: 280,
      child: Card(
        child: InkWell(
          key: key,
          onTap: onTap,
          borderRadius: BorderRadius.circular(PmTheme.of(context).rMd),
          child: Padding(padding: const EdgeInsets.all(16), child: child),
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        StreamBuilder<DaySummary>(
          stream: _summary,
          builder: (context, snap) {
            final d = snap.data;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                tile(
                  Kpi(
                    key: const Key('today-sales'),
                    label: d == null
                        ? l.todaySales
                        : '${l.todaySales} · ${f.digits(l.salesCount(d.saleCount))}',
                    value: f.money(d?.netSales ?? Iqd.zero),
                  ),
                ),
                tile(
                  Kpi(
                    label: l.expectedCash,
                    value: f.money(d?.expectedCash ?? Iqd.zero),
                  ),
                ),
                if (context.services.user.canSeeProfit && d != null)
                  tile(
                    Kpi(
                      label: l.netProfit,
                      value: f.money(d.netProfit),
                      color: d.netProfit.isNegative ? t.danger : t.success,
                    ),
                  ),
                tile(
                  key: const Key('today-close'),
                  onTap: widget.onOpenClose,
                  Row(
                    children: [
                      Icon(
                        _closed == true ? Icons.lock : Icons.lock_open,
                        color: _closed == true ? t.success : t.warning,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _closed == true ? l.dayClosed : l.dayOpen,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            StreamBuilder<int>(
              stream: _needs,
              builder: (context, snap) {
                final n = snap.data ?? 0;
                return tile(
                  key: const Key('today-needs-details'),
                  onTap: _openNeedsDetails,
                  Row(
                    children: [
                      Icon(Icons.edit_note, color: n > 0 ? t.info : t.text3),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          n > 0
                              ? f.digits(l.needsDetailsCount(n))
                              : l.noNeedsDetails,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                );
              },
            ),
            StreamBuilder<List<PartySummary>>(
              stream: _customers,
              builder: (context, snap) {
                final owed = Iqd.sum(
                  (snap.data ?? const <PartySummary>[])
                      .where((p) => p.balance.value > 0)
                      .map((p) => p.balance),
                );
                return tile(Kpi(label: l.customersOwe, value: f.money(owed)));
              },
            ),
          ],
        ),
      ],
    );
  }
}
