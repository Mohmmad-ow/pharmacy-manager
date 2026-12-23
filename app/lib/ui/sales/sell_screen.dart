import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/catalogue/catalogue.dart';
import '../../domain/catalogue/gs1.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/sales/quick_sale.dart';
import '../../domain/sales/sale.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../l10n/app_localizations.dart';
import '../printing/print_preview.dart';
import '../scan/code_scanner.dart';
import '../services_scope.dart';
import '../stock/quick_add.dart';
import '../theme/app_theme.dart';

/// A cart line with what the screen needs to change its unit.
class _Entry {
  _Entry({
    required this.line,
    required this.units,
    required this.basePrice,
    this.officialBase,
  });

  CartLine line;
  final List<StoredUnit> units;
  final Iqd basePrice;
  final Iqd? officialBase;

  StoredUnit get unit => units.firstWhere((u) => u.id == line.unitId);

  void setUnit(StoredUnit u) {
    line = line.copyWith(
      unitId: u.id,
      unit: u.draft.saleUnit,
      price: unitPrice(basePrice, u.draft),
      officialPrice: officialBase == null
          ? null
          : officialBase! * u.draft.basePerUnit,
      clearOfficial: officialBase == null,
      clearBatch: true,
    );
  }
}

/// Names a shortcut key next to a label, on Windows only.
String _withKey(String label, String key) =>
    defaultTargetPlatform == TargetPlatform.windows
    ? '$label  (\u2066$key\u2069)'
    : label;

/// Phones show an on-screen keyboard that covers half the counter, so the
/// search box is focused there only when the user taps it. Tablets and PCs
/// keep it focused, ready for a USB scanner.
bool _isPhone(BuildContext context) =>
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) &&
    MediaQuery.sizeOf(context).shortestSide < 600;

