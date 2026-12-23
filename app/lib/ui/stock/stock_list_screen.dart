import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../common/common.dart';
import '../scan/code_scanner.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import 'medicine_detail_screen.dart';
import 'medicine_form_screen.dart';
import '../library/add_from_library.dart';

/// Medicines and stock (F06): search, filters, and stock per medicine.
class StockListScreen extends StatefulWidget {
  const StockListScreen({super.key, this.initialFilter = StockFilter.all});

  /// The Today screen opens the list on "Needs details".
  final StockFilter initialFilter;

  @override
  State<StockListScreen> createState() => _StockListScreenState();
}

class _StockListScreenState extends State<StockListScreen> {
  final _search = TextEditingController();
  late StockFilter _filter = widget.initialFilter;
  String? _category;
  List<String> _categories = const [];
  Stream<List<MedicineSummary>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= _watch();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final c = await context.services.catalogue.categories();
    if (mounted) setState(() => _categories = c);
  }

  Stream<List<MedicineSummary>> _watch() =>
      context.services.catalogue.watchMedicines(
        query: _search.text,
        filter: _filter,
        category: _category,
        today: context.services.today,
      );

  void _refresh() => setState(() => _stream = _watch());

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The two ways to add a medicine, with what each one asks for.
  Future<void> _chooseAdd() async {
    final quick = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const Key('add-quick'),
                leading: const Icon(Icons.bolt),
                title: Text(c.l10n.quickAdd),
                subtitle: Text(c.l10n.quickAddChoice),
                onTap: () => Navigator.pop(c, true),
              ),
              ListTile(
                key: const Key('add-full'),
                leading: const Icon(Icons.medication_outlined),
                title: Text(c.l10n.addMedicine),
                subtitle: Text(c.l10n.addMedicineChoice),
                onTap: () => Navigator.pop(c, false),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (quick == null || !mounted) return;
    quick ? await showAddMedicine(context) : await _add();
  }

  Future<void> _add() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const MedicineFormScreen()));
    await _loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pm = PmTheme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final categories = _categories.isEmpty
        ? null
        : DropdownButton<String?>(
            value: _category,
            underline: const SizedBox.shrink(),
            items: [
              DropdownMenuItem(value: null, child: Text(l.allCategories)),
              for (final c in _categories)
                DropdownMenuItem(value: c, child: Text(c)),
            ],
            onChanged: (v) {
              _category = v;
              _refresh();
            },
          );
    return Scaffold(
      // Buttons over the list hide its last rows, so a wide screen has them
      // beside the search box and a phone has a single one.
      floatingActionButton: wide
          ? null
          : FloatingActionButton.extended(
              key: const Key('add'),
              onPressed: _chooseAdd,
              icon: const Icon(Icons.add),
              label: Text(l.addMedicine),
            ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16, pm.space(16), 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('stock-search'),
                    controller: _search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: l.searchMedicines,
                      suffixIcon: _search.text.isEmpty
                          ? ScanButton.suffix(
                              key: const Key('stock-camera'),
                              onCode: (v) {
                                _search.text = productCodeOf(v);
                                _refresh();
                              },
                            )
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _search.clear();
                                _refresh();
                              },
                            ),
                    ),
                    onChanged: (_) => _refresh(),
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    key: const Key('quick-add'),
                    onPressed: () => showAddMedicine(context),
                    icon: const Icon(Icons.bolt),
                    label: Text(l.quickAdd),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    label: Text(l.addMedicine),
                  ),
                ],
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (categories != null) ...[
                    categories,
                    const SizedBox(width: 12),
                  ],
                  for (final (f, label) in [
                    (StockFilter.all, l.filterAll),
                    (StockFilter.low, l.filterLow),
                    (StockFilter.out, l.filterOut),
                    (
                      StockFilter.expiring,
                      context.fmt.digits(l.filterExpiring),
                    ),
                    (StockFilter.needsDetails, l.needsDetails),
                  ])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: _filter == f,
                        onSelected: (_) {
                          _filter = f;
                          _refresh();
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<MedicineSummary>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text(l.errorGeneric('${snap.error}')));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  final searching =
                      _search.text.isNotEmpty ||
                      _filter != StockFilter.all ||
                      _category != null;
                  return searching
                      ? EmptyState(icon: Icons.search_off, title: l.noResults)
                      : EmptyState(
                          icon: Icons.medication_outlined,
                          title: l.noMedicines,
                          hint: l.noMedicinesHint,
                        );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _MedicineTile(items[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicineTile extends StatelessWidget {
  const _MedicineTile(this.m);

  final MedicineSummary m;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pm = PmTheme.of(context);
    final today = context.services.today;
    final name = medicineName(context, m.tradeNameAr, m.tradeNameEn);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MedicineDetailScreen(medicineId: m.id),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(pm.space(14)),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primary
                    .withValues(alpha: .12),
                child: Icon(
                  Icons.medication,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const TextSpan(text: '  '),
                          // Strengths stay left-to-right inside Arabic text.
                          TextSpan(
                            text: '\u2066${m.strength}\u2069',
                            style: TextStyle(color: pm.tokens.text2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.scientificName,
                      style: TextStyle(color: pm.tokens.text3, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (m.incomplete) ...[
                    StatusBadge(l.needsDetails, color: pm.tokens.info),
                    const SizedBox(height: 4),
                  ],
                  if (m.isOut)
                    StatusBadge(l.outOfStock, color: pm.tokens.danger)
                  else ...[
                    Text(
                      stockText(context, m.stock, m.baseUnit, m.largestUnit),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (m.isLow) ...[
                      const SizedBox(height: 4),
                      StatusBadge(l.lowStock, color: pm.tokens.warning),
                    ],
                  ],
                  if (m.nearestExpiry != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      expiryText(context, m.nearestExpiry!, today),
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            expiryColor(context, m.nearestExpiry!, today) ??
                            pm.tokens.text3,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
