import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/stock/reports.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Reorder list (F08): items below minimum, grouped by the supplier they last
/// came from, with an editable order to send by WhatsApp.
class ReorderScreen extends StatefulWidget {
  const ReorderScreen({super.key});

  @override
  State<ReorderScreen> createState() => _ReorderScreenState();
}

class _ReorderScreenState extends State<ReorderScreen> {
  Future<List<ReorderItem>>? _future;
  final Map<String, TextEditingController> _qty = {};
  String _pharmacy = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_future != null) return;
    _future = context.services.reports.reorder();
    context.services.pharmacyName().then((n) {
      if (mounted) setState(() => _pharmacy = n ?? '');
    });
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

  String _message(String? supplier, List<ReorderItem> items) {
    final l = context.l10n;
    return reorderMessage(
      pharmacyName: _pharmacy.isEmpty ? l.pharmacyNameDefault : _pharmacy,
      supplierName: supplier,
      arabic: context.isArabic,
      lines: [
        for (final r in items)
          if ((parseWhole(_controller(r).text) ?? 0) > 0)
            (
              name: r.nameEn.isNotEmpty ? r.nameEn : r.nameAr,
              strength: r.strength,
              qty: parseWhole(_controller(r).text)!,
              unit: unitLabel(l, r.orderUnit.name),
            ),
      ],
    );
  }

  Future<void> _send(String? supplier, List<ReorderItem> items) async {
    final l = context.l10n;
    final text = _message(supplier, items);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.orderMessage),
        content: SizedBox(width: 440, child: SelectableText(text)),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (c.mounted) Navigator.pop(c);
              if (mounted) context.toast(l.copied);
            },
            child: Text(l.copy),
          ),
          FilledButton.icon(
            onPressed: () async {
              Navigator.pop(c);
              // The share sheet offers WhatsApp on phones and tablets.
              await SharePlus.instance.share(ShareParams(text: text));
            },
            icon: const Icon(Icons.share_outlined),
            label: Text(l.sendOrder),
          ),
        ],
      ),
    );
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
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.check_circle_outline,
              title: l.noReorder,
            );
          }
          final groups = <String?, List<ReorderItem>>{};
          for (final r in items) {
            groups.putIfAbsent(r.supplierId, () => []).add(r);
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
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
                                FilledButton.icon(
                                  onPressed: () => _send(
                                    entry.value.first.supplierName,
                                    entry.value,
                                  ),
                                  icon: const Icon(Icons.send_outlined),
                                  label: Text(l.sendOrder),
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
}