/// The sales counter (F03, F04, F05): search or scan, build the cart, take
/// payment, save, then print.
class SellScreen extends StatefulWidget {
  const SellScreen({super.key});

  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> with WidgetsBindingObserver {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _discount = TextEditingController();

  /// Cash the customer handed over, to work out the change. Never stored.
  final _received = TextEditingController();
  List<CommonItem> _common = const [];
  final _entries = <_Entry>[];
  String _query = '';
  Stream<List<MedicineSummary>>? _results;
  PaymentMethod _payment = PaymentMethod.cash;
  CustomerRef? _customer;
  bool _saving = false;

  /// The on-screen keyboard was used during this sale. It stays closed while a
  /// Bluetooth scanner is connected.
  bool _keyboardUsed = false;

  /// The lines and discount before the last removal, for "Undo". Dropped when
  /// the sale moves on.
  ({List<_Entry> entries, String? discount, String text})? _undo;

  /// False while another page is open; the cart is kept meanwhile.
  bool? _active;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    final back = _active == false && active;
    if (_active == null || back) _loadCommon();
    _active = active;
    if (!back || _isPhone(context)) return;
    // Ready for the scanner again after a look at another page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocus.requestFocus();
    });
  }

  Future<void> _loadCommon() async {
    final s = context.services;
    final items = await s.catalogue.commonItems(today: s.today);
    if (mounted) setState(() => _common = items);
  }

  /// PC shortcuts: F2 goes to the search box, F9 completes the sale.
  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || _active != true) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    if (e.logicalKey == LogicalKeyboardKey.f2) {
      _searchFocus.requestFocus();
      return true;
    }
    if (e.logicalKey == LogicalKeyboardKey.f9) {
      if (!_saving && _entries.isNotEmpty) _complete();
      return true;
    }
    return false;
  }

  void _remove(_Entry e) => setState(() {
    _undo = (
      entries: [..._entries],
      discount: null,
      text: context.l10n.lineRemoved(
        medicineName(context, e.line.nameAr, e.line.nameEn),
      ),
    );
    _entries.remove(e);
  });

  void _clearCart() => setState(() {
    _undo = (
      entries: [..._entries],
      discount: _discount.text,
      text: context.l10n.cartCleared,
    );
    _entries.clear();
    _discount.clear();
    _received.clear();
  });

  void _restore() => setState(() {
    final u = _undo!;
    _undo = null;
    _entries
      ..clear()
      ..addAll(u.entries);
    if (u.discount != null) _discount.text = u.discount!;
  });

  @override
  void didChangeMetrics() {
    if (mounted && View.of(context).viewInsets.bottom > 0) _keyboardUsed = true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_onKey);
    _search.dispose();
    _searchFocus.dispose();
    _discount.dispose();
    _received.dispose();
    super.dispose();
  }

  void _onQuery(String v) {
    setState(() {
      _query = v.trim();
      _results = _query.isEmpty
          ? null
          : context.services.catalogue.watchMedicines(
              query: _query,
              today: context.services.today,
            );
    });
  }

  void _clearSearch() {
    _search.clear();
    _onQuery('');
    if (!_isPhone(context)) _searchFocus.requestFocus();
  }

  /// Enter in the search box: an exact barcode (keyboard-wedge scanners type
  /// the code and press Enter) or the only result is added to the cart.
  Future<void> _onSubmit(String v) async {
    await _submit(v);
    // Enter takes the focus away; the next scan or search needs it back.
    if (mounted && _query.isEmpty && v.trim().isNotEmpty) {
      _searchFocus.requestFocus();
    }
  }

  Future<void> _submit(String v) async {
    final s = context.services;
    // A pack's 2D code also holds the batch and expiry; only the product
    // matters here.
    final code = productCodeOf(v);
    if (code.isEmpty) return;
    final byCode = await s.sales.findByBarcode(code, today: s.today);
    if (!mounted) return;
    if (byCode != null) return _add(byCode);
    final results = await s.catalogue
        .watchMedicines(query: code, today: s.today)
        .first;
    if (!mounted) return;
    if (results.length == 1) return _add(results.single);
    if (results.isEmpty && RegExp(r'^\d{6,}$').hasMatch(code)) {
      final m = await resolveUnknownCode(context, code);
      if (m != null && mounted) {
        _search.clear();
        _onQuery('');
        await _add(m);
      }
    }
  }

  /// A code read by the camera. It stays in the search box when nothing
  /// matches, so the empty result explains itself.
  Future<void> _onCamera(String raw) async {
    final code = productCodeOf(raw);
    _search.text = code;
    _onQuery(code);
    await _submit(code);
    // Adding to the cart focuses the search box for the next USB scan; with
    // the camera that would only open the keyboard over the cart.
    if (mounted) _searchFocus.unfocus();
  }

  Future<void> _add(MedicineSummary m) async {
    if (m.isOut) {
      final alt = await _pickAlternative(m);
      if (alt == null) return;
      return _add(alt);
    }
    final s = context.services;
    final draft = await s.catalogue.medicine(m.id);
    final units = await s.catalogue.units(m.id);
    if (!mounted || draft == null || units.isEmpty) return;
    final unit = units.firstWhere(
      (u) => u.draft.isDefaultSale,
      orElse: () => units.last,
    );
    setState(() {
      _undo = null;
      final same = _entries.where(
        (e) => e.line.medicineId == m.id && e.line.unitId == unit.id,
      );
      if (same.isNotEmpty) {
        final e = same.first;
        e.line = e.line.copyWith(qty: e.line.qty + 1);
      } else {
        final e = _Entry(
          line: CartLine(
            medicineId: m.id,
            nameAr: draft.tradeNameAr,
            nameEn: draft.tradeNameEn,
            strength: draft.strength,
            unitId: unit.id,
            unit: unit.draft.saleUnit,
            qty: 1,
            price: unitPrice(draft.priceIqd, unit.draft),
          ),
          units: units,
          basePrice: draft.priceIqd,
          officialBase: draft.officialPriceIqd,
        )..setUnit(unit);
        _entries.add(e);
      }
    });
    _clearSearch();
  }

  Future<MedicineSummary?> _pickAlternative(MedicineSummary m) async {
    final s = context.services;
    final alts = await s.sales.alternatives(m.id, today: s.today);
    if (!mounted) return null;
    return showDialog<MedicineSummary>(
      context: context,
      builder: (c) => _AlternativesDialog(medicine: m, alternatives: alts),
    );
  }

  Future<void> _swap(_Entry e) async {
    final s = context.services;
    final summary =
        (await s.catalogue
                .watchMedicines(query: e.line.nameEn, today: s.today)
                .first)
            .where((x) => x.id == e.line.medicineId)
            .firstOrNull;
    final alts = await s.sales.alternatives(e.line.medicineId, today: s.today);
    if (!mounted || summary == null) return;
    final alt = await showDialog<MedicineSummary>(
      context: context,
      builder: (c) =>
          _AlternativesDialog(medicine: summary, alternatives: alts),
    );
    if (alt == null || !mounted) return;
    setState(() => _entries.remove(e));
    await _add(alt);
  }

  Future<void> _pickBatch(_Entry e) async {
    final l = context.l10n;
    final s = context.services;
    final batches = await s.catalogue.batches(
      e.line.medicineId,
      inStockOnly: true,
    );
    if (!mounted) return;
    final today = s.today;
    final picked = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.batchNo),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, ''),
            child: ListTile(
              leading: Icon(
                e.line.batchId == null
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text(l.batchAuto),
            ),
          ),
          for (final b in batches)
            if (!b.expiry.isBefore(today))
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, b.id),
                child: ListTile(
                  leading: Icon(
                    e.line.batchId == b.id
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                  ),
                  title: Text(c.fmt.code(b.batchNo)),
                  subtitle: Text(
                    '${expiryText(c, b.expiry, today)} · '
                    '${l.availableQty(c.fmt.number(b.stock.base))}',
                  ),
                ),
              ),
        ],
      ),
    );
    if (picked == null) return;
    setState(
      () => e.line = picked.isEmpty
          ? e.line.copyWith(clearBatch: true)
          : e.line.copyWith(batchId: picked),
    );
  }

  Future<void> _editPrice(_Entry e) async {
    final l = context.l10n;
    if (!context.services.user.canChangePrices) {
      context.toast(l.ownerOnly);
      return;
    }
    final v = await showDialog<int>(
      context: context,
      builder: (c) =>
          _NumberDialog(title: l.saleUnitPrice, initial: e.line.price.value),
    );
    if (v == null) return;
    setState(() => e.line = e.line.copyWith(price: Iqd(v)));
  }

  Future<void> _pickCustomer() async {
    final c = await showDialog<CustomerRef>(
      context: context,
      builder: (_) => const _CustomerPicker(),
    );
    if (c != null) setState(() => _customer = c);
  }

  SaleDraft get _draft => SaleDraft(
    lines: [for (final e in _entries) e.line],
    payment: _payment,
    customerId: _payment == PaymentMethod.account ? _customer?.id : null,
    discount: Iqd(parseWhole(_discount.text) ?? 0),
  );

  Future<void> _complete() async {
    final l = context.l10n;
    final s = context.services;
    final d = _draft;
    final problems = d.validate();
    if (problems.isNotEmpty) {
      context.toast(saleProblemText(l, problems.first));
      return;
    }
    if (d.aboveOfficial.isNotEmpty) {
      final ok = await confirm(
        context,
        message: l.aboveOfficialConfirm,
        confirmLabel: l.sellAnyway,
      );
      if (!ok || !mounted) return;
    }
    final c = _customer;
    if (d.payment == PaymentMethod.account &&
        c != null &&
        c.creditLimit != null &&
        c.creditLimit!.value > 0) {
      final owes = await s.sales.customerBalance(c.id) + d.total;
      if (!mounted) return;
      if (owes > c.creditLimit!) {
        final ok = await confirm(
          context,
          message: l.creditLimitConfirm(
            c.name,
            context.fmt.money(owes),
            context.fmt.money(c.creditLimit!),
          ),
          confirmLabel: l.sellAnyway,
        );
        if (!ok || !mounted) return;
      }
    }
    setState(() => _saving = true);
    // Closing the receipt gives the focus back to the field that had it, which
    // would reopen a phone's keyboard, even one closed with Back. With a
    // scanner the focus is kept for the next scan.
    if (_isPhone(context) && _keyboardUsed) {
      FocusManager.instance.primaryFocus?.unfocus();
      _keyboardUsed = false;
    }
    try {
      final id = await s.sales.commit(d, userId: s.userId, today: s.today);
      if (!mounted) return;
      final receipt = await s.sales.receipt(id);
      if (!mounted) return;
      final paid = Iqd(parseWhole(_received.text) ?? 0);
      final change = d.payment == PaymentMethod.cash && paid > d.total
          ? ' · ${l.changeDue}: ${context.fmt.money(paid - d.total)}'
          : '';
      setState(() {
        _undo = null;
        _entries.clear();
        _discount.clear();
        _received.clear();
        _payment = PaymentMethod.cash;
        _customer = null;
      });
      context.toast(
        '${l.saleSaved(context.fmt.code(receipt.receiptNo))}$change',
      );
      unawaited(_loadCommon());
      await showReceipt(context, id);
      if (mounted && !_isPhone(context)) _searchFocus.requestFocus();
    } on InsufficientStock catch (e) {
      if (!mounted) return;
      final entry = _entries.firstWhere(
        (x) => x.line.medicineId == e.medicineId,
      );
      context.toast(
        l.notEnoughStock(
          medicineName(context, entry.line.nameAr, entry.line.nameEn),
          '${context.fmt.number(e.available)} '
          '${unitLabel(l, entry.line.unit.name)}',
        ),
      );
    } catch (e) {
      if (mounted) context.toast(l.errorGeneric('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final search = _SearchPane(
      controller: _search,
      focus: _searchFocus,
      query: _query,
      results: _results,
      onChanged: _onQuery,
      onSubmitted: _onSubmit,
      onPick: _add,
      onClear: _clearSearch,
      onCamera: _onCamera,
      common: _common,
    );
    final cart = _CartPane(
      entries: _entries,
      draft: _draft,
      discount: _discount,
      received: _received,
      payment: _payment,
      customer: _customer,
      saving: _saving,
      onChanged: () => setState(() {}),
      onRemove: _remove,
      undo: _undo == null ? null : (text: _undo!.text, onUndo: _restore),
      onUnit: (e, u) => setState(() => e.setUnit(u)),
      onBatch: _pickBatch,
      onPrice: _editPrice,
      onSwap: _swap,
      onPayment: (p) => setState(() => _payment = p),
      onCustomer: _pickCustomer,
      onClear: _clearCart,
      onComplete: _complete,
    );
    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: search),
          const VerticalDivider(width: 1),
          SizedBox(width: 460, child: cart),
        ],
      );
    }
    return Column(
      children: [
        search.header(context),
        // Only where the cart still has room under it.
        if (_query.isEmpty &&
            _common.isNotEmpty &&
            MediaQuery.viewInsetsOf(context).bottom == 0 &&
            MediaQuery.sizeOf(context).height >= 600)
          search.commonStrip(context),
        const Divider(height: 1),
        Expanded(child: _query.isEmpty ? cart : search.list(context)),
      ],
    );
  }
}

