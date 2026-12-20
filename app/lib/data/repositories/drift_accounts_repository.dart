import 'package:drift/drift.dart';

import '../../domain/accounts/accounts.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../../domain/stock/movement.dart';
import '../db/app_database.dart';

/// Supplier and customer balances come only from money movements; this
/// repository adds the party details, statements and payments (F09, F10).
class DriftAccountsRepository implements AccountsRepository {
  DriftAccountsRepository(
    this._db,
    this._ctx,
    this._movements, {
    UlidGenerator? ids,
  }) : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final MovementRepository _movements;
  final UlidGenerator _ids;

  String _table(PartyType t) =>
      t == PartyType.supplier ? 'suppliers' : 'customers';

  Set<ResultSetImplementation<dynamic, dynamic>> _reads(PartyType t) => {
    t == PartyType.supplier ? _db.suppliers : _db.customers,
    _db.movements,
    _db.payments,
  };

  String _select(PartyType t) =>
      '''
SELECT p.*, COALESCE(b.amount_iqd, 0) AS balance,
  (SELECT x.created_at FROM payments x
     WHERE x.party_type = '${t.name}' AND x.party_id = p.id AND x.deleted_at IS NULL
     ORDER BY x.created_at DESC LIMIT 1) AS last_at,
  (SELECT x.amount_iqd FROM payments x
     WHERE x.party_type = '${t.name}' AND x.party_id = p.id AND x.deleted_at IS NULL
     ORDER BY x.created_at DESC LIMIT 1) AS last_amount
FROM ${_table(t)} p
LEFT JOIN party_balances b ON b.party_type = '${t.name}' AND b.party_id = p.id
WHERE p.deleted_at IS NULL
''';

