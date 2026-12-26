import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../../domain/money/money.dart';
import '../../domain/purchasing/purchase.dart';
import '../../domain/repositories.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../library/add_from_library.dart';
import '../scan/code_scanner.dart';
import '../services_scope.dart';
import '../stock/quick_add.dart';
import '../theme/app_theme.dart';

/// Receive a supplier invoice (F06): each line creates or tops up a batch.
class ReceiveScreen extends StatefulWidget {
  const ReceiveScreen({
    super.key,
    this.initialMedicineId,
    this.embedded = false,
  });

  /// Adds a first line for this medicine.
  final String? initialMedicineId;

  /// True when shown inside the navigation shell instead of as its own page.
  final bool embedded;

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _Line {
  _Line();

  MedicineSummary? medicine;
  List<StoredUnit> units = const [];
  String? unitId;
  final qty = TextEditingController();
  final bonus = TextEditingController();
  final cost = TextEditingController();
  final batch = TextEditingController();
  DateTime? expiry;

  StoredUnit? get unit {
    for (final u in units) {
      if (u.id == unitId) return u;
    }
    return null;
  }

  void dispose() {
    for (final c in [qty, bonus, cost, batch]) {
      c.dispose();
    }
  }
}

class _ReceiveScreenState extends State<ReceiveScreen> {
  List<SupplierRef> _suppliers = const [];
  SupplierRef? _supplier;
  final _invoiceNo = TextEditingController();
  late DateTime _date;
  Currency _currency = Currency.iqd;
  final _rate = TextEditingController();
  final List<_Line> _lines = [];
  List<String> _problems = const [];
  bool _saving = false;
  bool _started = false;
  bool? _active;
  final _scroll = ScrollController();

  bool get _untouched =>
      _invoiceNo.text.isEmpty && _lines.every((x) => x.medicine == null);
  final _scan = TextEditingController();
  final _scanFocus = FocusNode();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The page stays alive behind the others, so what can change there is
    // read again when it comes back.
    final active = TickerMode.valuesOf(context).enabled;
    final back = _active == false && active;
    _active = active;
    if (back) {
      _loadSuppliers();
      if (_untouched) _date = context.services.today;
    }
    if (_started) return;
    _started = true;
    _date = context.services.today;
    _loadSuppliers();
    _lines.add(_Line());
    if (widget.initialMedicineId != null) _preselect(widget.initialMedicineId!);
  }

  Future<void> _loadSuppliers() async {
    final s = await context.services.catalogue.suppliers();
    if (!mounted) return;
    setState(() {
      _suppliers = s;
      // Same supplier, possibly renamed on another page.
      _supplier = s.where((x) => x.id == _supplier?.id).firstOrNull;
    });
  }

  Future<void> _preselect(String id) async {
    final found = await context.services.catalogue.medicinesById([id]);
    final m = found.firstOrNull;
    if (m != null && mounted) await _setMedicine(_lines.first, m);
  }

