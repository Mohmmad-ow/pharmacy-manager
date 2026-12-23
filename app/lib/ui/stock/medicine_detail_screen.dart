import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/quantity.dart';
import '../common/common.dart';
import '../labels/label_screen.dart';
import '../purchasing/receive_screen.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import 'medicine_form_screen.dart';

/// One medicine: overview, batches with stock and expiry, and sale units.
class MedicineDetailScreen extends StatefulWidget {
  const MedicineDetailScreen({super.key, required this.medicineId});

  final String medicineId;

  @override
  State<MedicineDetailScreen> createState() => _MedicineDetailScreenState();
}

class _MedicineDetailScreenState extends State<MedicineDetailScreen> {
  late Future<_Detail?> _future;
  bool _showFinished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = _load();
  }

  Future<_Detail?> _load() async {
    final c = context.services.catalogue;
    final m = await c.medicine(widget.medicineId);
    if (m == null) return null;
    return _Detail(
      medicine: m,
      units: await c.units(widget.medicineId),
      batches: await c.batches(widget.medicineId),
    );
  }

  void _reload() => setState(() {
    _future = _load();
  });

  Future<void> _edit(MedicineDraft m) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => MedicineFormScreen(existing: m)),
    );
    if (mounted) _reload();
  }

  Future<void> _receive() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReceiveScreen(initialMedicineId: widget.medicineId),
      ),
    );
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return FutureBuilder<_Detail?>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l.errorGeneric('${snap.error}'))),
          );
        }
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        final d = snap.data;
        if (d == null) return Scaffold(appBar: AppBar());
        final m = d.medicine;
        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                '${medicineName(context, m.tradeNameAr, m.tradeNameEn)}  \u2066${m.strength}\u2069',
              ),
              actions: [
                IconButton(
                  key: const Key('open-label'),
                  tooltip: l.instructionLabel,
                  icon: const Icon(Icons.label_outline),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LabelScreen(
                        medicineId: widget.medicineId,
                        medicine: labelMedicineName(
                          context,
                          m.tradeNameAr,
                          m.tradeNameEn,
                          m.strength,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l.editMedicine,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(m),
                ),
              ],
              bottom: TabBar(
                tabs: [
                  Tab(text: l.tabOverview),
                  Tab(text: l.tabBatches),
                  Tab(text: l.tabUnits),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: _receive,
              icon: const Icon(Icons.local_shipping_outlined),
              label: Text(l.navReceive),
            ),
            body: TabBarView(
              children: [
                _Overview(d),
                _Batches(
                  d,
                  showFinished: _showFinished,
                  onShowFinished: (v) => setState(() => _showFinished = v),
                ),
                _Units(d),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Detail {
  _Detail({required this.medicine, required this.units, required this.batches});

  final MedicineDraft medicine;
  final List<StoredUnit> units;
  final List<BatchSummary> batches;

  Quantity get stock => Quantity(
    batches.fold(0, (a, b) => a + (b.stock.base > 0 ? b.stock.base : 0)),
  );
  SaleUnit? get bigUnit {
    if (units.isEmpty || units.first.draft.basePerUnit <= 1) return null;
    return units.first.draft.saleUnit;
  }

  DateTime? get nearestExpiry {
    final live = batches.where((b) => b.stock.base > 0);
    return live.isEmpty ? null : live.first.expiry;
  }
}

class _Overview extends StatelessWidget {
  const _Overview(this.d);

  final _Detail d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final pm = PmTheme.of(context);
    final m = d.medicine;
    final today = context.services.today;
    final nearest = d.nearestExpiry;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(label, style: TextStyle(color: pm.tokens.text2)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ReadableWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 40,
                    runSpacing: 16,
                    children: [
                      Kpi(
                        label: l.inStock,
                        value: stockText(
                          context,
                          d.stock,
                          m.baseUnit,
                          d.bigUnit,
                        ),
                        color: d.stock.isZero ? pm.tokens.danger : null,
                      ),
                      Kpi(
                        label: l.nearestExpiry,
                        value: nearest == null ? '—' : f.date(nearest),
                        color: nearest == null
                            ? null
                            : expiryColor(context, nearest, today),
                      ),
                      Kpi(
                        label: l.price,
                        value: l.pricePerBase(f.money(m.priceIqd), m.baseUnit),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      row(l.tradeNameAr, m.tradeNameAr),
                      row(l.tradeNameEn, m.tradeNameEn),
                      row(l.scientificName, m.scientificName),
                      row(l.strength, '\u2066${m.strength}\u2069'),
                      row(l.dosageForm, m.form),
                      row(l.category, m.category ?? '—'),
                      row(l.barcode, m.barcode ?? '—'),
                      row(l.minStock, f.number(m.minStockBase)),
                      if (m.officialPriceIqd != null)
                        row(l.officialPrice, f.money(m.officialPriceIqd!)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Batches extends StatelessWidget {
  const _Batches(
    this.d, {
    required this.showFinished,
    required this.onShowFinished,
  });

  final _Detail d;
  final bool showFinished;
  final ValueChanged<bool> onShowFinished;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final pm = PmTheme.of(context);
    final today = context.services.today;
    final hasFinished = d.batches.any((b) => b.stock.base <= 0);
    final shown = showFinished
        ? d.batches
        : d.batches.where((b) => b.stock.base > 0).toList();
    if (d.batches.isEmpty) {
      return EmptyState(icon: Icons.inventory_2_outlined, title: l.noBatches);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        if (hasFinished)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.showFinished),
            value: showFinished,
            onChanged: onShowFinished,
          ),
        ReadableWidth(
          child: Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: [
                  DataColumn(label: Text(l.batchNo)),
                  DataColumn(label: Text(l.expiry)),
                  DataColumn(label: Text(l.quantity), numeric: true),
                  DataColumn(label: Text(l.costPerBase), numeric: true),
                  DataColumn(label: Text(l.supplier)),
                ],
                rows: [
                  for (final b in shown)
                    DataRow(
                      cells: [
                        DataCell(Text(f.code(b.batchNo))),
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.date(b.expiry)),
                              Text(
                                expiryText(context, b.expiry, today),
                                style: TextStyle(
                                  fontSize: 12,
                                  color:
                                      expiryColor(context, b.expiry, today) ??
                                      pm.tokens.text3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Text(
                            stockText(
                              context,
                              b.stock,
                              d.medicine.baseUnit,
                              d.bigUnit,
                            ),
                          ),
                        ),
                        DataCell(Text(f.money(b.costPerBase))),
                        DataCell(Text(b.supplierName ?? '—')),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Units extends StatelessWidget {
  const _Units(this.d);

  final _Detail d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final pm = PmTheme.of(context);
    final m = d.medicine;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final u in d.units)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ReadableWidth(
              maxWidth: 640,
              child: Card(
                child: ListTile(
                  leading: Icon(switch (u.draft.kind) {
                    UnitKind.box => Icons.inventory_2_outlined,
                    UnitKind.strip => Icons.view_week_outlined,
                    UnitKind.unit => Icons.circle_outlined,
                  }, color: Theme.of(context).colorScheme.primary),
                  title: Text(unitLabel(l, u.draft.kind.name)),
                  subtitle: Text(
                    l.stockPlain(f.number(u.draft.basePerUnit), m.baseUnit),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        f.money(
                          u.draft.priceIqd ?? m.priceIqd * u.draft.basePerUnit,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (u.draft.isDefaultSale)
                        StatusBadge(
                          l.defaultSale,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      else
                        Text('', style: TextStyle(color: pm.tokens.text3)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
