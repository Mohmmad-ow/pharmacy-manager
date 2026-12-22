import 'package:material_ui/material_ui.dart';

import '../../data/library/library_store.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../../domain/library/library.dart';
import '../../domain/money/money.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../scan/code_scanner.dart';
import '../services_scope.dart';
import '../stock/quick_add.dart';
import '../theme/app_theme.dart';

/// Adds a medicine (D19): from the library when one is loaded, with quick
/// add as the way out for anything it does not have.
Future<MedicineSummary?> showAddMedicine(BuildContext context) async {
  final lib = await context.services.library?.installed();
  if (!context.mounted) return null;
  if (lib == null) return showQuickAdd(context);
  final picked = await showDialog<Object>(
    context: context,
    builder: (_) => _LibrarySearch(lib),
  );
  if (!context.mounted || picked == null) return null;
  if (picked is LibraryItem) return addLibraryItem(context, picked);
  // A code the library does not have is the new medicine's barcode, not its
  // name.
  final text = picked as String;
  return RegExp(r'^\d{6,}$').hasMatch(text)
      ? showQuickAdd(context, barcode: text)
      : showQuickAdd(context, name: text);
}

/// The library item with this barcode, if a library is loaded.
Future<LibraryItem?> libraryItemByCode(
  BuildContext context,
  String code,
) async => (await context.services.library?.installed())?.byCode(code);

/// Asks for the price and minimum stock, then adds [item]. When the pharmacy
/// has it already, returns that medicine instead of a second copy.
Future<MedicineSummary?> addLibraryItem(
  BuildContext context,
  LibraryItem item, {
  String? scannedCode,
}) async {
  final s = context.services;
  final l = context.l10n;
  final existing = await s.libraryLinks.medicineFor(item.id);
  if (!context.mounted) return null;
  if (existing != null) {
    context.toast(l.alreadyInStockList);
    return medicineById(context, existing);
  }
  final id = await showDialog<String>(
    context: context,
    builder: (_) => _LibraryAddDialog(item, scannedCode: scannedCode),
  );
  if (id == null || !context.mounted) return null;
  return medicineById(context, id);
}

class _LibrarySearch extends StatefulWidget {
  const _LibrarySearch(this.library);
  final MedicineLibrary library;
  @override
  State<_LibrarySearch> createState() => _LibrarySearchState();
}

class _LibrarySearchState extends State<_LibrarySearch> {
  static const _shown = 100;
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _onCamera(String raw) {
    final code = productCodeOf(raw);
    final known = widget.library.byCode(code);
    if (known != null) return Navigator.pop(context, known);
    _search.text = code;
    setState(() => _query = code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final q = normalizeSearch(_query);
    final hits = widget.library.items
        .where((i) => q.isEmpty || i.matches(q))
        .take(_shown)
        .toList();
    return AlertDialog(
      title: Text(l.addFromLibrary),
      content: SizedBox(
        width: 520,
        height: 480,
        child: Column(
          children: [
            TextField(
              key: const Key('library-search'),
              controller: _search,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l.librarySearch,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ScanButton.suffix(
                  key: const Key('library-camera'),
                  onCode: _onCamera,
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
              onSubmitted: (_) {
                if (hits.length == 1) Navigator.pop(context, hits.single);
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: hits.isEmpty
                  ? EmptyState(icon: Icons.search_off, title: l.noResults)
                  : ListView.builder(
                      itemCount: hits.length,
                      itemBuilder: (_, i) {
                        final m = hits[i];
                        return ListTile(
                          key: Key('library-${m.id}'),
                          title: Text(_title(context, m)),
                          subtitle: Text(
                            '${m.scientificName} · ${m.form} · '
                            '${context.fmt.number(m.packSize)} ${m.baseUnit}',
                            style: TextStyle(color: t.text3),
                          ),
                          onTap: () => Navigator.pop(context, m),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          key: const Key('library-not-found'),
          onPressed: () => Navigator.pop(context, _query.trim()),
          icon: const Icon(Icons.bolt),
          label: Text(l.notInLibraryQuickAdd),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    );
  }
}

String _title(BuildContext context, LibraryItem m) =>
    '${medicineName(context, m.tradeNameAr, m.tradeNameEn)}'
    '  \u2066${m.strength}\u2069';

class _LibraryAddDialog extends StatefulWidget {
  const _LibraryAddDialog(this.item, {this.scannedCode});
  final LibraryItem item;
  final String? scannedCode;
  @override
  State<_LibraryAddDialog> createState() => _LibraryAddDialogState();
}

class _LibraryAddDialogState extends State<_LibraryAddDialog> {
  late final _price = TextEditingController(
    text: widget.item.packPrice == null
        ? ''
        : '${widget.item.packPrice!.value}',
  );
  final _min = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _price.dispose();
    _min.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    final price = parseWhole(_price.text);
    final min = _min.text.trim().isEmpty ? 0 : parseWhole(_min.text);
    if (price == null || price <= 0) {
      setState(() => _error = l.packPriceRequired);
      return;
    }
    if (min == null || min < 0) {
      setState(() => _error = l.minPacksInvalid);
      return;
    }
    setState(() => _saving = true);
    final s = context.services;
    try {
      final id = await s.libraryLinks.add(
        widget.item,
        packPrice: Iqd(price),
        minPacks: min,
        scannedCode: widget.scannedCode,
        userId: s.userId,
      );
      if (!mounted) return;
      context.toast(l.medicineAdded);
      Navigator.pop(context, id);
    } on StateError {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = l.codeInUse;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final m = widget.item;
    return AlertDialog(
      title: Text(_title(context, m)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${m.scientificName} · ${m.form} · '
                '${f.number(m.packSize)} ${m.baseUnit}',
                style: TextStyle(color: t.text2),
              ),
              if (m.packPrice != null)
                Text(
                  l.referencePrice(f.money(m.packPrice!)),
                  style: TextStyle(color: t.text2),
                ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('library-price'),
                controller: _price,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.packPrice),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('library-min'),
                controller: _min,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.minPacks),
                onSubmitted: (_) => _saving ? null : _save(),
              ),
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
          key: const Key('library-add'),
          onPressed: _saving ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