  @override
  void dispose() {
    _invoiceNo.dispose();
    _rate.dispose();
    _scan.dispose();
    _scroll.dispose();
    _scanFocus.dispose();
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _setMedicine(_Line line, MedicineSummary m) async {
    final units = await context.services.catalogue.units(m.id);
    if (!mounted) return;
    setState(() {
      line.medicine = m;
      line.units = units;
      line.unitId = units.isEmpty ? null : units.first.id; // largest unit
    });
  }

  /// A scanned pack: a GS1 DataMatrix fills medicine, batch and expiry
  /// (F26, D20); a plain barcode fills the medicine. An unknown code offers
  /// to add or link the medicine (F25).
  Future<void> _onScan(String raw) async {
    final code = raw.trim();
    if (code.isEmpty) return;
    final s = context.services;
    final l = context.l10n;
    final gs1 = parseGs1(code);
    final lookup = gs1?.gtin ?? code;
    var m = await s.catalogue.findByCode(lookup, today: s.today);
    if (!mounted) return;
    m ??= await resolveUnknownCode(context, lookup);
    if (m == null || !mounted) return;
    // Fill the last empty line, else add one.
    var line = _lines.where((x) => x.medicine == null).lastOrNull;
    if (line == null) {
      line = _Line();
      setState(() => _lines.add(line!));
    }
    await _setMedicine(line, m);
    if (!mounted) return;
    setState(() {
      if (gs1?.batch != null) line!.batch.text = gs1!.batch!;
      if (gs1?.expiry != null) line!.expiry = gs1!.expiry;
      _scan.clear();
    });
    if (gs1 != null && (gs1.batch != null || gs1.expiry != null)) {
      context.toast(l.scanFilled);
    }
    _scanFocus.requestFocus();
  }

  Future<void> _onCamera(String code) async {
    await _onScan(code);
    // The scan field is focused for a USB scanner's next code; after the
    // camera that would only open the keyboard.
    if (mounted) _scanFocus.unfocus();
  }

  Future<void> _addSupplier() async {
    final entered = await showDialog<({String name, String phone})>(
      context: context,
      builder: (_) => const _SupplierDialog(),
    );
    if (entered == null || !mounted) return;
    final s = await context.services.catalogue.addSupplier(
      entered.name,
      phone: entered.phone,
    );
    await _loadSuppliers();
    if (mounted) {
      setState(() => _supplier = _suppliers.firstWhere((x) => x.id == s.id));
    }
  }

  ExchangeRate? get _exchangeRate {
    final v = parseHundredths(_rate.text);
    return v == null || v <= 0 ? null : ExchangeRate(v);
  }

  int? _costValue(_Line line) => _currency == Currency.iqd
      ? parseWhole(line.cost.text)
      : parseHundredths(line.cost.text);

  /// Lines complete enough to price, as drafts.
  List<PurchaseLineDraft> _draftLines({bool strict = false}) => [
    for (final line in _lines)
      if (line.medicine != null && line.unit != null && line.expiry != null)
        PurchaseLineDraft(
          medicineId: line.medicine!.id,
          unitId: line.unit!.id,
          unit: line.unit!.draft.saleUnit,
          qty: parseWhole(line.qty.text) ?? 0,
          bonusQty: parseWhole(line.bonus.text) ?? 0,
          unitCost: _costValue(line) ?? (strict ? -1 : 0),
          batchNo: line.batch.text,
          expiry: line.expiry!,
        ),
  ];

  PurchaseDraft _draft({bool strict = false}) => PurchaseDraft(
    supplierId: _supplier?.id ?? '',
    invoiceNo: _invoiceNo.text,
    invoiceDate: _date,
    currency: _currency,
    rate: _currency == Currency.usd ? _exchangeRate : null,
    lines: _draftLines(strict: strict),
  );

  Future<void> _save() async {
    final l = context.l10n;
    final draft = _draft(strict: true);
    final problems = <String>[
      if (_supplier == null) l.problemSupplier,
      if (_lines.any(
        (x) => x.medicine == null || x.unit == null || x.expiry == null,
      ))
        l.problemMedicine,
      for (final p in draft.validate(today: context.services.today))
        purchaseProblemText(l, p),
    ];
    setState(() => _problems = problems);
    if (problems.isNotEmpty) {
      // The list of problems is at the top.
      if (_scroll.hasClients) {
        await _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      return;
    }
    setState(() => _saving = true);
    try {
      final s = context.services;
      await s.purchases.receive(draft, userId: s.userId);
      if (!mounted) return;
      context.toast(l.invoiceSaved);
      if (widget.embedded) {
        setState(_reset);
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) context.toast(l.errorGeneric('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _reset() {
    _invoiceNo.clear();
    _date = context.services.today;
    for (final line in _lines) {
      line.dispose();
    }
    _lines
      ..clear()
      ..add(_Line());
    _problems = const [];
  }

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
    DateTime? first,
  }) async {
    final today = context.services.today;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first ?? DateTime(today.year - 2),
      lastDate: DateTime(today.year + 10),
    );
    if (d != null) onPicked(DateTime.utc(d.year, d.month, d.day));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final form = ListView(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      children: [
        if (_problems.isNotEmpty) ...[
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final p in _problems.toSet()) Text('• $p')],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _header(),
        const SizedBox(height: 12),
        Text(
          l.items,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('receive-scan'),
          controller: _scan,
          focusNode: _scanFocus,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.qr_code_scanner),
            hintText: l.scanHint,
            suffixIcon: ScanButton.suffix(
              key: const Key('receive-camera'),
              onCode: _onCamera,
            ),
          ),
          onSubmitted: _onScan,
        ),
        const SizedBox(height: 8),
        for (final (i, line) in _lines.indexed) ...[
          _lineCard(i, line),
          const SizedBox(height: 8),
        ],
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            key: const Key('add-line'),
            onPressed: () => setState(() => _lines.add(_Line())),
            icon: const Icon(Icons.add),
            label: Text(l.addLine),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
    final body = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: form),
              SizedBox(
                width: 340,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [_summary()],
                ),
              ),
            ],
          )
        : form;
    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(l.navReceive)),
      body: body,
      bottomNavigationBar: wide ? null : _saveBar(),
    );
  }

  /// The total and the save button, always in reach on a phone.
  Widget _saveBar() {
    final l = context.l10n;
    final f = context.fmt;
    final draft = _draft();
    final priced = _currency == Currency.iqd || draft.rate != null;
    final t = PmTheme.of(context).tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.invoiceTotal, style: TextStyle(color: t.text2)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        priced ? f.money(draft.totalIqd) : '—',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('save-invoice'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: _saving ? null : _save,
                  child: Text(l.saveInvoice, textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A field's width: [wide] where there is room, else half the card.
  static double _fieldWidth(BoxConstraints box, double wide) =>
      box.maxWidth < 480 ? ((box.maxWidth - 12) / 2).floorToDouble() : wide;

  /// Date text that shrinks rather than wraps in a narrow field.
  Widget _dateText(DateTime? d) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      d == null ? context.l10n.chooseDate : context.fmt.date(d),
      style: d == null
          ? TextStyle(color: PmTheme.of(context).tokens.text3)
          : null,
    ),
  );

  Widget _header() {
    final l = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, box) => Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: box.maxWidth < 480 ? box.maxWidth : 280,
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: const Key('supplier-picker'),
                        initialValue: _supplier?.id,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l.supplier),
                        items: [
                          for (final s in _suppliers)
                            DropdownMenuItem(value: s.id, child: Text(s.name)),
                        ],
                        onChanged: (id) => setState(
                          () => _supplier = _suppliers.firstWhere(
                            (s) => s.id == id,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l.addSupplier,
                      icon: const Icon(Icons.person_add_alt),
                      onPressed: _addSupplier,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: _fieldWidth(box, 180),
                child: TextField(
                  key: const Key('invoice-no'),
                  controller: _invoiceNo,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(labelText: l.invoiceNo),
                ),
              ),
              SizedBox(
                width: _fieldWidth(box, 180),
                child: InkWell(
                  onTap: () => _pickDate(
                    initial: _date,
                    onPicked: (d) => setState(() => _date = d),
                  ),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: l.invoiceDate,
                      suffixIcon: const Icon(Icons.event),
                    ),
                    child: _dateText(_date),
                  ),
                ),
              ),
              SegmentedButton<Currency>(
                segments: [
                  ButtonSegment(
                    value: Currency.iqd,
                    label: Text(l.currencyIqd),
                  ),
                  ButtonSegment(
                    value: Currency.usd,
                    label: Text(l.currencyUsd),
                  ),
                ],
                selected: {_currency},
                onSelectionChanged: (s) => setState(() => _currency = s.first),
              ),
              if (_currency == Currency.usd)
                SizedBox(
                  width: _fieldWidth(box, 180),
                  child: TextField(
                    controller: _rate,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: l.exchangeRate),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lineCard(int index, _Line line) {
    final l = context.l10n;
    final f = context.fmt;
    final pm = PmTheme.of(context);
    final m = line.medicine;
    final draft = _draft();
    final dl = draft.lines
        .where((d) => d.medicineId == m?.id && d.batchNo == line.batch.text)
        .firstOrNull;
    final canPrice =
        dl != null &&
        dl.totalBase.base > 0 &&
        (_currency == Currency.iqd || draft.rate != null);
    Widget num(
      TextEditingController c,
      String label, {
      double width = 110,
      bool decimal = false,
      Key? key,
    }) => SizedBox(
      width: width,
      child: TextField(
        key: key,
        controller: c,
        keyboardType: TextInputType.numberWithOptions(decimal: decimal),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('pick-medicine-$index'),
                    style: OutlinedButton.styleFrom(
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    onPressed: () async {
                      final picked = await pickMedicine(context);
                      if (picked != null) await _setMedicine(line, picked);
                    },
                    icon: const Icon(Icons.medication_outlined),
                    label: Text(
                      m == null
                          ? l.pickMedicine
                          : '${medicineName(context, m.tradeNameAr, m.tradeNameEn)}  \u2066${m.strength}\u2069',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l.removeLine,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _lines.length <= 1
                      ? null
                      : () => setState(() {
                          _lines.remove(line);
                          line.dispose();
                        }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) => Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  SizedBox(
                    width: _fieldWidth(box, 130),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('unit-${line.medicine?.id}-$index'),
                      initialValue: line.unitId,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l.unit),
                      items: [
                        for (final u in line.units)
                          DropdownMenuItem(
                            value: u.id,
                            child: Text(unitLabel(l, u.draft.kind.name)),
                          ),
                      ],
                      onChanged: (v) => setState(() => line.unitId = v),
                    ),
                  ),
                  num(
                    line.qty,
                    l.qty,
                    width: _fieldWidth(box, 90),
                    key: Key('qty-$index'),
                  ),
                  num(
                    line.bonus,
                    l.bonus,
                    width: _fieldWidth(box, 90),
                    key: Key('bonus-$index'),
                  ),
                  num(
                    line.cost,
                    _currency == Currency.iqd ? l.unitCostIqd : l.unitCostUsd,
                    width: _fieldWidth(box, 150),
                    decimal: _currency == Currency.usd,
                    key: Key('cost-$index'),
                  ),
                  SizedBox(
                    width: _fieldWidth(box, 140),
                    child: TextField(
                      key: Key('batch-$index'),
                      controller: line.batch,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(labelText: l.batchNo),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  SizedBox(
                    width: _fieldWidth(box, 170),
                    child: InkWell(
                      key: Key('expiry-$index'),
                      onTap: () => _pickDate(
                        initial:
                            line.expiry ??
                            context.services.today.add(
                              const Duration(days: 365),
                            ),
                        first: context.services.today,
                        onPicked: (d) => setState(() => line.expiry = d),
                      ),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: l.expiry,
                          suffixIcon: const Icon(Icons.event),
                        ),
                        child: _dateText(line.expiry),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (canPrice) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                children: [
                  Text(
                    l.baseReceived(
                      stockText(
                        context,
                        dl.totalBase,
                        m!.baseUnit,
                        line.units.first.draft.saleUnit.basePerUnit > 1
                            ? line.units.first.draft.saleUnit
                            : null,
                      ),
                    ),
                    style: TextStyle(color: pm.tokens.text2),
                  ),
                  Text(
                    l.realCost(f.money(draft.realCostPerBase(dl)), m.baseUnit),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    f.money(draft.lineTotalIqd(dl)),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summary() {
    final l = context.l10n;
    final f = context.fmt;
    final draft = _draft();
    final priced = _currency == Currency.iqd || draft.rate != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Kpi(
              label: l.invoiceTotal,
              value: priced ? f.money(draft.totalIqd) : '—',
            ),
            if (_currency == Currency.usd && priced) ...[
              const SizedBox(height: 4),
              Text(
                f.digits(
                  '\$${formatHundredths(draft.lines.fold(0, (a, x) => a + x.unitCost * x.qty))}',
                ),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.end,
              ),
            ],
            const SizedBox(height: 12),
            Kpi(
              label: l.items,
              value: f.number(_lines.where((x) => x.medicine != null).length),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('save-invoice'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(l.saveInvoice),
            ),
          ],
        ),
      ),
    );
  }
}

/// Searchable medicine picker. Returns null if cancelled.
Future<MedicineSummary?> pickMedicine(BuildContext context) =>
    showDialog<MedicineSummary>(
      context: context,
      builder: (_) => const _MedicinePicker(),
    );

class _MedicinePicker extends StatefulWidget {
  const _MedicinePicker();

  @override
  State<_MedicinePicker> createState() => _MedicinePickerState();
}

class _MedicinePickerState extends State<_MedicinePicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pm = PmTheme.of(context);
    final s = context.services;
    return AlertDialog(
      title: Text(l.pickMedicine),
      content: SizedBox(
        width: 520,
        height: 440,
        child: Column(
          children: [
            TextField(
              key: const Key('picker-search'),
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l.searchMedicines,
              ),
              onChanged: (v) => setState(() => _q = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<List<MedicineSummary>>(
                stream: s.catalogue.watchMedicines(
                  query: _q,
                  limit: _q.trim().isEmpty ? null : 100,
                  today: s.today,
                ),
                builder: (context, snap) {
                  final items = snap.data ?? const [];
                  if (snap.hasData && items.isEmpty) {
                    return EmptyState(
                      icon: Icons.search_off,
                      title: l.noResults,
                    );
                  }
                  return ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final m = items[i];
                      return ListTile(
                        title: Text(
                          '${medicineName(context, m.tradeNameAr, m.tradeNameEn)}  \u2066${m.strength}\u2069',
                        ),
                        subtitle: Text(
                          m.scientificName,
                          style: TextStyle(color: pm.tokens.text3),
                        ),
                        trailing: Text(
                          stockText(
                            context,
                            m.stock,
                            m.baseUnit,
                            m.largestUnit,
                          ),
                        ),
                        onTap: () => Navigator.pop(context, m),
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
        TextButton.icon(
          key: const Key('picker-quick-add'),
          icon: const Icon(Icons.bolt),
          onPressed: () async {
            final m = await showAddMedicine(context);
            if (m != null && context.mounted) Navigator.pop(context, m);
          },
          label: Text(l.quickAdd),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}

/// Name and phone for a new supplier. Owns its controllers so they live as
/// long as the dialog, including its closing animation.
class _SupplierDialog extends StatefulWidget {
  const _SupplierDialog();

  @override
  State<_SupplierDialog> createState() => _SupplierDialogState();
}

class _SupplierDialogState extends State<_SupplierDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) return;
    Navigator.pop(context, (name: _name.text, phone: _phone.text));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.addSupplier),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(labelText: l.supplierName),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: l.phone),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
