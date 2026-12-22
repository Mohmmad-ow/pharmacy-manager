import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../../domain/money/money.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../scan/code_scanner.dart';
import '../services_scope.dart';

/// Add or edit a medicine and its sale units (F06).
class MedicineFormScreen extends StatefulWidget {
  const MedicineFormScreen({super.key, this.existing});

  final MedicineDraft? existing;

  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _UnitRow {
  _UnitRow({
    this.id,
    required this.kind,
    int? base,
    Iqd? price,
    this.isDefault = false,
  }) : base = TextEditingController(text: base?.toString() ?? ''),
       price = TextEditingController(text: price?.value.toString() ?? '');

  final String? id;
  UnitKind kind;
  final TextEditingController base;
  final TextEditingController price;
  bool isDefault;

  void dispose() {
    base.dispose();
    price.dispose();
  }
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameAr,
      _nameEn,
      _scientific,
      _strength,
      _form,
      _category,
      _barcode,
      _baseUnit,
      _minStock,
      _price,
      _official;
  late bool _rx, _chronic, _cold;
  late final List<_UnitRow> _units;
  List<CatalogueProblem> _problems = const [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    TextEditingController c(String? v) => TextEditingController(text: v ?? '');
    _nameAr = c(e?.tradeNameAr);
    _nameEn = c(e?.tradeNameEn);
    _scientific = c(e?.scientificName);
    _strength = c(e?.strength);
    _form = c(e?.form);
    _category = c(e?.category);
    _barcode = c(e?.barcode);
    _baseUnit = c(e?.baseUnit);
    _minStock = c(e == null ? '' : '${e.minStockBase}');
    _price = c(e == null ? '' : '${e.priceIqd.value}');
    _official = c(e?.officialPriceIqd?.value.toString());
    _rx = e?.prescriptionOnly ?? false;
    _chronic = e?.chronic ?? false;
    _cold = e?.keepCold ?? false;
    _units = e == null
        ? [
            _UnitRow(kind: UnitKind.box),
            _UnitRow(kind: UnitKind.unit, base: 1, isDefault: true),
          ]
        : [
            for (final u in e.units)
              _UnitRow(
                id: u.id,
                kind: u.kind,
                base: u.basePerUnit,
                price: u.priceIqd,
                isDefault: u.isDefaultSale,
              ),
          ];
  }

  @override
  void dispose() {
    for (final c in [
      _nameAr,
      _nameEn,
      _scientific,
      _strength,
      _form,
      _category,
      _barcode,
      _baseUnit,
      _minStock,
      _price,
      _official,
    ]) {
      c.dispose();
    }
    for (final u in _units) {
      u.dispose();
    }
    super.dispose();
  }

  MedicineDraft _draft() => MedicineDraft(
    id: widget.existing?.id,
    tradeNameAr: _nameAr.text,
    tradeNameEn: _nameEn.text,
    scientificName: _scientific.text,
    strength: _strength.text,
    form: _form.text,
    category: _category.text,
    barcode: _barcode.text,
    baseUnit: _baseUnit.text,
    minStockBase: parseWhole(_minStock.text) ?? 0,
    priceIqd: Iqd(parseWhole(_price.text) ?? 0),
    officialPriceIqd: parseWhole(_official.text) == null
        ? null
        : Iqd(parseWhole(_official.text)!),
    prescriptionOnly: _rx,
    chronic: _chronic,
    keepCold: _cold,
    units: [
      for (final u in _units)
        UnitDraft(
          id: u.id,
          kind: u.kind,
          basePerUnit: parseWhole(u.base.text) ?? 0,
          priceIqd: parseWhole(u.price.text) == null
              ? null
              : Iqd(parseWhole(u.price.text)!),
          isDefaultSale: u.isDefault,
        ),
    ],
  );

  Future<void> _save() async {
    final fieldsOk = _formKey.currentState!.validate();
    final draft = _draft();
    final problems = draft.validate();
    setState(() => _problems = problems);
    if (!fieldsOk || problems.isNotEmpty) return;
    setState(() => _saving = true);
    try {
      final s = context.services;
      await s.catalogue.saveMedicine(draft, userId: s.userId);
      if (!mounted) return;
      context.toast(context.l10n.saved);
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) context.toast(context.l10n.errorGeneric('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final l = context.l10n;
    final e = widget.existing!;
    final ok = await confirm(
      context,
      message: l.deleteMedicineConfirm(
        medicineName(context, e.tradeNameAr, e.tradeNameEn),
      ),
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok || !mounted) return;
    final s = context.services;
    await s.catalogue.deleteMedicine(e.id!, userId: s.userId);
    if (!mounted) return;
    Navigator.of(context)
      ..pop()
      ..pop();
  }

  String? _number(String? v, {bool required = false}) {
    if (v == null || v.trim().isEmpty) {
      return required ? context.l10n.required : null;
    }
    return parseWhole(v) == null ? context.l10n.invalidNumber : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final editing = widget.existing != null;
    // Clerks cannot change the price of a medicine already in stock (F12).
    final priceLocked = editing && !context.services.user.canChangePrices;
    Widget field(
      TextEditingController c,
      String label, {
      bool number = false,
      bool required = false,
      TextDirection? dir,
      bool enabled = true,
      Widget? suffix,
    }) => TextFormField(
      controller: c,
      enabled: enabled,
      textDirection: dir,
      keyboardType: number ? TextInputType.number : null,
      decoration: InputDecoration(labelText: label, suffixIcon: suffix),
      validator: number
          ? (v) => _number(v, required: required)
          : required
          ? (v) => v == null || v.trim().isEmpty ? l.required : null
          : null,
    );
    Widget pair(Widget a, Widget b) => LayoutBuilder(
      builder: (_, box) => box.maxWidth < 560
          ? Column(children: [a, const SizedBox(height: 12), b])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: a),
                const SizedBox(width: 12),
                Expanded(child: b),
              ],
            ),
    );
    Widget section(String title, List<Widget> children) => Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            ...children
                .expand((w) => [w, const SizedBox(height: 12)])
                .take(children.length * 2 - 1),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? l.editMedicine : l.addMedicine),
        actions: [
          if (editing)
            IconButton(
              tooltip: l.delete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton(
              key: const Key('medicine-save'),
              onPressed: _saving ? null : _save,
              child: Text(l.save),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ReadableWidth(
              maxWidth: 880,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_problems.isNotEmpty) ...[
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final p in _problems)
                              Text('• ${catalogueProblemText(l, p)}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  section(l.sectionNames, [
                    pair(
                      field(_nameAr, l.tradeNameAr, dir: TextDirection.rtl),
                      field(_nameEn, l.tradeNameEn, dir: TextDirection.ltr),
                    ),
                    pair(
                      field(
                        _scientific,
                        l.scientificName,
                        required: true,
                        dir: TextDirection.ltr,
                      ),
                      field(_strength, l.strength, dir: TextDirection.ltr),
                    ),
                    pair(
                      field(_form, l.dosageForm),
                      field(_category, l.category),
                    ),
                    field(
                      _barcode,
                      l.barcode,
                      number: false,
                      dir: TextDirection.ltr,
                      suffix: ScanButton.suffix(
                        key: const Key('form-camera'),
                        onCode: (v) => _barcode.text = productCodeOf(v),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  section(l.sectionStockPrice, [
                    pair(
                      field(_baseUnit, l.baseUnit, required: true),
                      field(_minStock, l.minStock, number: true),
                    ),
                    pair(
                      field(
                        _price,
                        l.sellingPrice,
                        number: true,
                        required: true,
                        enabled: !priceLocked,
                      ),
                      field(
                        _official,
                        l.officialPrice,
                        number: true,
                        enabled: !priceLocked,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  section(l.saleUnits, [
                    for (final u in _units) _unitEditor(u),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: _units.length >= UnitKind.values.length
                            ? null
                            : () => setState(() {
                                final used = _units.map((u) => u.kind).toSet();
                                _units.add(
                                  _UnitRow(
                                    kind: UnitKind.values.firstWhere(
                                      (k) => !used.contains(k),
                                    ),
                                  ),
                                );
                              }),
                        icon: const Icon(Icons.add),
                        label: Text(l.addUnit),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  section(l.sectionFlags, [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          label: Text(l.prescriptionOnly),
                          selected: _rx,
                          onSelected: (v) => setState(() => _rx = v),
                        ),
                        FilterChip(
                          label: Text(l.chronic),
                          selected: _chronic,
                          onSelected: (v) => setState(() => _chronic = v),
                        ),
                        FilterChip(
                          label: Text(l.keepCold),
                          selected: _cold,
                          onSelected: (v) => setState(() => _cold = v),
                        ),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _unitEditor(_UnitRow u) {
    final l = context.l10n;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 140,
          child: DropdownButtonFormField<UnitKind>(
            initialValue: u.kind,
            decoration: InputDecoration(labelText: l.unit),
            items: [
              for (final k in UnitKind.values)
                DropdownMenuItem(value: k, child: Text(unitLabel(l, k.name))),
            ],
            onChanged: (k) => setState(() => u.kind = k!),
          ),
        ),
        SizedBox(
          width: 170,
          child: TextFormField(
            controller: u.base,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l.basePerUnit),
            validator: (v) => _number(v, required: true),
          ),
        ),
        SizedBox(
          width: 150,
          child: TextFormField(
            controller: u.price,
            enabled:
                widget.existing == null ||
                context.services.user.canChangePrices,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l.unitPrice),
            validator: _number,
          ),
        ),
        FilterChip(
          label: Text(l.defaultSale),
          selected: u.isDefault,
          onSelected: (v) => setState(() {
            for (final o in _units) {
              o.isDefault = false;
            }
            u.isDefault = v;
          }),
        ),
        IconButton(
          tooltip: l.delete,
          icon: const Icon(Icons.close),
          onPressed: _units.length <= 1
              ? null
              : () => setState(() {
                  _units.remove(u);
                  u.dispose();
                }),
        ),
      ],
    );
  }
}
