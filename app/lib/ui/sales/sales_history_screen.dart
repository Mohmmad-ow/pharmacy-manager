import 'package:material_ui/material_ui.dart';

import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/sales/sale.dart';
import '../common/common.dart';
import '../printing/print_preview.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Sale history with reprint and returns (F03, F15).
class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  String _query = '';
  Stream<List<SaleRecord>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= context.services.sales.watchSales();
  }

  void _onQuery(String v) => setState(() {
    _query = v.trim();
    _stream = context.services.sales.watchSales(query: _query);
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            key: const Key('receipt-search'),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.receipt_long_outlined),
              hintText: l.searchReceipt,
            ),
            onChanged: _onQuery,
          ),
        ),
        Expanded(
          child: StreamBuilder<List<SaleRecord>>(
            stream: _stream,
            builder: (context, snap) {
              final items = snap.data ?? const <SaleRecord>[];
              if (snap.hasData && items.isEmpty) {
                return EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: _query.isEmpty ? l.salesEmpty : l.noResults,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (c, i) {
                  final tile = _SaleTile(sale: items[i]);
                  final day = receiptTime(
                    context.fmt,
                    items[i].at,
                  ).split(' · ').first;
                  if (i > 0 &&
                      receiptTime(
                            context.fmt,
                            items[i - 1].at,
                          ).split(' · ').first ==
                          day) {
                    return tile;
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 8),
                        child: Text(
                          day,
                          style: TextStyle(
                            color: PmTheme.of(context).tokens.text2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      tile,
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SaleTile extends StatelessWidget {
  const _SaleTile({required this.sale});

  final SaleRecord sale;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: Key('sale-${sale.receiptNo}'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SaleDetailScreen(saleId: sale.id),
          ),
        ),
        leading: const Icon(Icons.receipt_outlined),
        title: Row(
          children: [
            Text(
              f.code(sale.receiptNo),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 8),
            if (sale.status != 'completed')
              StatusBadge(statusText(l, sale.status), color: t.warning),
          ],
        ),
        subtitle: Text(
          [
            // The day is the heading above.
            receiptTime(f, sale.at).split(' · ').last,
            f.digits(l.itemsCount(sale.lineCount)),
            paymentText(l, sale.payment),
            ?sale.customerName,
          ].join(' · '),
        ),
        trailing: Text(
          f.money(sale.total),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
        ),
      ),
    );
  }
}

/// One sale: its lines, what was returned, reprint and return.
class SaleDetailScreen extends StatefulWidget {
  const SaleDetailScreen({super.key, required this.saleId});

  final String saleId;

  @override
  State<SaleDetailScreen> createState() => _SaleDetailScreenState();
}

class _SaleDetailScreenState extends State<SaleDetailScreen> {
  SaleDetail? _detail;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reload();
  }

  Future<void> _reload() async {
    final d = await context.services.sales.sale(widget.saleId);
    if (mounted) setState(() => _detail = d);
  }

  Future<void> _return(SaleDetail d) async {
    final l = context.l10n;
    final refund = await showDialog<Iqd>(
      context: context,
      builder: (_) => _ReturnDialog(detail: d),
    );
    if (refund == null || !mounted) return;
    context.toast(l.returnSaved(context.fmt.money(refund)));
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final d = _detail;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          d == null ? l.receipt : '${l.receipt} ${f.code(d.record.receiptNo)}',
        ),
        actions: [
          if (d != null)
            TextButton.icon(
              key: const Key('reprint'),
              onPressed: () => showReceipt(context, d.record.id),
              icon: const Icon(Icons.print_outlined),
              label: Text(l.reprint),
            ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: d == null || d.lines.every((x) => x.returnable == 0)
          ? null
          : FloatingActionButton.extended(
              key: const Key('return-items'),
              onPressed: () => _return(d),
              icon: const Icon(Icons.assignment_return_outlined),
              label: Text(l.returnItems),
            ),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ReadableWidth(
                  maxWidth: 760,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 32,
                        runSpacing: 12,
                        children: [
                          Kpi(label: l.total, value: f.money(d.record.total)),
                          Kpi(
                            label: l.payment,
                            value: paymentText(l, d.record.payment),
                          ),
                          if (d.record.status != 'completed')
                            Kpi(
                              label: l.saleStatus,
                              value: statusText(l, d.record.status),
                              color: t.warning,
                            ),
                          if (d.record.customerName != null)
                            Kpi(
                              label: l.customer,
                              value: d.record.customerName!,
                            ),
                          Kpi(
                            label: l.dateTime,
                            value: receiptTime(f, d.record.at),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ReadableWidth(
                  maxWidth: 760,
                  child: Card(
                    child: Column(
                      children: [
                        for (final x in d.lines)
                          ListTile(
                            title: Text(
                              '${medicineName(context, x.nameAr, x.nameEn)} '
                              '\u2066${x.strength}\u2069',
                            ),
                            subtitle: Text(
                              [
                                '${l.batchNo} ${f.code(x.batchNo)}',
                                if (x.returnedUnits > 0)
                                  f.digits(
                                    l.returnedOf(
                                      '${x.returnedUnits}',
                                      '${x.qty}',
                                    ),
                                  ),
                              ].join(' · '),
                              style: x.returnedUnits > 0
                                  ? TextStyle(color: t.warning)
                                  : null,
                            ),
                            trailing: Text(
                              '${f.number(x.qty)} '
                              '${unitLabel(l, x.unit.name)} × '
                              '${f.money(x.unitPrice)}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        if (!d.discount.isZero)
                          ListTile(
                            title: Text(l.discount),
                            trailing: Text(
                              '-${f.money(d.discount)}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ReturnDialog extends StatefulWidget {
  const _ReturnDialog({required this.detail});

  final SaleDetail detail;

  @override
  State<_ReturnDialog> createState() => _ReturnDialogState();
}

class _ReturnDialogState extends State<_ReturnDialog> {
  final _units = <String, int>{};
  final _note = TextEditingController();
  late bool _toAccount = widget.detail.customerId != null;
  bool _saving = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Iqd get _refund {
    final d = widget.detail;
    var sum = Iqd.zero;
    for (final x in d.lines) {
      final n = _units[x.id] ?? 0;
      if (n == 0) continue;
      sum += refundFor(
        unitPrice: x.unitPrice,
        units: n,
        saleSubtotal: d.subtotal,
        saleDiscount: d.discount,
      );
    }
    return sum;
  }

  Future<void> _save() async {
    final l = context.l10n;
    final s = context.services;
    if (_units.values.every((v) => v == 0)) {
      context.toast(l.nothingToReturn);
      return;
    }
    setState(() => _saving = true);
    try {
      final refund = await s.sales.returnLines(
        widget.detail.record.id,
        _units,
        toAccount: _toAccount,
        userId: s.userId,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      );
      if (mounted) Navigator.pop(context, refund);
    } catch (e) {
      if (mounted) {
        context.toast(l.errorGeneric('$e'));
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final d = widget.detail;
    return AlertDialog(
      title: Text(l.returnItems),
      content: SizedBox(
        width: 520,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final (i, x) in d.lines.indexed)
              if (x.returnable > 0)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${medicineName(context, x.nameAr, x.nameEn)} \u2066${x.strength}\u2069',
                  ),
                  subtitle: Text(
                    '${f.number(x.returnable)} ${unitLabel(l, x.unit.name)} · '
                    '${f.money(x.unitPrice)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('ret-minus-$i'),
                        onPressed: (_units[x.id] ?? 0) > 0
                            ? () => setState(
                                () => _units[x.id] = _units[x.id]! - 1,
                              )
                            : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        f.number(_units[x.id] ?? 0),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        key: Key('ret-plus-$i'),
                        onPressed: (_units[x.id] ?? 0) < x.returnable
                            ? () => setState(
                                () => _units[x.id] = (_units[x.id] ?? 0) + 1,
                              )
                            : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 8),
            if (d.customerId != null) ...[
              Text(l.refundTo),
              const SizedBox(height: 6),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(l.payCash)),
                  ButtonSegment(value: true, label: Text(l.refundAccount)),
                ],
                selected: {_toAccount},
                onSelectionChanged: (s) => setState(() => _toAccount = s.first),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l.returnNote),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text(l.refundAmount)),
                Text(
                  f.money(_refund),
                  key: const Key('refund-amount'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('confirm-return'),
          onPressed: _saving ? null : _save,
          child: Text(l.confirmReturn),
        ),
      ],
    );
  }
}
