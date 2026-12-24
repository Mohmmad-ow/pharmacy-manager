import 'package:material_ui/material_ui.dart';

import '../../domain/stock/orders.dart';
import '../../domain/stock/reports.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import 'order_editor.dart';
import 'order_message.dart';

/// Reorder list (F08): items below minimum, grouped by the supplier they last
/// came from, the closest to running out first, with an editable order to send
/// by WhatsApp. Order templates are at the top.
class ReorderScreen extends StatefulWidget {
  const ReorderScreen({super.key});

  @override
  State<ReorderScreen> createState() => _ReorderScreenState();
}

class _ReorderScreenState extends State<ReorderScreen> {
  Future<List<ReorderItem>>? _future;
  final Map<String, TextEditingController> _qty = {};
  List<OrderTemplate> _templates = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future != null) return;
    _future = context.services.reports.reorder();
    _loadTemplates();
  }

  @override
  void dispose() {
    for (final c in _qty.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(ReorderItem r) => _qty.putIfAbsent(
    r.medicineId,
    () =>
        TextEditingController(text: context.fmt.digits('${r.suggestedUnits}')),
  );

  OrderLine _line(ReorderItem r) => OrderLine(
    medicineId: r.medicineId,
    nameAr: r.nameAr,
    nameEn: r.nameEn,
    strength: r.strength,
    baseUnit: r.baseUnit,
    stock: r.stock,
    minStockBase: r.minStockBase,
    qty: parseWhole(_controller(r).text) ?? 0,
    unit: r.orderUnit.name,
  );

  Future<void> _open({OrderTemplate? initial, bool asTemplate = false}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OrderEditorScreen(initial: initial, asTemplate: asTemplate),
      ),
    );
    if (mounted) await _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final t = await context.services.orders.templates();
    if (mounted) setState(() => _templates = t);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final pm = PmTheme.of(context);
    return Scaffold(
      body: FutureBuilder<List<ReorderItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(l.errorGeneric('${snap.error}')));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          final groups = <String?, List<ReorderItem>>{};
          for (final r in items) {
            groups.putIfAbsent(r.supplierId, () => []).add(r);
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _templatesSection(context),
              const SizedBox(height: 20),
              if (items.isEmpty)
                EmptyState(icon: Icons.check_circle_outline, title: l.noReorder)
              else
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(l.runningLow, style: _heading(context)),
                ),
              for (final entry in groups.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ReadableWidth(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.local_shipping_outlined,
                                      color: pm.tokens.text2,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        entry.value.first.supplierName ??
                                            l.noSupplier,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      key: Key('customize-${entry.key}'),
                                      onPressed: () => _open(
                                        initial: OrderTemplate(
                                          name: '',
                                          supplierId: entry.key,
                                          lines: entry.value
                                              .map(_line)
                                              .toList(),
                                        ),
                                      ),
                                      icon: const Icon(Icons.tune),
                                      label: Text(l.customizeOrder),
                                    ),

                                    FilledButton.icon(
                                      onPressed: () => showOrderMessage(
                                        context,
                                        supplierName:
                                            entry.value.first.supplierName,
                                        lines: entry.value.map(_line).toList(),
                                      ),
                                      icon: const Icon(Icons.send_outlined),
                                      label: Text(l.sendOrder),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            for (final r in entry.value)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${medicineName(context, r.nameAr, r.nameEn)}  \u2066${r.strength}\u2069',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            l.stockOfMin(
                                              stockText(
                                                context,
                                                r.stock,
                                                r.baseUnit,
                                                null,
                                              ),
                                              f.number(r.minStockBase),
                                            ),
                                            style: TextStyle(
                                              color: r.stock.base <= 0
                                                  ? pm.tokens.danger
                                                  : pm.tokens.warning,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(
                                      width: 90,
                                      child: TextField(
                                        controller: _controller(r),
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.center,
                                        decoration: InputDecoration(
                                          labelText: l.orderQty,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 56,
                                      child: Text(
                                        unitLabel(l, r.orderUnit.name),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  TextStyle? _heading(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700);

  Widget _templatesSection(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    return ReadableWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(l.orderTemplates, style: _heading(context)),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('add-template'),
                    onPressed: () => _open(asTemplate: true),
                    icon: const Icon(Icons.bookmark_add_outlined),
                    label: Text(l.addTemplate),
                  ),
                  FilledButton.icon(
                    key: const Key('new-order'),
                    onPressed: _open,
                    icon: const Icon(Icons.edit_note),
                    label: Text(l.newOrder),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_templates.isEmpty)
            Text(l.orderTemplatesHint, style: TextStyle(color: t.text2))
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final x in _templates)
                    ListTile(
                      key: Key('template-${x.id}'),
                      leading: Icon(Icons.bookmark_outline, color: t.text2),
                      title: Text(x.name),
                      subtitle: Text(
                        [
                          ?x.supplierName,
                          f.digits(l.itemsCount(x.lines.length)),
                        ].join(' · '),
                        style: TextStyle(color: t.text2),
                      ),
                      trailing: x.lines.any((y) => y.isLow)
                          ? StatusBadge(
                              f.digits(
                                l.lowInTemplate(
                                  x.lines.where((y) => y.isLow).length,
                                ),
                              ),
                              color: t.warning,
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: () => _open(initial: x),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