String saleProblemText(AppLocalizations l, SaleProblem p) => switch (p) {
  SaleProblem.noLines => l.cartEmpty,
  SaleProblem.qtyPositive => l.problemQty,
  SaleProblem.priceNegative => l.problemPriceNegative,
  SaleProblem.discountRange => l.problemDiscount,
  SaleProblem.customerRequired => l.problemCustomer,
};

// ------------------------------------------------------------------ search

class _SearchPane extends StatelessWidget {
  const _SearchPane({
    required this.controller,
    required this.focus,
    required this.query,
    required this.results,
    required this.onChanged,
    required this.onSubmitted,
    required this.onPick,
    required this.onClear,
    required this.onCamera,
    required this.common,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final String query;
  final Stream<List<MedicineSummary>>? results;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<MedicineSummary> onPick;
  final VoidCallback onClear;
  final ValueChanged<String> onCamera;
  final List<CommonItem> common;

  Widget header(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: TextField(
      key: const Key('sell-search'),
      controller: controller,
      focusNode: focus,
      autofocus: !_isPhone(context),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.qr_code_scanner),
        hintText: _withKey(context.l10n.sellSearchHint, 'F2'),
        suffixIcon: query.isEmpty
            ? ScanButton.suffix(key: const Key('sell-camera'), onCode: onCamera)
            : IconButton(icon: const Icon(Icons.close), onPressed: onClear),
      ),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      header(context),
      Expanded(child: list(context)),
    ],
  );

