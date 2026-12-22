import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../../domain/money/money.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../library/add_from_library.dart';
import '../purchasing/receive_screen.dart' show pickMedicine;
import '../scan/code_scanner.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Quick add (F25): name, pack price, pack size and barcode. Returns the new
/// medicine, or null when cancelled.
Future<MedicineSummary?> showQuickAdd(
  BuildContext context, {
  String? barcode,
  String? name,
}) async {
  final id = await showDialog<String>(
    context: context,
    builder: (_) => _QuickAddDialog(barcode: barcode, name: name),
  );
  if (id == null || !context.mounted) return null;
  return medicineById(context, id);
}

/// The stock-list row of one medicine.
Future<MedicineSummary?> medicineById(BuildContext context, String id) async {
  final s = context.services;
  final all = await s.catalogue.watchMedicines(today: s.today).first;
  return all.where((m) => m.id == id).firstOrNull;
}

/// A scanned code that matches nothing (F25, D19): add it as a new
/// medicine, or link it to an existing one so it is found next time.
/// Returns the medicine, or null when cancelled.
Future<MedicineSummary?> resolveUnknownCode(
  BuildContext context,
  String code,
) async {
  // The library may know it, even if the pharmacy does not yet.
  final known = await libraryItemByCode(context, code);
  if (!context.mounted) return null;
  if (known != null) {
    return addLibraryItem(context, known, scannedCode: code);
  }
  final l = context.l10n;
  final choice = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(l.unknownCode(code)),
      content: Text(l.unknownCodeHint),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
        OutlinedButton.icon(
          key: const Key('code-link'),
          onPressed: () => Navigator.pop(c, 'link'),
          icon: const Icon(Icons.link),
          label: Text(l.linkToExisting),
        ),
        FilledButton.icon(
          key: const Key('code-add'),
          onPressed: () => Navigator.pop(c, 'add'),
          icon: const Icon(Icons.add),
          label: Text(l.addNewMedicine),
        ),
      ],
    ),
  );
  if (!context.mounted) return null;
  if (choice == 'add') return showQuickAdd(context, barcode: code);
  if (choice != 'link') return null;
  final m = await pickMedicine(context);
  if (m == null || !context.mounted) return null;
  final s = context.services;
  try {
    await s.catalogue.linkBarcode(m.id, code, userId: s.userId);
  } on StateError {
    if (context.mounted) context.toast(l.codeInUse);
    return null;
  }
  if (!context.mounted) return null;
  context.toast(
    l.codeLinked(medicineName(context, m.tradeNameAr, m.tradeNameEn)),
  );
  return medicineById(context, m.id);
}

class _QuickAddDialog extends StatefulWidget {
  const _QuickAddDialog({this.barcode, this.name});

  final String? barcode;
  final String? name;

  @override
  State<_QuickAddDialog> createState() => _QuickAddDialogState();
}

class _QuickAddDialogState extends State<_QuickAddDialog> {
  late final _name = TextEditingController(text: widget.name ?? '');
  final _price = TextEditingController();
  final _size = TextEditingController(text: '1');
  late final _barcode = TextEditingController(text: widget.barcode ?? '');
  final _packs = TextEditingController();
  final _cost = TextEditingController();
  final _batch = TextEditingController();
  DateTime? _expiry;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _price, _size, _barcode, _packs, _cost, _batch]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    final price = parseWhole(_price.text);
    final size = parseWhole(_size.text) ?? 1;
    final q = QuickMedicine(
      name: _name.text,
      packPrice: Iqd(price ?? -1),
      packSize: size,
      barcode: _barcode.text,
      baseUnit: size == 1 ? l.unitBox : l.unitUnit,
      packsOnHand: _packsOnHand,
      expiry: _expiry,
      costPerPack: parseWhole(_cost.text) == null
          ? null
          : Iqd(parseWhole(_cost.text)!),
      batchNo: _batch.text,
    );
    final problems = q.validate();
    if (problems.isNotEmpty) {
      setState(() => _error = catalogueProblemText(l, problems.first));
      return;
    }
    setState(() => _saving = true);
    final s = context.services;
    try {
      final id = await s.catalogue.quickAdd(q, userId: s.userId);
      if (!mounted) return;
      context.toast(l.medicineAdded);
      Navigator.pop(context, id);
    } on StateError {
      setState(() {
        _saving = false;
        _error = l.codeInUse;
      });
    }
  }

  int get _packsOnHand => parseWhole(_packs.text) ?? 0;

  Future<void> _pickExpiry() async {
    final today = context.services.today;
    final d = await showDatePicker(
      context: context,
      initialDate: _expiry ?? DateTime(today.year + 1, today.month, today.day),
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: DateTime(today.year + 10),
    );
    if (d != null) {
      setState(() => _expiry = DateTime.utc(d.year, d.month, d.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final withStock = _packsOnHand > 0;
    return AlertDialog(
      title: Text(l.quickAdd),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.quickAddHint, style: TextStyle(color: t.text2)),
              const SizedBox(height: 12),
              TextField(
                key: const Key('quick-name'),
                controller: _name,
                autofocus: true,
                decoration: InputDecoration(labelText: l.name),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('quick-price'),
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: l.packPrice),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      key: const Key('quick-size'),
                      controller: _size,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l.packSize,
                        helperText: l.packSizeHint,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('quick-barcode'),
                controller: _barcode,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: l.barcode,
                  prefixIcon: const Icon(Icons.qr_code_scanner),
                  suffixIcon: ScanButton.suffix(
                    key: const Key('quick-camera'),
                    onCode: (v) => _barcode.text = productCodeOf(v),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('quick-packs'),
                controller: _packs,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l.packsOnHand,
                  helperText: l.packsOnHandHint,
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (withStock) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        key: const Key('quick-expiry'),
                        onTap: _pickExpiry,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: l.expiry,
                            suffixIcon: const Icon(Icons.event),
                          ),
                          child: Text(
                            _expiry == null ? '—' : context.fmt.date(_expiry!),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        key: const Key('quick-batch'),
                        controller: _batch,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(labelText: l.batchNo),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('quick-cost'),
                  controller: _cost,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l.costPerPack,
                    helperText: l.costPerPackHint,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: t.danger)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('quick-save'),
          onPressed: _saving ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
