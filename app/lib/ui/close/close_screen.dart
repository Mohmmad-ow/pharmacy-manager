import 'package:material_ui/material_ui.dart';

import '../../domain/close/day_close.dart';
import '../../domain/money/money.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../l10n/app_localizations.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

String expenseKindText(AppLocalizations l, ExpenseKind k) => switch (k) {
  ExpenseKind.rent => l.expRent,
  ExpenseKind.salary => l.expSalary,
  ExpenseKind.generator => l.expGenerator,
  ExpenseKind.electricity => l.expElectricity,
  ExpenseKind.other => l.expOther,
};

/// "14:05" in the user's digits, local time.
String clockTime(BuildContext c, DateTime utc) {
  final t = utc.toLocal();
  return c.fmt.digits(
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
  );
}

/// Today's expenses, totals and the close (F11).
class CloseScreen extends StatefulWidget {
  const CloseScreen({super.key});

  @override
  State<CloseScreen> createState() => _CloseScreenState();
}

class _CloseScreenState extends State<CloseScreen> {
  final _counted = TextEditingController();
  final _note = TextEditingController();
  DayCloseRecord? _closed;
  List<DayCloseRecord> _recent = const [];
  bool _loaded = false;
  bool _saving = false;
  late Stream<DaySummary> _summary;
  late Stream<List<ExpenseRecord>> _expenseStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final s = context.services;
      _summary = s.closes.watchSummary(s.today);
      _expenseStream = s.closes.watchExpenses(s.today);
      _reload();
    }
  }

  @override
  void dispose() {
    _counted.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final s = context.services;
    final c = await s.closes.closeOf(s.today);
    final r = await s.closes.recentCloses(limit: 7);
    if (mounted) {
      setState(() {
        _closed = c;
        _recent = r;
      });
    }
  }

  Future<void> _addExpense() async {
    final d = await showDialog<ExpenseDraft>(
      context: context,
      builder: (_) => _ExpenseDialog(day: context.services.today),
    );
    if (d == null || !mounted) return;
    final s = context.services;
    await s.closes.addExpense(d, userId: s.userId);
  }

  Future<void> _close(DaySummary sum) async {
    final l = context.l10n;
    final f = context.fmt;
    final s = context.services;
    final counted = parseWhole(_counted.text);
    if (counted == null || counted < 0) {
      context.toast(l.invalidNumber);
      return;
    }
    final ok = await confirm(
      context,
      message: l.closeDayConfirm(f.date(s.today), f.money(Iqd(counted))),
      confirmLabel: l.closeDay,
    );
    if (!ok || !mounted) return;
    setState(() => _saving = true);
    try {
      await s.closes.close(
        s.today,
        Iqd(counted),
        note: _note.text,
        userId: s.userId,
      );
      if (!mounted) return;
      final backup = s.backups?.lastStatus.value;
      context.toast(
        s.backups == null
            ? l.closeSaved
            : backup?.ok == true
            ? l.closeSavedBackup
            : l.closeSavedBackupFailed,
      );
      await _reload();
    } on StateError {
      await _reload();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    return StreamBuilder<DaySummary>(
      stream: _summary,
      builder: (context, snap) {
        final sum = snap.data;
        if (sum == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final left = [_totals(sum), const SizedBox(height: 12), _expenses()];
        final right = [_closeCard(sum), const SizedBox(height: 12), _history()];
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: left,
                ),
              ),
              SizedBox(
                width: 420,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: right,
                ),
              ),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [...left, const SizedBox(height: 12), ...right],
        );
      },
    );
  }

  Widget _row(
    String label,
    Iqd v, {
    bool strong = false,
    Color? color,
    Key? key,
  }) {
    final style = TextStyle(
      fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
      color: color,
      fontSize: strong ? 16 : null,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: strong ? style : null)),
          Text(context.fmt.money(v), key: key, style: style),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Card(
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
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    ),
  );

  Widget _totals(DaySummary d) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final owner = context.services.user.canSeeProfit;
    return _section('${l.dayTotals} · ${context.fmt.date(d.day)}', [
      Text(
        context.fmt.digits(l.salesCount(d.saleCount)),
        style: TextStyle(color: t.text2),
      ),
      const SizedBox(height: 4),
      _row(l.salesCash, d.cashSales),
      _row(l.salesCard, d.cardSales),
      _row(l.salesAccount, d.accountSales),
      if (!d.discounts.isZero) _row(l.discount, -d.discounts),
      if (!d.refunds.isZero) _row(l.refundsLabel, -d.refunds),
      _row(l.netSales, d.netSales, strong: true, key: const Key('net-sales')),
      const Divider(),
      Text(l.cashDrawer, style: TextStyle(color: t.text2)),
      _row(l.salesCash, d.cashSales),
      if (!d.cashRefunds.isZero) _row(l.refundsLabel, -d.cashRefunds),
      if (!d.customerPaymentsCash.isZero)
        _row(l.customerPayments, d.customerPaymentsCash),
      if (!d.supplierPaymentsCash.isZero)
        _row(l.supplierPayments, -d.supplierPaymentsCash),
      if (!d.expensesCash.isZero) _row(l.expenses, -d.expensesCash),
      _row(
        l.expectedCash,
        d.expectedCash,
        strong: true,
        key: const Key('expected-cash'),
      ),
      if (owner) ...[
        const Divider(),
        _row(l.costOfGoods, -(d.costOfSales - d.costOfReturns)),
        _row(l.grossProfit, d.grossProfit),
        _row(l.expenses, -d.expenses),
        _row(
          l.netProfit,
          d.netProfit,
          strong: true,
          color: d.netProfit.isNegative ? t.danger : t.success,
          key: const Key('net-profit'),
        ),
      ],
    ]);
  }

  Widget _expenses() {
    final l = context.l10n;
    final s = context.services;
    final t = PmTheme.of(context).tokens;
    return _section(l.expenses, [
      StreamBuilder<List<ExpenseRecord>>(
        stream: _expenseStream,
        builder: (context, snap) {
          final items = snap.data ?? const <ExpenseRecord>[];
          if (items.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(l.noExpenses, style: TextStyle(color: t.text3)),
            );
          }
          return Column(
            children: [
              for (final e in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(expenseKindText(l, e.kind)),
                  subtitle: Text(
                    [
                      if (e.fromCash) l.fromCash,
                      if (e.note != null) e.note!,
                    ].join(' · '),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.fmt.money(e.amount)),
                      if (_closed == null)
                        IconButton(
                          tooltip: l.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () =>
                              s.closes.deleteExpense(e.id, userId: s.userId),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          key: const Key('add-expense'),
          onPressed: _addExpense,
          icon: const Icon(Icons.add),
          label: Text(l.addExpense),
        ),
      ),
    ]);
  }

  Widget _closeCard(DaySummary sum) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final c = _closed;
    if (c != null) {
      final diff = c.difference;
      return _section(l.dayClosed, [
        Text(l.dayClosedAt(clockTime(context, c.closedAt))),
        const SizedBox(height: 8),
        _row(l.expectedCash, c.expected),
        _row(l.countedCash, c.counted),
        _row(
          diff.isZero
              ? l.difference
              : '${l.difference} (${diff.isNegative ? l.cashShort : l.cashOver})',
          diff,
          strong: true,
          color: diff.isZero
              ? t.success
              : (diff.isNegative ? t.danger : t.info),
          key: const Key('close-difference'),
        ),
        if (c.note != null) Text(c.note!, style: TextStyle(color: t.text2)),
      ]);
    }
    final counted = parseWhole(_counted.text);
    final diff = counted == null ? null : Iqd(counted) - sum.expectedCash;
    return _section(l.closeDay, [
      _row(l.expectedCash, sum.expectedCash),
      const SizedBox(height: 8),
      TextField(
        key: const Key('counted-cash'),
        controller: _counted,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: l.countedCash),
        onChanged: (_) => setState(() {}),
      ),
      if (diff != null) ...[
        const SizedBox(height: 8),
        _row(
          l.difference,
          diff,
          color: diff.isZero
              ? t.success
              : (diff.isNegative ? t.danger : t.info),
        ),
      ],
      const SizedBox(height: 8),
      TextField(
        controller: _note,
        decoration: InputDecoration(labelText: l.note),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const Key('close-day'),
        onPressed: _saving ? null : () => _close(sum),
        icon: const Icon(Icons.lock_clock),
        label: Text(l.closeDay),
      ),
      const SizedBox(height: 4),
      Text(
        f.digits(l.salesCount(sum.saleCount)),
        style: TextStyle(color: t.text3),
      ),
    ]);
  }

  Widget _history() {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    if (_recent.isEmpty) return const SizedBox.shrink();
    return _section(l.recentCloses, [
      for (final r in _recent)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(f.date(r.day)),
          subtitle: Text('${l.netSales}: ${f.money(r.summary.netSales)}'),
          trailing: Text(
            f.money(r.difference),
            style: TextStyle(
              color: r.difference.isZero
                  ? t.success
                  : (r.difference.isNegative ? t.danger : t.info),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
    ]);
  }
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.day});

  final DateTime day;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseKind _kind = ExpenseKind.generator;
  bool _fromCash = true;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    final v = parseWhole(_amount.text);
    if (v == null || v <= 0) {
      setState(() => _error = context.l10n.problemAmount);
      return;
    }
    Navigator.pop(
      context,
      ExpenseDraft(
        kind: _kind,
        amount: Iqd(v),
        day: widget.day,
        note: _note.text,
        fromCash: _fromCash,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.addExpense),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in ExpenseKind.values)
                  ChoiceChip(
                    key: Key('expense-${k.name}'),
                    label: Text(expenseKindText(l, k)),
                    selected: _kind == k,
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('expense-amount'),
              controller: _amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l.amount,
                errorText: _error,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.fromCash),
              value: _fromCash,
              onChanged: (v) => setState(() => _fromCash = v),
            ),
            TextField(
              controller: _note,
              decoration: InputDecoration(labelText: l.note),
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
          key: const Key('expense-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
