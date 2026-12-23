import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/money/money.dart';
import '../../domain/stock/reports.dart';
import '../common/common.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Expiry list (F07): batches with stock expiring within 30, 60 or 90 days,
/// and expired batches that can be written off.
class ExpiryScreen extends StatefulWidget {
  const ExpiryScreen({super.key, this.initialWindow = ExpiryWindow.days30});

  final ExpiryWindow initialWindow;

  @override
  State<ExpiryScreen> createState() => _ExpiryScreenState();
}

class _ExpiryScreenState extends State<ExpiryScreen> {
  late ExpiryWindow _window = widget.initialWindow;
  Future<List<ExpiryItem>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _load();
  }

  Future<List<ExpiryItem>> _load() =>
      context.services.reports.expiring(_window, today: context.services.today);

  void _select(ExpiryWindow w) => setState(() {
    _window = w;
    _future = _load();
  });

  String _label(ExpiryWindow w) {
    final l = context.l10n;
    return context.fmt.digits(switch (w) {
      ExpiryWindow.days30 => l.tab30,
      ExpiryWindow.days60 => l.tab60,
      ExpiryWindow.days90 => l.tab90,
      ExpiryWindow.expired => l.tabExpired,
    });
  }

  Future<void> _writeOff(ExpiryItem e) async {
    final l = context.l10n;
    final s = context.services;
    final ok = await confirm(
      context,
      message: l.writeOffConfirm(
        stockText(context, e.stock, e.baseUnit, null),
        '${medicineName(context, e.medicineNameAr, e.medicineNameEn)} \u2066${e.strength}\u2069',
        e.batchNo,
      ),
      confirmLabel: l.writeOff,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await s.reports.writeOff(e.batchId, userId: s.userId);
    if (!mounted) return;
    context.toast(l.writtenOff);
    setState(() {
      _future = _load();
    });
  }

  Future<void> _share(List<ExpiryItem> items) async {
    final l = context.l10n;
    final f = context.fmt;
    final b = StringBuffer(l.expiryShareTitle(_label(_window)))..writeln();
    for (final e in items) {
      b.writeln(
        '• ${medicineName(context, e.medicineNameAr, e.medicineNameEn)} \u2066${e.strength}\u2069 — '
        '${l.batchNo} ${context.fmt.code(e.batchNo)} — ${f.date(e.expiry)} — '
        '${stockText(context, e.stock, e.baseUnit, null)}'
        '${e.supplierName == null ? '' : ' — ${e.supplierName}'}',
      );
    }
    await SharePlus.instance.share(ShareParams(text: b.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final pm = PmTheme.of(context);
    final today = context.services.today;
    return Scaffold(
      body: FutureBuilder<List<ExpiryItem>>(
        future: _future,
        builder: (context, snap) {
          final items = snap.data ?? const <ExpiryItem>[];
          final atRisk = Iqd.sum(items.map((e) => e.costAtRisk));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<ExpiryWindow>(
                    // The tick would wrap the label on a phone.
                    showSelectedIcon: false,
                    segments: [
                      for (final w in ExpiryWindow.values)
                        ButtonSegment(value: w, label: Text(_label(w))),
                    ],
                    selected: {_window},
                    onSelectionChanged: (s) => _select(s.first),
                  ),
                  if (items.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => _share(items),
                      icon: const Icon(Icons.share_outlined),
                      label: Text(l.share),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (snap.hasError)
                Text(l.errorGeneric('${snap.error}'))
              else if (!snap.hasData)
                const Center(child: CircularProgressIndicator())
              else if (items.isEmpty)
                EmptyState(
                  icon: Icons.event_available_outlined,
                  title: l.noExpiring,
                )
              else ...[
                ReadableWidth(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 40,
                        runSpacing: 12,
                        children: [
                          Kpi(
                            label: l.batchesCount,
                            value: f.number(items.length),
                          ),
                          Kpi(
                            label: l.costAtRisk,
                            value: f.money(atRisk),
                            color: pm.tokens.danger,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (final e in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ReadableWidth(
                      child: Card(
                        child: ListTile(
                          title: Text(
                            '${medicineName(context, e.medicineNameAr, e.medicineNameEn)}  \u2066${e.strength}\u2069',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${l.batchNo} ${context.fmt.code(e.batchNo)} · ${f.date(e.expiry)} · ${e.supplierName ?? l.noSupplier}',
                          ),
                          trailing: Wrap(
                            spacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    stockText(
                                      context,
                                      e.stock,
                                      e.baseUnit,
                                      null,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    expiryText(context, e.expiry, today),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: expiryColor(
                                        context,
                                        e.expiry,
                                        today,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_window == ExpiryWindow.expired)
                                FilledButton.tonal(
                                  onPressed: () => _writeOff(e),
                                  child: Text(l.writeOff),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
