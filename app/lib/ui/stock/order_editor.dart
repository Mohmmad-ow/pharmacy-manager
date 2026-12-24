import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/orders.dart';
import '../../domain/stock/quantity.dart';
import '../../domain/stock/reports.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import 'order_message.dart';

/// Writes one order: a new one, a template, or the reorder list of a supplier
/// to change. It can be sent, saved as a template, or both.
class OrderEditorScreen extends StatefulWidget {
  const OrderEditorScreen({super.key, this.initial, this.asTemplate = false});

  /// What to start from. With an ID it is a saved template.
  final OrderTemplate? initial;

  /// Opened to make a template, so its name is asked for at the top.
  final bool asTemplate;

  @override
  State<OrderEditorScreen> createState() => _OrderEditorScreenState();
}

class _Line {
  _Line(this.item, String qty)
    : unit = item.unit,
      qty = TextEditingController(text: qty);

  final OrderLine item;
  final TextEditingController qty;
  String unit;

  OrderLine get line => OrderLine(
    medicineId: item.medicineId,
    nameAr: item.nameAr,
    nameEn: item.nameEn,
    strength: item.strength,
    baseUnit: item.baseUnit,
    stock: item.stock,
    minStockBase: item.minStockBase,
    qty: parseWhole(qty.text) ?? 0,
    unit: unit,
  );
}

