import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../domain/labels/instruction.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../l10n/app_localizations.dart';
import '../printing/print_preview.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Writes and prints an instruction label (F14), for one medicine or on its
/// own. The pharmacist writes the dose; the app never suggests one.
class LabelScreen extends StatefulWidget {
  const LabelScreen({super.key, this.medicineId, this.medicine = ''});

  /// When set, its saved default is filled in and can be replaced.
  final String? medicineId;

  /// Name and strength as printed.
  final String medicine;

  @override
  State<LabelScreen> createState() => _LabelScreenState();
}

class _LabelScreenState extends State<LabelScreen> {
  final _patient = TextEditingController();
  late final _medicine = TextEditingController(text: widget.medicine);
  final _dose = TextEditingController();
  final _days = TextEditingController();
  final _note = TextEditingController();
  Set<DayTime> _times = {};
  FoodTiming _food = FoodTiming.any;
  List<Instruction> _templates = const [];
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final repo = context.services.instructions;
    final templates = await repo.templates();
    final mine = widget.medicineId == null
        ? null
        : await repo.forMedicine(widget.medicineId!);
    if (!mounted) return;
    setState(() => _templates = templates);
    if (mine != null) _fill(mine);
  }

  @override
  void dispose() {
    for (final c in [_patient, _medicine, _dose, _days, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Instruction i) => setState(() {
    // A pattern without a dose or note keeps what is already typed.
    if (i.dose.isNotEmpty) _dose.text = i.dose;
    if (i.note.isNotEmpty) _note.text = i.note;
    if (i.durationDays > 0) _days.text = '${i.durationDays}';
    _times = {...i.times};
    _food = i.food;
  });

  Instruction _value({String title = '', String? medicineId}) => Instruction(
    medicineId: medicineId,
    title: title,
    dose: _dose.text.trim(),
    times: _times,
    food: _food,
    durationDays: parseWhole(_days.text) ?? 0,
    note: _note.text.trim(),
  );

  bool _check() {
    if (!_value().isEmpty) return true;
    context.toast(context.l10n.labelEmpty);
    return false;
  }

  Future<void> _saveDefault() async {
    if (!_check()) return;
    await context.services.instructions.save(
      _value(title: widget.medicine, medicineId: widget.medicineId),
    );
    if (mounted) context.toast(context.l10n.saved);
  }

  Future<void> _saveTemplate() async {
    if (!_check()) return;
    final repo = context.services.instructions;
    final title = await showDialog<String>(
      context: context,
      builder: (_) => const _TitleDialog(),
    );
    if (title == null || !mounted) return;
    await repo.save(_value(title: title));
    final all = await repo.templates();
    if (mounted) setState(() => _templates = all);
  }

  Future<void> _delete(Instruction i) async {
    final l = context.l10n;
    final repo = context.services.instructions;
    final ok = await confirm(
      context,
      message: l.deleteTemplateConfirm(i.title),
      confirmLabel: l.delete,
      destructive: true,
    );
    if (!ok) return;
    await repo.delete(i.id!);
    final all = await repo.templates();
    if (mounted) setState(() => _templates = all);
  }

  Future<void> _print() async {
    if (!_check()) return;
    final l = context.l10n;
    final name = await context.services.pharmacyName();
    if (!mounted) return;
    final logo = await loadReceiptLogo(context);
    if (!mounted) return;
    await showPrintPreview(
      context,
      title: l.instructionLabel,
      child: LabelView(
        instruction: _value(),
        patient: _patient.text.trim(),
        medicine: _medicine.text.trim(),
        pharmacyName: name ?? l.pharmacyNameDefault,
        logo: logo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    Widget field(
      TextEditingController c,
      String label, {
      Key? key,
      String? hint,
      bool number = false,
      int lines = 1,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: key,
        controller: c,
        maxLines: lines,
        keyboardType: number ? TextInputType.number : null,
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.instructionLabel)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReadableWidth(
            maxWidth: 640,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.quickTemplates, style: TextStyle(color: t.text2)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final i in _patterns(l))
                      ActionChip(
                        key: Key('pattern-${i.timesMask}'),
                        label: Text(i.title),
                        onPressed: () => _fill(i),
                      ),
                    for (final i in _templates)
                      InputChip(
                        key: Key('template-${i.id}'),
                        label: Text(i.title),
                        onPressed: () => _fill(i),
                        onDeleted: () => _delete(i),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                field(_patient, l.patientOptional),
                field(_medicine, l.medicine, key: const Key('label-medicine')),
                field(
                  _dose,
                  l.dose,
                  key: const Key('label-dose'),
                  hint: l.doseHint,
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in DayTime.values)
                      FilterChip(
                        key: Key('time-${d.name}'),
                        avatar: Icon(dayTimeIcon(d), size: 18),
                        label: Text(dayTimeText(l, d)),
                        selected: _times.contains(d),
                        onSelected: (v) => setState(
                          () => v ? _times.add(d) : _times.remove(d),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final x in FoodTiming.values)
                      ChoiceChip(
                        key: Key('food-${x.code}'),
                        label: Text(
                          x == FoodTiming.any ? l.foodAny : foodText(l, x)!,
                        ),
                        selected: _food == x,
                        onSelected: (_) => setState(() => _food = x),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                field(
                  _days,
                  l.durationDays,
                  key: const Key('label-days'),
                  number: true,
                ),
                field(_note, l.note, key: const Key('label-note'), lines: 2),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const Key('label-print'),
                      onPressed: _print,
                      icon: const Icon(Icons.print_outlined),
                      label: Text(l.print),
                    ),
                    if (widget.medicineId != null)
                      OutlinedButton(
                        key: const Key('label-default'),
                        onPressed: _saveDefault,
                        child: Text(l.saveAsMedicineDefault),
                      ),
                    OutlinedButton(
                      key: const Key('label-template'),
                      onPressed: _saveTemplate,
                      child: Text(l.saveAsTemplate),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How often and when, never how much: the dose is left to the pharmacist.
List<Instruction> _patterns(AppLocalizations l) => [
  Instruction(title: l.onceDaily, times: const {DayTime.morning}),
  Instruction(
    title: l.twiceDailyAfterFood,
    times: const {DayTime.morning, DayTime.evening},
    food: FoodTiming.after,
  ),
  Instruction(
    title: l.threeTimesDaily,
    times: const {DayTime.morning, DayTime.noon, DayTime.night},
  ),
];

class _TitleDialog extends StatefulWidget {
  const _TitleDialog();
  @override
  State<_TitleDialog> createState() => _TitleDialogState();
}

class _TitleDialogState extends State<_TitleDialog> {
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _save() {
    final v = _title.text.trim();
    if (v.isNotEmpty) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.saveAsTemplate),
      content: TextField(
        key: const Key('template-title'),
        controller: _title,
        autofocus: true,
        decoration: InputDecoration(labelText: l.templateName),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('template-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// The printed label: large text, and pictures for the times of day for
/// patients who do not read well.
class LabelView extends StatelessWidget {
  const LabelView({
    super.key,
    required this.instruction,
    required this.medicine,
    required this.pharmacyName,
    this.patient = '',
    this.logo,
  });

  final Instruction instruction;
  final String medicine;
  final String patient;
  final String pharmacyName;
  final Uint8List? logo;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final i = instruction;
    const big = TextStyle(fontSize: 20, fontWeight: FontWeight.w800);
    final last = [
      ?foodText(l, i.food),
      if (i.durationDays > 0) context.fmt.digits(l.forDays(i.durationDays)),
    ].join(' · ');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReceiptHeader(name: pharmacyName, logo: logo),
        const Divider(color: Colors.black),
        if (patient.isNotEmpty)
          Text(patient, style: const TextStyle(fontSize: 16)),
        if (medicine.isNotEmpty) Text(medicine, style: big),
        if (i.dose.isNotEmpty) Text(i.dose, style: big),
        if (i.times.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (final d in DayTime.values)
                Expanded(
                  child: Column(
                    children: [
                      Icon(dayTimeIcon(d), size: 30),
                      FittedBox(child: Text(dayTimeText(l, d))),
                      Icon(
                        i.times.contains(d) ? Icons.check_box : Icons.remove,
                        size: 26,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        if (last.isNotEmpty) Text(last, style: big),
        if (i.note.isNotEmpty)
          Text(i.note, style: const TextStyle(fontSize: 16)),
      ],
    );
  }
}

IconData dayTimeIcon(DayTime d) => switch (d) {
  DayTime.morning => Icons.wb_twilight,
  DayTime.noon => Icons.wb_sunny,
  DayTime.evening => Icons.nights_stay,
  DayTime.night => Icons.bedtime,
};

String dayTimeText(AppLocalizations l, DayTime d) => switch (d) {
  DayTime.morning => l.timeMorning,
  DayTime.noon => l.timeNoon,
  DayTime.evening => l.timeEvening,
  DayTime.night => l.timeNight,
};

/// Null when nothing about food is printed.
String? foodText(AppLocalizations l, FoodTiming f) => switch (f) {
  FoodTiming.any => null,
  FoodTiming.before => l.foodBefore,
  FoodTiming.withFood => l.foodWith,
  FoodTiming.after => l.foodAfter,
};

/// Name and strength for a label; the strength stays "500 mg" in Arabic text
/// instead of turning into "mg 500".
String labelMedicineName(
  BuildContext context,
  String ar,
  String en,
  String strength,
) {
  final name = medicineName(context, ar, en);
  return strength.trim().isEmpty ? name : '$name \u2066$strength\u2069';
}

/// Labels for a sale: opens the label of its medicine, or asks which one.
Future<void> openSaleLabels(BuildContext context, String saleId) async {
  final sale = await context.services.sales.sale(saleId);
  if (sale == null || !context.mounted) return;
  // Lines split across batches are one medicine.
  final byMedicine = {for (final x in sale.lines) x.medicineId: x};
  String name(String id) {
    final x = byMedicine[id]!;
    return labelMedicineName(context, x.nameAr, x.nameEn, x.strength);
  }

  final id = byMedicine.length == 1
      ? byMedicine.keys.single
      : await showDialog<String>(
          context: context,
          builder: (c) => SimpleDialog(
            title: Text(context.l10n.labelForWhich),
            children: [
              for (final id in byMedicine.keys)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, id),
                  child: Text(name(id)),
                ),
            ],
          ),
        );
  if (id == null || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => LabelScreen(medicineId: id, medicine: name(id)),
    ),
  );
}
