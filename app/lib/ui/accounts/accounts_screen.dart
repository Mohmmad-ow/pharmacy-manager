import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/accounts/accounts.dart';
import '../../domain/money/money.dart';
import '../../domain/stock/movement.dart';
import '../common/common.dart';
import '../format/format.dart';
import '../l10n/app_localizations.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Suppliers and customers with their balances (F09, F10).
class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key, this.initialType = PartyType.supplier});

  final PartyType initialType;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return DefaultTabController(
      length: 2,
      initialIndex: initialType == PartyType.customer ? 1 : 0,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(
                key: const Key('tab-suppliers'),
                icon: const Icon(Icons.local_shipping_outlined),
                text: l.tabSuppliers,
              ),
              Tab(
                key: const Key('tab-customers'),
                icon: const Icon(Icons.people_outline),
                text: l.tabCustomers,
              ),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _PartyList(type: PartyType.supplier),
                _PartyList(type: PartyType.customer),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Balance" text and colour: what is owed, settled, or in credit.
({String text, Color? color}) balanceText(BuildContext c, PartySummary p) {
  final t = PmTheme.of(c).tokens;
  final f = c.fmt;
  if (p.balance.isZero) return (text: c.l10n.settled, color: t.success);
  if (p.balance.isNegative) {
    return (text: '${c.l10n.inCredit} ${f.money(-p.balance)}', color: t.info);
  }
  return (
    text: f.money(p.balance),
    color: p.type == PartyType.customer ? t.danger : t.warning,
  );
}

class _PartyList extends StatefulWidget {
  const _PartyList({required this.type});

  final PartyType type;

  @override
  State<_PartyList> createState() => _PartyListState();
}

class _PartyListState extends State<_PartyList>
    with AutomaticKeepAliveClientMixin {
  String _q = '';

  @override
  bool get wantKeepAlive => true;

  bool get _suppliers => widget.type == PartyType.supplier;

  Future<void> _add() async {
    final id = await showPartyForm(context, type: widget.type);
    if (id == null || !mounted) return;
    await openParty(context, widget.type, id);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l = context.l10n;
    final s = context.services;
    final t = PmTheme.of(context).tokens;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: Key(_suppliers ? 'add-supplier' : 'add-customer'),
        heroTag: 'add-${widget.type.name}',
        onPressed: _add,
        icon: const Icon(Icons.person_add_alt),
        label: Text(_suppliers ? l.addSupplier : l.addCustomer),
      ),
      body: StreamBuilder<List<PartySummary>>(
        stream: s.accounts.watchParties(widget.type, query: _q),
        builder: (context, snap) {
          final items = snap.data ?? const <PartySummary>[];
          final owed = Iqd.sum(
            items.where((p) => !p.balance.isNegative).map((p) => p.balance),
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              ReadableWidth(
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: Key('search-${widget.type.name}'),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: l.searchParties,
                        ),
                        onChanged: (v) => setState(() => _q = v),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Kpi(
                      label: _suppliers ? l.owedToSuppliers : l.customersOwe,
                      value: context.fmt.money(owed),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (snap.hasData && items.isEmpty)
                EmptyState(
                  icon: _suppliers
                      ? Icons.local_shipping_outlined
                      : Icons.people_outline,
                  title: _q.isNotEmpty
                      ? l.noResults
                      : (_suppliers ? l.noSuppliers : l.noCustomers),
                ),
              for (final p in items)
                ReadableWidth(
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      key: Key('party-${p.id}'),
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .secondaryContainer,
                        foregroundColor: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer,
                        child: Text(p.name.characters.first),
                      ),
                      title: Text(p.name),
                      subtitle: Text(
                        [
                          if (p.phone != null) context.fmt.code(p.phone!),
                          p.lastPaymentAt == null
                              ? l.noPayments
                              : l.lastPaymentOn(
                                  context.fmt.date(p.lastPaymentAt!),
                                ),
                        ].join(' · '),
                        style: TextStyle(color: t.text2),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Builder(
                            builder: (c) {
                              final b = balanceText(c, p);
                              return Text(
                                b.text,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: b.color,
                                ),
                              );
                            },
                          ),
                          if (p.overLimit) ...[
                            const SizedBox(height: 4),
                            StatusBadge(l.overLimit, color: t.danger),
                          ],
                        ],
                      ),
                      onTap: () => openParty(context, p.type, p.id),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

Future<void> openParty(BuildContext context, PartyType type, String id) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PartyDetailScreen(type: type, id: id),
      ),
    );

/// A supplier's or customer's balance, statement and payments.
class PartyDetailScreen extends StatefulWidget {
  const PartyDetailScreen({super.key, required this.type, required this.id});

  final PartyType type;
  final String id;

  @override
  State<PartyDetailScreen> createState() => _PartyDetailScreenState();
}

class _PartyDetailScreenState extends State<PartyDetailScreen> {
  PartySummary? _party;
  List<StatementEntry> _statement = const [];
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _reload();
    }
  }

  Future<void> _reload() async {
    final s = context.services;
    final p = await s.accounts.party(widget.type, widget.id);
    final st = await s.accounts.statement(widget.type, widget.id);
    if (mounted) {
      setState(() {
        _party = p;
        _statement = st;
      });
    }
  }

  Future<void> _pay() async {
    final p = _party!;
    final r = await showDialog<_PaymentEntry>(
      context: context,
      builder: (_) => _PaymentDialog(party: p),
    );
    if (r == null || !mounted) return;
    final s = context.services;
    await s.accounts.recordPayment(
      p.type,
      p.id,
      r.amount,
      method: r.method,
      note: r.note,
      userId: s.userId,
    );
    if (!mounted) return;
    context.toast(context.l10n.paymentSaved);
    await _reload();
  }

  Future<void> _edit() async {
    await showPartyForm(context, type: widget.type, existing: _party);
    if (mounted) await _reload();
  }

  Future<void> _remind() async {
    final l = context.l10n;
    final p = _party!;
    if (p.phone == null) {
      context.toast(l.noPhone);
      return;
    }
    final pharmacy = await context.services.pharmacyName();
    final link = whatsappLink(
      p.phone!,
      reminderMessage(
        customerName: p.name,
        balance: p.balance,
        pharmacyName: pharmacy,
      ),
    );
    if (!mounted) return;
    if (link == null) {
      context.toast(l.noPhone);
      return;
    }
    final ok = await launchUrl(
      link,
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!ok && mounted) context.toast(l.whatsappFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final p = _party;
    final supplier = widget.type == PartyType.supplier;
    return Scaffold(
      appBar: AppBar(
        title: Text(p?.name ?? ''),
        actions: [
          if (p != null)
            IconButton(
              key: const Key('edit-party'),
              tooltip: l.editDetails,
              icon: const Icon(Icons.edit_outlined),
              onPressed: _edit,
            ),
        ],
      ),
      floatingActionButton: p == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('record-payment'),
              onPressed: _pay,
              icon: const Icon(Icons.payments_outlined),
              label: Text(supplier ? l.paySupplier : l.receivePayment),
            ),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                ReadableWidth(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 32,
                        runSpacing: 16,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        children: [
                          Builder(
                            builder: (c) {
                              final b = balanceText(c, p);
                              return Kpi(
                                key: const Key('party-balance'),
                                label: l.balance,
                                value: b.text,
                                color: b.color,
                              );
                            },
                          ),
                          if (p.creditLimit != null)
                            Kpi(
                              label: l.creditLimit,
                              value: f.money(p.creditLimit!),
                              color: p.overLimit ? t.danger : null,
                            ),
                          if (p.phone != null)
                            Kpi(label: l.phone, value: f.code(p.phone!)),
                          if (!supplier && p.balance.value > 0)
                            FilledButton.tonalIcon(
                              key: const Key('whatsapp-reminder'),
                              onPressed: _remind,
                              icon: const Icon(Icons.chat_outlined),
                              label: Text(l.sendReminder),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (p.note != null) ...[
                  const SizedBox(height: 8),
                  ReadableWidth(
                    child: Text(p.note!, style: TextStyle(color: t.text2)),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  l.statement,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                if (_statement.isEmpty)
                  EmptyState(icon: Icons.receipt_long, title: l.noStatement),
                for (final e in _statement.reversed)
                  ReadableWidth(
                    child: Card(
                      child: ListTile(
                        leading: Icon(_icon(e.kind)),
                        title: Text(f.digits(statementTitle(l, e))),
                        subtitle: Text(
                          [
                            f.date(e.at),
                            if (e.method != null)
                              e.method == PayMethod.cash
                                  ? l.methodCash
                                  : l.methodTransfer,
                            if (e.note != null) e.note!,
                          ].join(' · '),
                          style: TextStyle(color: t.text2),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${e.amount.isNegative ? '−' : '+'} '
                              '${f.money(e.amount.isNegative ? -e.amount : e.amount)}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: e.amount.isNegative ? t.success : null,
                              ),
                            ),
                            Text(
                              f.money(e.balanceAfter),
                              style: TextStyle(color: t.text3, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  static IconData _icon(StatementKind k) => switch (k) {
    StatementKind.purchase => Icons.local_shipping_outlined,
    StatementKind.saleOnAccount => Icons.point_of_sale,
    StatementKind.returned => Icons.undo,
    StatementKind.payment => Icons.payments_outlined,
    StatementKind.adjust => Icons.tune,
  };
}

String statementTitle(AppLocalizations l, StatementEntry e) => switch (e.kind) {
  StatementKind.purchase => l.stPurchase(e.reference ?? ''),
  StatementKind.saleOnAccount => l.stSaleOnAccount(e.reference ?? ''),
  StatementKind.returned => l.stReturned(e.reference ?? ''),
  StatementKind.payment => l.stPayment,
  StatementKind.adjust => l.stAdjust,
};

class _PaymentEntry {
  const _PaymentEntry(this.amount, this.method, this.note);
  final Iqd amount;
  final PayMethod method;
  final String? note;
}

class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog({required this.party});

  final PartySummary party;

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  late final _amount = TextEditingController(
    text: widget.party.balance.value > 0 ? '${widget.party.balance.value}' : '',
  );
  final _note = TextEditingController();
  PayMethod _method = PayMethod.cash;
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
    Navigator.pop(context, _PaymentEntry(Iqd(v), _method, _note.text));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final supplier = widget.party.type == PartyType.supplier;
    return AlertDialog(
      title: Text(supplier ? l.paySupplier : l.receivePayment),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${l.balance}: ${context.fmt.money(widget.party.balance)}'),
            const SizedBox(height: 12),
            TextField(
              key: const Key('payment-amount'),
              controller: _amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l.amount,
                errorText: _error,
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 12),
            SegmentedButton<PayMethod>(
              segments: [
                ButtonSegment(value: PayMethod.cash, label: Text(l.methodCash)),
                ButtonSegment(
                  value: PayMethod.transfer,
                  label: Text(l.methodTransfer),
                ),
              ],
              selected: {_method},
              onSelectionChanged: (s) => setState(() => _method = s.first),
            ),
            const SizedBox(height: 12),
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
          key: const Key('payment-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Adds or edits a supplier or customer. Returns the ID, or null.
Future<String?> showPartyForm(
  BuildContext context, {
  required PartyType type,
  PartySummary? existing,
}) => showDialog<String>(
  context: context,
  builder: (_) => _PartyForm(type: type, existing: existing),
);

class _PartyForm extends StatefulWidget {
  const _PartyForm({required this.type, this.existing});

  final PartyType type;
  final PartySummary? existing;

  @override
  State<_PartyForm> createState() => _PartyFormState();
}

class _PartyFormState extends State<_PartyForm> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _note = TextEditingController(text: widget.existing?.note);
  late final _limit = TextEditingController(
    text: widget.existing?.creditLimit?.value.toString() ?? '',
  );
  late String _kind = widget.existing?.kind ?? 'wholesaler';
  String? _error;

  bool get _supplier => widget.type == PartyType.supplier;

  @override
  void dispose() {
    for (final c in [_name, _phone, _note, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l.problemName);
      return;
    }
    final s = context.services;
    final limit = parseWhole(_limit.text);
    final id = await s.accounts.saveParty(
      PartyDraft(
        type: widget.type,
        id: widget.existing?.id,
        name: _name.text,
        phone: _phone.text,
        note: _note.text,
        kind: _supplier ? _kind : null,
        creditLimit: limit == null ? null : Iqd(limit),
      ),
      userId: s.userId,
    );
    if (mounted) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(
        widget.existing != null
            ? l.editDetails
            : (_supplier ? l.addSupplier : l.addCustomer),
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('party-name'),
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: l.name, errorText: _error),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('party-phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: l.phone),
            ),
            const SizedBox(height: 12),
            if (_supplier)
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'wholesaler',
                    label: Text(l.kindWholesaler),
                  ),
                  ButtonSegment(value: 'company', label: Text(l.kindCompany)),
                  ButtonSegment(value: 'other', label: Text(l.kindOther)),
                ],
                selected: {_kind},
                onSelectionChanged: (s) => setState(() => _kind = s.first),
              )
            else
              TextField(
                key: const Key('party-limit'),
                controller: _limit,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l.creditLimit,
                  helperText: l.creditLimitHint,
                ),
              ),
            const SizedBox(height: 12),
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
          key: const Key('party-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}