class _OrderEditorScreenState extends State<OrderEditorScreen> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late String? _supplierId = widget.initial?.supplierId;
  final _lines = <_Line>[];
  List<SupplierRef> _suppliers = const [];
  bool _started = false;
  bool _changed = false;

  bool get _isTemplate => widget.asTemplate || widget.initial?.id != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    for (final x in widget.initial?.lines ?? const <OrderLine>[]) {
      _lines.add(_newLine(x));
    }
    context.services.catalogue.suppliers().then((s) {
      if (mounted) setState(() => _suppliers = s);
    });
  }

  _Line _newLine(OrderLine x) => _Line(x, context.fmt.digits('${x.qty}'));

  @override
  void dispose() {
    _name.dispose();
    for (final x in _lines) {
      x.qty.dispose();
    }
    super.dispose();
  }

  Future<void> _addItems() async {
    final picked = await showDialog<List<OrderLine>>(
      context: context,
      builder: (_) => const _ItemsPicker(),
    );
    if (picked == null || picked.isEmpty || !mounted) return;
    setState(() {
      _changed = true;
      for (final p in picked) {
        final there = _lines.any(
          (x) => p.medicineId == null
              ? x.item.medicineId == null && x.item.nameEn == p.nameEn
              : x.item.medicineId == p.medicineId,
        );
        if (!there) _lines.add(_newLine(p));
      }
    });
  }

  void _remove(_Line x) {
    setState(() {
      _changed = true;
      _lines.remove(x);
    });
    // The field still shows until the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => x.qty.dispose());
  }

  /// The lines with a quantity, or null after saying what is missing.
  List<OrderLine>? _ready() {
    final lines = [
      for (final x in _lines)
        if (x.line.qty > 0) x.line,
    ];
    if (lines.isEmpty) {
      context.toast(context.l10n.orderNoLines);
      return null;
    }
    return lines;
  }

  Future<void> _send() async {
    final lines = _ready();
    if (lines == null) return;
    await showOrderMessage(
      context,
      supplierName: _suppliers
          .where((s) => s.id == _supplierId)
          .firstOrNull
          ?.name,
      lines: lines,
    );
  }

  Future<void> _save() async {
    final l = context.l10n;
    final lines = _ready();
    if (lines == null) return;
    var name = _name.text.trim();
    if (name.isEmpty) {
      if (_isTemplate) {
        context.toast(l.templateNameNeeded);
        return;
      }
      name =
          await showDialog<String>(
            context: context,
            builder: (_) => const _NameDialog(),
          ) ??
          '';
      if (name.isEmpty || !mounted) return;
    }
    try {
      await context.services.orders.save(
        OrderTemplate(
          id: widget.initial?.id,
          name: name,
          supplierId: _supplierId,
          lines: lines,
        ),
      );
    } catch (e) {
      if (mounted) context.toast(l.errorGeneric('$e'));
      return;
    }
    if (!mounted) return;
    context.toast(l.orderTemplateSaved);
    setState(() => _changed = false);
    // With the question about unsaved changes gone from the page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      message: l.deleteTemplateConfirm(widget.initial!.name),
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    await context.services.orders.delete(widget.initial!.id!);
    if (!mounted) return;
    setState(() => _changed = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _leave() async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      message: l.leaveOrderConfirm,
      confirmLabel: l.leave,
    );
    if (!ok || !mounted) return;
    setState(() => _changed = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.initial?.id != null
                ? widget.initial!.name
                : (widget.asTemplate ? l.addTemplate : l.newOrder),
          ),
          actions: [
            if (widget.initial?.id != null)
              IconButton(
                key: const Key('delete-template'),
                tooltip: l.delete,
                icon: const Icon(Icons.delete_outline),
                onPressed: _delete,
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ReadableWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          if (_isTemplate) ...[
                            TextField(
                              key: const Key('template-name'),
                              controller: _name,
                              decoration: InputDecoration(
                                labelText: l.templateName,
                              ),
                              onChanged: (_) => setState(() => _changed = true),
                            ),
                            const SizedBox(height: 12),
                          ],
                          DropdownButtonFormField<String?>(
                            // Rebuilt once the suppliers are read, so the
                            // chosen one shows.
                            key: ValueKey('supplier-${_suppliers.length}'),
                            initialValue:
                                _suppliers.any((s) => s.id == _supplierId)
                                ? _supplierId
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(labelText: l.supplier),
                            items: [
                              DropdownMenuItem(
                                value: null,
                                child: Text(l.noSupplier),
                              ),
                              for (final s in _suppliers)
                                DropdownMenuItem(
                                  value: s.id,
                                  child: Text(s.name),
                                ),
                            ],
                            onChanged: (v) => setState(() {
                              _supplierId = v;
                              _changed = true;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Text(
                        l.items,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      FilledButton.tonalIcon(
                        key: const Key('add-items'),
                        onPressed: _addItems,
                        icon: const Icon(Icons.playlist_add),
                        label: Text(l.addItems),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_lines.isEmpty)
                    EmptyState(
                      icon: Icons.playlist_add,
                      title: l.orderNoLines,
                      hint: l.orderEmptyHint,
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          8,
                          4,
                          8,
                        ),
                        child: Column(
                          children: [
                            for (final (i, x) in _lines.indexed)
                              _lineRow(context, i, x),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: t.surface,
            border: Border(top: BorderSide(color: t.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: OutlinedButton.icon(
                      key: const Key('save-template'),
                      onPressed: _save,
                      icon: const Icon(Icons.bookmark_border),
                      label: Text(
                        _isTemplate ? l.saveTemplateAction : l.saveAsTemplate,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: FilledButton.icon(
                      key: const Key('send-order'),
                      onPressed: _send,
                      icon: const Icon(Icons.send_outlined),
                      label: Text(l.sendOrder),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _lineRow(BuildContext context, int i, _Line x) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final item = x.item;
    return Padding(
      key: ObjectKey(x),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  orderLineName(context, item),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (item.medicineId != null)
                  Text(
                    '${l.inStock}: '
                    '${stockText(context, item.stock, item.baseUnit, null)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: item.isLow
                          ? (item.stock.base <= 0 ? t.danger : t.warning)
                          : t.text2,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 64,
            child: TextField(
              key: Key('order-qty-$i'),
              controller: x.qty,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(isDense: true),
              onChanged: (_) => setState(() => _changed = true),
            ),
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: x.unit,
            underline: const SizedBox.shrink(),
            items: [
              for (final u in UnitKind.values)
                DropdownMenuItem(
                  value: u.name,
                  child: Text(unitLabel(l, u.name)),
                ),
            ],
            onChanged: (v) => setState(() {
              x.unit = v!;
              _changed = true;
            }),
          ),
          IconButton(
            key: Key('order-remove-$i'),
            tooltip: l.removeLine,
            icon: const Icon(Icons.close),
            onPressed: () => _remove(x),
          ),
        ],
      ),
    );
  }
}

String orderLineName(BuildContext context, OrderLine x) {
  final name = medicineName(context, x.nameAr, x.nameEn);
  return x.strength.isEmpty ? name : '$name  \u2066${x.strength}\u2069';
}

class _NameDialog extends StatefulWidget {
  const _NameDialog();

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() {
    if (_c.text.trim().isNotEmpty) Navigator.pop(context, _c.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.templateName),
      content: TextField(
        key: const Key('template-name'),
        controller: _c,
        autofocus: true,
        onSubmitted: (_) => _ok(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _ok, child: Text(l.save)),
      ],
    );
  }
}

/// Ticks medicines from the list, those running out first. Whatever is typed
/// in the search box can also be added as it is.
class _ItemsPicker extends StatefulWidget {
  const _ItemsPicker();

  @override
  State<_ItemsPicker> createState() => _ItemsPickerState();
}

class _ItemsPickerState extends State<_ItemsPicker> {
  final _search = TextEditingController();
  final _picked = <OrderLine>[];
  String _q = '';
  Stream<List<MedicineSummary>>? _items;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _items ??= _query();
  }

  Stream<List<MedicineSummary>> _query() {
    final s = context.services;
    return s.catalogue.watchMedicines(query: _q, today: s.today).map((items) {
      int group(MedicineSummary m) => m.isOut ? 0 : (m.isLow ? 1 : 2);
      // Sorted by name already; keep that within each group.
      return [
        for (var g = 0; g < 3; g++)
          for (final m in items)
            if (group(m) == g) m,
      ];
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onQuery(String v) => setState(() {
    _q = v.trim();
    _items = _query();
  });

  void _toggle(MedicineSummary m) => setState(() {
    final had = _picked.length;
    _picked.removeWhere((x) => x.medicineId == m.id);
    if (_picked.length == had) _picked.add(orderLineFor(m));
  });

  void _addTyped() {
    if (_q.isEmpty) return;
    _picked.add(OrderLine.text(_q));
    _search.clear();
    _onQuery('');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    return AlertDialog(
      title: Text(l.addItems),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(
          children: [
            TextField(
              key: const Key('items-search'),
              controller: _search,
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l.itemsSearchHint,
              ),
              onChanged: _onQuery,
            ),
            if (_picked.isNotEmpty)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final x in _picked)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: InputChip(
                          label: Text(orderLineName(context, x)),
                          onDeleted: () => setState(() => _picked.remove(x)),
                        ),
                      ),
                  ],
                ),
              ),
            if (_q.isNotEmpty)
              ListTile(
                key: const Key('add-typed'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.edit_note, color: t.info),
                title: Text(l.addTyped(_q)),
                onTap: _addTyped,
              ),
            const SizedBox(height: 4),
            Expanded(
              child: StreamBuilder<List<MedicineSummary>>(
                stream: _items,
                builder: (context, snap) {
                  final items = snap.data ?? const <MedicineSummary>[];
                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final m = items[i];
                      return CheckboxListTile(
                        key: Key('item-${m.id}'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: _picked.any((x) => x.medicineId == m.id),
                        onChanged: (_) => _toggle(m),
                        title: Text(orderLineName(context, orderLineFor(m))),
                        subtitle: Text(
                          stockText(
                            context,
                            m.stock,
                            m.baseUnit,
                            m.largestUnit,
                          ),
                          style: TextStyle(
                            color: m.isOut
                                ? t.danger
                                : (m.isLow ? t.warning : t.text2),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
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
          key: const Key('items-done'),
          onPressed: _picked.isEmpty
              ? null
              : () => Navigator.pop(context, _picked),
          child: Text(context.fmt.digits(l.addSelected(_picked.length))),
        ),
      ],
    );
  }
}

/// An order line for [m] in its largest unit, with the suggested quantity.
OrderLine orderLineFor(MedicineSummary m) {
  final unit = m.largestUnit ?? const SaleUnit(name: 'unit', basePerUnit: 1);
  final qty = suggestOrder(
    stock: m.stock,
    minStockBase: m.minStockBase,
    orderUnit: unit,
  );
  return OrderLine(
    medicineId: m.id,
    nameAr: m.tradeNameAr,
    nameEn: m.tradeNameEn,
    strength: m.strength,
    baseUnit: m.baseUnit,
    stock: m.stock,
    minStockBase: m.minStockBase,
    qty: qty < 1 ? 1 : qty,
    unit: unit.name,
  );
}