  PartySummary _row(PartyType t, QueryRow r) {
    final lastAt = r.read<int?>('last_at');
    final lastAmount = r.read<int?>('last_amount');
    final limit = t == PartyType.customer
        ? r.read<int?>('credit_limit_iqd')
        : null;
    return PartySummary(
      type: t,
      id: r.read<String>('id'),
      name: r.read<String>('name'),
      phone: r.read<String?>('phone'),
      note: r.read<String?>('note'),
      kind: t == PartyType.supplier ? r.read<String>('kind') : null,
      creditLimit: limit == null ? null : Iqd(limit),
      balance: Iqd(r.read<int>('balance')),
      lastPaymentAt: lastAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastAt, isUtc: true),
      lastPayment: lastAmount == null ? null : Iqd(lastAmount),
    );
  }

  @override
  Stream<List<PartySummary>> watchParties(PartyType type, {String query = ''}) {
    final q = normalizeSearch(query);
    return _db
        .customSelect(
          '${_select(type)} ORDER BY balance DESC, p.name COLLATE NOCASE',
          readsFrom: _reads(type),
        )
        .watch()
        .map(
          (rows) => [
            for (final r in rows)
              if (q.isEmpty ||
                  normalizeSearch(r.read<String>('name')).contains(q) ||
                  (r.read<String?>('phone') ?? '').contains(q))
                _row(type, r),
          ],
        );
  }

  @override
  Future<PartySummary?> party(PartyType type, String id) async {
    final rows = await _db
        .customSelect(
          '${_select(type)} AND p.id = ?',
          variables: [Variable.withString(id)],
          readsFrom: _reads(type),
        )
        .get();
    return rows.isEmpty ? null : _row(type, rows.first);
  }

  @override
  Future<String> saveParty(PartyDraft d, {required String userId}) async {
    final name = d.name.trim();
    if (name.isEmpty) throw ArgumentError('Name is required');
    final phone = _blankToNull(d.phone);
    final note = _blankToNull(d.note);
    final now = _ctx.nowMillis();
    if (d.type == PartyType.supplier) {
      if (d.id == null) {
        final id = _ids.next();
        await _db
            .into(_db.suppliers)
            .insert(
              SuppliersCompanion.insert(
                id: id,
                pharmacyId: _ctx.pharmacyId,
                deviceId: _ctx.deviceId,
                createdAt: now,
                updatedAt: now,
                name: name,
                phone: Value(phone),
                note: Value(note),
                kind: Value(d.kind ?? 'wholesaler'),
              ),
            );
        return id;
      }
      final old = await (_db.select(
        _db.suppliers,
      )..where((t) => t.id.equals(d.id!))).getSingle();
      await (_db.update(_db.suppliers)..where((t) => t.id.equals(d.id!))).write(
        SuppliersCompanion(
          name: Value(name),
          phone: Value(phone),
          note: Value(note),
          kind: Value(d.kind ?? old.kind),
          updatedAt: Value(now),
          version: Value(old.version + 1),
        ),
      );
      return d.id!;
    }
    final limit = d.creditLimit == null || d.creditLimit!.value <= 0
        ? null
        : d.creditLimit!.value;
    if (d.id == null) {
      final id = _ids.next();
      await _db
          .into(_db.customers)
          .insert(
            CustomersCompanion.insert(
              id: id,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              name: name,
              phone: Value(phone),
              note: Value(note),
              creditLimitIqd: Value(limit),
            ),
          );
      return id;
    }
    final old = await (_db.select(
      _db.customers,
    )..where((t) => t.id.equals(d.id!))).getSingle();
    await (_db.update(_db.customers)..where((t) => t.id.equals(d.id!))).write(
      CustomersCompanion(
        name: Value(name),
        phone: Value(phone),
        note: Value(note),
        creditLimitIqd: Value(limit),
        updatedAt: Value(now),
        version: Value(old.version + 1),
      ),
    );
    return d.id!;
  }

  @override
  Future<List<StatementEntry>> statement(PartyType type, String id) async {
    final rows = await _db
        .customSelect(
          '''
SELECT m.kind, m.amount_iqd, m.created_at, m.ref_type, m.ref_id,
  pu.invoice_no, sa.receipt_no, pa.note AS pay_note, pa.method AS pay_method
FROM movements m
LEFT JOIN purchases pu ON m.ref_type = 'purchase' AND pu.id = m.ref_id
LEFT JOIN sales sa ON m.ref_type = 'sale' AND sa.id = m.ref_id
LEFT JOIN payments pa ON m.ref_type = 'payment' AND pa.id = m.ref_id
WHERE m.party_type = ? AND m.party_id = ?
ORDER BY m.created_at, m.device_id, m.device_seq
''',
          variables: [Variable.withString(type.name), Variable.withString(id)],
          readsFrom: {_db.movements, _db.purchases, _db.sales, _db.payments},
        )
        .get();
    var balance = Iqd.zero;
    final out = <StatementEntry>[];
    for (final r in rows) {
      final amount = Iqd(r.read<int>('amount_iqd'));
      balance += amount;
      final kind = switch (MovementKind.fromCode(r.read<String>('kind'))) {
        MovementKind.purchase => StatementKind.purchase,
        MovementKind.saleOnAccount => StatementKind.saleOnAccount,
        MovementKind.saleReturn => StatementKind.returned,
        MovementKind.supplierPayment ||
        MovementKind.customerPayment => StatementKind.payment,
        _ => StatementKind.adjust,
      };
      final method = r.read<String?>('pay_method');
      out.add(
        StatementEntry(
          at: DateTime.fromMillisecondsSinceEpoch(
            r.read<int>('created_at'),
            isUtc: true,
          ),
          kind: kind,
          amount: amount,
          balanceAfter: balance,
          reference:
              r.read<String?>('invoice_no') ?? r.read<String?>('receipt_no'),
          note: r.read<String?>('pay_note'),
          method: method == null ? null : PayMethod.fromCode(method),
        ),
      );
    }
    return out;
  }

  @override
  Future<String> recordPayment(
    PartyType type,
    String partyId,
    Iqd amount, {
    PayMethod method = PayMethod.cash,
    String? note,
    required String userId,
  }) {
    if (amount.value <= 0) throw ArgumentError('Payment must be positive');
    return _db.transaction(() async {
      final now = _ctx.nowMillis();
      final id = _ids.next();
      await _db
          .into(_db.payments)
          .insert(
            PaymentsCompanion.insert(
              id: id,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              partyType: type.name,
              partyId: partyId,
              amountIqd: amount.value,
              method: Value(method.name),
              note: Value(_blankToNull(note)),
              userId: userId,
            ),
          );
      await _movements.append([
        NewMovement(
          kind: type == PartyType.supplier
              ? MovementKind.supplierPayment
              : MovementKind.customerPayment,
          partyType: type,
          partyId: partyId,
          amountIqd: -amount.value,
          refType: 'payment',
          refId: id,
          userId: userId,
        ),
      ]);
      return id;
    });
  }

  static String? _blankToNull(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();
}