  /// "Most sold" once there are sales to go by.
  String _commonTitle(BuildContext context) =>
      common.any((x) => x.timesSold > 0)
      ? context.l10n.mostSold
      : context.l10n.commonItems;

  /// One row of buttons, for screens with the cart under the search box.
  Widget commonStrip(BuildContext context) => SizedBox(
    height: 48 * (MediaQuery.textScalerOf(context).scale(16) / 16),
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      itemCount: common.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, i) {
        final m = common[i].medicine;
        return ActionChip(
          key: Key('common-${m.id}'),
          label: Text(
            '${medicineName(context, m.tradeNameAr, m.tradeNameEn)}  '
            '\u2066${m.strength}\u2069',
          ),
          onPressed: () => onPick(m),
        );
      },
    ),
  );

  /// Buttons in the space the results use while searching.
  Widget _commonGrid(BuildContext context) {
    final t = PmTheme.of(context).tokens;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(
              _commonTitle(context),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210 * scale,
              mainAxisExtent: 104 * scale,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: common.length,
            itemBuilder: (context, i) {
              final x = common[i];
              final m = x.medicine;
              return Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('common-${m.id}'),
                  onTap: () => onPick(m),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medicineName(context, m.tradeNameAr, m.tradeNameEn),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '\u2066${m.strength}\u2069',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: t.text2, fontSize: 13),
                        ),
                        const Spacer(),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${context.fmt.money(unitPrice(m.priceIqd, x.unit))}'
                            ' / ${unitLabel(context.l10n, x.unit.kind.name)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget list(BuildContext context) {
    final l = context.l10n;
    return results == null && common.isNotEmpty
        ? _commonGrid(context)
        : results == null
        ? EmptyState(icon: Icons.point_of_sale_outlined, title: l.cartEmpty)
        : StreamBuilder<List<MedicineSummary>>(
            stream: results,
            builder: (context, snap) {
              final items = snap.data ?? const <MedicineSummary>[];
              if (snap.hasData && items.isEmpty) {
                return EmptyState(icon: Icons.search_off, title: l.noResults);
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: items.length.clamp(0, 50),
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (c, i) =>
                    _ResultTile(m: items[i], onTap: () => onPick(items[i])),
              );
            },
          );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.m, required this.onTap});

  final MedicineSummary m;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: Key('result-${m.id}'),
        onTap: onTap,
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: medicineName(context, m.tradeNameAr, m.tradeNameEn),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: '  \u2066${m.strength}\u2069'),
            ],
          ),
        ),
        subtitle: Text(m.scientificName),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              l.pricePerBase(context.fmt.money(m.priceIqd), m.baseUnit),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            if (m.isOut)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusBadge(l.outOfStock, color: t.danger),
                  const SizedBox(width: 6),
                  Text(
                    l.showAlternatives,
                    style: TextStyle(color: t.info, fontSize: 12),
                  ),
                ],
              )
            else
              Text(
                stockText(context, m.stock, m.baseUnit, m.largestUnit),
                style: TextStyle(color: t.text2, fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ cart

class _CartPane extends StatefulWidget {
  const _CartPane({
    required this.entries,
    required this.draft,
    required this.discount,
    required this.received,
    required this.payment,
    required this.customer,
    required this.saving,
    required this.onChanged,
    required this.onRemove,
    required this.undo,
    required this.onUnit,
    required this.onBatch,
    required this.onPrice,
    required this.onSwap,
    required this.onPayment,
    required this.onCustomer,
    required this.onClear,
    required this.onComplete,
  });

  final List<_Entry> entries;
  final SaleDraft draft;
  final TextEditingController discount;
  final TextEditingController received;
  final PaymentMethod payment;
  final CustomerRef? customer;
  final bool saving;
  final VoidCallback onChanged;
  final ValueChanged<_Entry> onRemove;

  /// Shown above the lines after a removal.
  final ({String text, VoidCallback onUndo})? undo;
  final void Function(_Entry, StoredUnit) onUnit;
  final ValueChanged<_Entry> onBatch;
  final ValueChanged<_Entry> onPrice;
  final ValueChanged<_Entry> onSwap;
  final ValueChanged<PaymentMethod> onPayment;
  final VoidCallback onCustomer;
  final VoidCallback onClear;
  final VoidCallback onComplete;

  @override
  State<_CartPane> createState() => _CartPaneState();
}

class _CartPaneState extends State<_CartPane> {
  /// The payment details move between two places when the keyboard opens; the
  /// key keeps the discount field, and its focus, alive through the move.
  final _detailsKey = GlobalKey();

  bool get _calculates =>
      widget.payment == PaymentMethod.cash && widget.entries.isNotEmpty;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      // The change calculator needs room too.
      final needed = _calculates ? 660 : 480;
      final short = _isPhone(context) && box.maxHeight < needed * scale;
      return ColoredBox(
        color: PmTheme.of(context).tokens.surface,
        child: short ? _short(context, box.maxHeight) : _full(context),
      );
    },
  );

  /// Everything pinned under the cart lines.
  Widget _full(BuildContext context) => Column(
    children: [
      _header(context),
      ?_undoRow(context),
      Expanded(
        child: widget.entries.isEmpty
            ? _empty(context)
            : ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: widget.entries.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (_, i) => _tile(i),
              ),
      ),
      const Divider(height: 1),
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _details(context),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.total,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text(
                  context.fmt.money(widget.draft.total),
                  key: const Key('sale-total'),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('complete-sale'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: widget.saving || widget.entries.isEmpty
                  ? null
                  : widget.onComplete,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(_withKey(context.l10n.completeSale, 'F9')),
            ),
          ],
        ),
      ),
    ],
  );

  /// A phone with the keyboard open, or a small one: the details scroll with
  /// the cart lines, and only the total and the button stay in place.
  Widget _short(BuildContext context, double height) => Column(
    children: [
      Expanded(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(context),
              ?_undoRow(context),
              if (widget.entries.isEmpty) _empty(context),
              for (var i = 0; i < widget.entries.length; i++)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  child: _tile(i),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: _details(context),
              ),
            ],
          ),
        ),
      ),
      if (height >= 160) ...[
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.total),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.fmt.money(widget.draft.total),
                        key: const Key('sale-total'),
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
                  key: const Key('complete-sale'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: widget.saving || widget.entries.isEmpty
                      ? null
                      : widget.onComplete,
                  child: Text(
                    context.l10n.completeSale,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ],
  );

  Widget? _undoRow(BuildContext context) {
    final u = widget.undo;
    if (u == null) return null;
    final t = PmTheme.of(context).tokens;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsetsDirectional.only(start: 12),
      decoration: BoxDecoration(
        color: t.surface2,
        borderRadius: BorderRadius.circular(PmTheme.of(context).rSm),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              u.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.text2),
            ),
          ),
          TextButton.icon(
            key: const Key('cart-undo'),
            onPressed: u.onUndo,
            icon: const Icon(Icons.undo),
            label: Text(context.l10n.undo),
          ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context) => EmptyState(
    icon: Icons.shopping_basket_outlined,
    title: context.l10n.cartNone,
    // On a wide screen the search side says this already.
    hint: MediaQuery.sizeOf(context).width >= 1100
        ? null
        : context.l10n.cartEmpty,
  );

  Widget _tile(int i) {
    final e = widget.entries[i];
    return _CartTile(
      index: i,
      entry: e,
      onChanged: widget.onChanged,
      onRemove: () => widget.onRemove(e),
      onUnit: (u) => widget.onUnit(e, u),
      onBatch: () => widget.onBatch(e),
      onPrice: () => widget.onPrice(e),
      onSwap: () => widget.onSwap(e),
    );
  }

  Widget _header(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 4),
      child: Row(
        children: [
          Text(
            l.cart,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.entries.isEmpty
                  ? ''
                  : f.digits(l.itemsCount(widget.entries.length)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: t.text2),
            ),
          ),
          if (widget.entries.isNotEmpty)
            TextButton.icon(
              onPressed: widget.onClear,
              icon: const Icon(Icons.delete_sweep_outlined),
              label: Text(l.clearCart),
            ),
        ],
      ),
    );
  }

  /// Subtotal, discount, payment method and customer.
  Widget _details(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    return Column(
      key: _detailsKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The same as the total until there is a discount.
        if (!widget.draft.discount.isZero) ...[
          Row(
            children: [
              Expanded(child: Text(l.subtotal)),
              Text(f.money(widget.draft.subtotal)),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(child: Text(l.discount)),
            SizedBox(
              width: 140,
              child: TextField(
                key: const Key('discount'),
                controller: widget.discount,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.end,
                decoration: const InputDecoration(isDense: true),
                onChanged: (_) => widget.onChanged(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<PaymentMethod>(
          segments: [
            ButtonSegment(
              value: PaymentMethod.cash,
              icon: const Icon(Icons.payments_outlined),
              label: Text(l.payCash),
            ),
            ButtonSegment(
              value: PaymentMethod.account,
              icon: const Icon(Icons.person_outline),
              label: Text(l.payAccount),
            ),
            ButtonSegment(
              value: PaymentMethod.card,
              icon: const Icon(Icons.credit_card),
              label: Text(l.payCard),
            ),
          ],
          selected: {widget.payment},
          onSelectionChanged: (s) => widget.onPayment(s.first),
        ),
        if (_calculates) ...[
          const SizedBox(height: 10),
          _ChangeCalculator(
            total: widget.draft.total,
            received: widget.received,
            onChanged: widget.onChanged,
          ),
        ],
        if (widget.payment == PaymentMethod.account) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('pick-customer'),
            onPressed: widget.onCustomer,
            icon: const Icon(Icons.person_search_outlined),
            label: Text(widget.customer?.name ?? l.chooseCustomer),
          ),
        ],
      ],
    );
  }
}

/// What to give back when the customer hands over more than the price.
class _ChangeCalculator extends StatelessWidget {
  const _ChangeCalculator({
    required this.total,
    required this.received,
    required this.onChanged,
  });

  final Iqd total;
  final TextEditingController received;
  final VoidCallback onChanged;

  void _set(BuildContext context, int v) {
    received.text = context.fmt.digits('$v');
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final paid = parseWhole(received.text);
    final diff = paid == null ? null : Iqd(paid) - total;
    final short = diff != null && diff.isNegative;
    final color = diff == null ? t.text2 : (short ? t.danger : t.success);
    return Container(
      key: const Key('change-calculator'),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: diff == null ? t.surface2 : color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(PmTheme.of(context).rSm),
        border: Border.all(
          color: diff == null ? t.border : color.withValues(alpha: .5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('cash-received'),
                  controller: received,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: l.cashReceived,
                    suffixIcon: received.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              received.clear();
                              onChanged();
                            },
                          ),
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      short ? l.cashMissing : l.changeDue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: color, fontSize: 13),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        diff == null
                            ? '—'
                            : f.money(short ? Iqd(-diff.value) : diff),
                        key: const Key('change-due'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final v in likelyCash(total))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: ActionChip(
                      key: Key('cash-${v.value}'),
                      visualDensity: VisualDensity.compact,
                      label: Text(f.number(v.value)),
                      onPressed: () => _set(context, v.value),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({
    required this.index,
    required this.entry,
    required this.onChanged,
    required this.onRemove,
    required this.onUnit,
    required this.onBatch,
    required this.onPrice,
    required this.onSwap,
  });

  final int index;
  final _Entry entry;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final ValueChanged<StoredUnit> onUnit;
  final VoidCallback onBatch;
  final VoidCallback onPrice;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final line = entry.line;
    void setQty(int q) {
      if (q < 1) return;
      entry.line = line.copyWith(qty: q);
      onChanged();
    }

    // Thirty tablets are typed, not tapped thirty times.
    Future<void> typeQty() async {
      final v = await showDialog<int>(
        context: context,
        builder: (_) => _NumberDialog(title: l.quantity, initial: line.qty),
      );
      if (v != null) setQty(v);
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: medicineName(context, line.nameAr, line.nameEn),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(text: '  \u2066${line.strength}\u2069'),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  key: Key('line-menu-$index'),
                  onSelected: (v) => switch (v) {
                    'batch' => onBatch(),
                    'swap' => onSwap(),
                    _ => onRemove(),
                  },
                  itemBuilder: (c) => [
                    PopupMenuItem(value: 'batch', child: Text(l.batchNo)),
                    PopupMenuItem(value: 'swap', child: Text(l.swapLine)),
                    PopupMenuItem(value: 'remove', child: Text(l.removeLine)),
                  ],
                ),
              ],
            ),
            Row(
              children: [
                DropdownButton<String>(
                  key: Key('line-unit-$index'),
                  value: line.unitId,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final u in entry.units)
                      DropdownMenuItem(
                        value: u.id,
                        child: Text(unitLabel(l, u.draft.kind.name)),
                      ),
                  ],
                  onChanged: (id) =>
                      onUnit(entry.units.firstWhere((u) => u.id == id)),
                ),
                const Spacer(),
                IconButton(
                  key: Key('line-minus-$index'),
                  visualDensity: VisualDensity.compact,
                  // Taking away the last one removes the line; it can be
                  // undone.
                  tooltip: line.qty > 1 ? null : l.removeLine,
                  onPressed: line.qty > 1
                      ? () => setQty(line.qty - 1)
                      : onRemove,
                  icon: Icon(
                    line.qty > 1
                        ? Icons.remove_circle_outline
                        : Icons.delete_outline,
                  ),
                ),
                InkWell(
                  onTap: typeQty,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Text(
                      f.number(line.qty),
                      key: Key('line-qty-$index'),
                      style: TextStyle(
                        decoration: TextDecoration.underline,
                        decorationStyle: TextDecorationStyle.dotted,
                        decorationColor: t.text3,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: Key('line-plus-$index'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setQty(line.qty + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: InkWell(
                      key: Key('line-price-$index'),
                      onTap: onPrice,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          '${f.money(line.price)} / ${unitLabel(l, line.unit.name)}',
                          style: TextStyle(
                            color: t.text2,
                            decoration: TextDecoration.underline,
                            decorationStyle: TextDecorationStyle.dotted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (line.batchId != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.push_pin_outlined, size: 14, color: t.text3),
                ],
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: Text(
                    f.money(line.total),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (line.aboveOfficial)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: t.warning,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        l.aboveOfficial(f.money(line.officialPrice!)),
                        style: TextStyle(color: t.warning, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ dialogs

class _AlternativesDialog extends StatelessWidget {
  const _AlternativesDialog({
    required this.medicine,
    required this.alternatives,
  });

  final MedicineSummary medicine;
  final List<MedicineSummary> alternatives;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    return AlertDialog(
      title: Text(
        '${l.alternatives} · '
        '${medicineName(context, medicine.tradeNameAr, medicine.tradeNameEn)}',
      ),
      content: SizedBox(
        width: 480,
        child: alternatives.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(l.noAlternatives, style: TextStyle(color: t.text2)),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${medicine.scientificName} · \u2066${medicine.strength}\u2069 · '
                      '${medicine.form}',
                      style: TextStyle(color: t.text2),
                    ),
                  ),
                  for (final a in alternatives)
                    ListTile(
                      key: Key('alt-${a.id}'),
                      onTap: () => Navigator.pop(context, a),
                      title: Text(
                        medicineName(context, a.tradeNameAr, a.tradeNameEn),
                      ),
                      subtitle: Text(
                        stockText(context, a.stock, a.baseUnit, a.largestUnit),
                      ),
                      trailing: Text(
                        l.pricePerBase(
                          context.fmt.money(a.priceIqd),
                          a.baseUnit,
                        ),
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.close),
        ),
      ],
    );
  }
}

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.title, required this.initial});

  final String title;
  final int initial;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  // Selected, so typing replaces it.
  late final _c = TextEditingController(text: '${widget.initial}')
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: '${widget.initial}'.length,
    );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _ok() {
    final v = parseWhole(_c.text);
    if (v == null || v < 0) return;
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('number-input'),
        controller: _c,
        autofocus: true,
        keyboardType: TextInputType.number,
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

class _CustomerPicker extends StatefulWidget {
  const _CustomerPicker();

  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  late Future<List<CustomerRef>> _list;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  bool _adding = false;
  String _q = '';
  String _raw = '';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_name.text.trim().isEmpty) return;
    final c = await context.services.sales.addCustomer(
      _name.text,
      phone: _phone.text,
    );
    if (mounted) Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_adding) {
      return AlertDialog(
        title: Text(l.addCustomer),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('customer-name'),
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: l.customerName),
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
            onPressed: () => setState(() => _adding = false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('customer-save'),
            onPressed: _add,
            child: Text(l.save),
          ),
        ],
      );
    }
    return AlertDialog(
      title: Text(l.chooseCustomer),
      content: SizedBox(
        width: 420,
        height: 400,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l.searchHint,
              ),
              onChanged: (v) => setState(() {
                _raw = v.trim();
                _q = normalizeSearch(v);
              }),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<CustomerRef>>(
                future: _list,
                builder: (c, snap) {
                  final all = snap.data ?? const <CustomerRef>[];
                  final items = [
                    for (final x in all)
                      if (_q.isEmpty ||
                          normalizeSearch(x.name).contains(_q) ||
                          (x.phone ?? '').contains(_q))
                        x,
                  ];
                  return ListView(
                    children: [
                      for (final x in items)
                        ListTile(
                          onTap: () => Navigator.pop(context, x),
                          leading: const Icon(Icons.person_outline),
                          title: Text(x.name),
                          subtitle: x.phone == null
                              ? null
                              : Text(
                                  x.phone!,
                                  textDirection: TextDirection.ltr,
                                ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          key: const Key('customer-add'),
          onPressed: () => setState(() {
            _adding = true;
            _name.text = _raw;
          }),
          icon: const Icon(Icons.person_add_alt),
          label: Text(l.addCustomer),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
      ],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list = context.services.sales.customers();
  }
}
