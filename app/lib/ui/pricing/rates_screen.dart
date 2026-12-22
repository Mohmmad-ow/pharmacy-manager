import 'package:material_ui/material_ui.dart';

import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Exchange-rate repricing (F05): enter the new dollar rate, review the
/// suggested prices, keep or apply each one.
class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});

  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  List<RepriceItem>? _items;
  final _picked = <String>{};
  bool _onlyUsd = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final r = await context.services.pricing.currentRate();
      if (r != null && mounted) {
        _old.text = formatHundredths(r.iqdPerUsdX100);
      }
    });
  }

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    super.dispose();
  }

  ({ExchangeRate from, ExchangeRate to})? get _rates {
    final a = parseHundredths(_old.text);
    final b = parseHundredths(_new.text);
    if (a == null || b == null || a <= 0 || b <= 0) return null;
    return (from: ExchangeRate(a), to: ExchangeRate(b));
  }

  Future<void> _suggest() async {
    final r = _rates;
    if (r == null) {
      context.toast(context.l10n.problemRate);
      return;
    }
    final items = await context.services.pricing.candidates(r.from, r.to);
    if (!mounted) return;
    setState(() {
      _items = items;
      _picked
        ..clear()
        ..addAll([
          for (final i in items)
            if (i.boughtInUsd && i.suggested != i.oldPrice) i.medicineId,
        ]);
    });
  }

  Future<void> _apply() async {
    final r = _rates;
    final items = _items;
    if (r == null || items == null) return;
    final s = context.services;
    setState(() => _saving = true);
    try {
      await s.pricing.apply(r.from, r.to, {
        for (final i in items)
          if (_picked.contains(i.medicineId)) i.medicineId: i.suggested,
      }, userId: s.userId);
      if (!mounted) return;
      context.toast(context.l10n.pricesApplied);
      Navigator.pop(context);
    } catch (e) {
      if (mounted) context.toast(context.l10n.errorGeneric('$e'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final items = [
      for (final i in _items ?? const <RepriceItem>[])
        if (!_onlyUsd || i.boughtInUsd) i,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l.ratesTitle)),
      bottomNavigationBar: _items == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton(
                  key: const Key('apply-prices'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: _saving ? null : _apply,
                  child: Text(f.digits(l.applyPrices(_picked.length))),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReadableWidth(
            maxWidth: 760,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.ratesHelp, style: TextStyle(color: t.text2)),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        SizedBox(
                          width: 220,
                          child: TextField(
                            key: const Key('old-rate'),
                            controller: _old,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(labelText: l.oldRate),
                          ),
                        ),
                        SizedBox(
                          width: 220,
                          child: TextField(
                            key: const Key('new-rate'),
                            controller: _new,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(labelText: l.newRate),
                            onSubmitted: (_) => _suggest(),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          key: const Key('suggest-prices'),
                          onPressed: _suggest,
                          icon: const Icon(Icons.auto_fix_high_outlined),
                          label: Text(l.suggestPrices),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_items != null) ...[
            const SizedBox(height: 8),
            ReadableWidth(
              maxWidth: 760,
              child: SwitchListTile(
                title: Text(l.onlyUsd),
                value: _onlyUsd,
                onChanged: (v) => setState(() => _onlyUsd = v),
              ),
            ),
            ReadableWidth(
              maxWidth: 760,
              child: Card(
                child: Column(
                  children: [
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l.noResults),
                      ),
                    for (final i in items)
                      CheckboxListTile(
                        key: Key('reprice-${i.medicineId}'),
                        value: _picked.contains(i.medicineId),
                        onChanged: (v) => setState(
                          () => v == true
                              ? _picked.add(i.medicineId)
                              : _picked.remove(i.medicineId),
                        ),
                        title: Text(
                          '${medicineName(context, i.nameAr, i.nameEn)} '
                          '\u2066${i.strength}\u2069',
                        ),
                        subtitle: i.boughtInUsd
                            ? Text(
                                l.boughtInUsd,
                                style: TextStyle(color: t.info, fontSize: 12),
                              )
                            : null,
                        secondary: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: f.money(i.oldPrice),
                                style: TextStyle(color: t.text3),
                              ),
                              const TextSpan(text: '  →  '),
                              TextSpan(
                                text: f.money(i.suggested),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
