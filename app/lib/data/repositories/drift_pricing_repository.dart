import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/device_context.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../db/app_database.dart';

/// Setting key for the dollar rate prices were last set at (×100).
const usdRateSetting = 'usd_rate_x100';

class DriftPricingRepository implements PricingRepository {
  DriftPricingRepository(this._db, this._ctx, this._settings, this._audit);

  final AppDatabase _db;
  final DeviceContext _ctx;
  final SettingsRepository _settings;
  final AuditLogRepository _audit;

  @override
  Future<ExchangeRate?> currentRate() async {
    final saved = int.tryParse(await _settings.read(usdRateSetting) ?? '');
    if (saved != null && saved > 0) return ExchangeRate(saved);
    final last =
        await (_db.select(_db.purchases)
              ..where(
                (p) =>
                    p.currency.equals('USD') &
                    p.iqdPerUsdX100.isNotNull() &
                    p.deletedAt.isNull(),
              )
              ..orderBy([
                (p) => OrderingTerm.desc(p.invoiceDate),
                (p) => OrderingTerm.desc(p.createdAt),
              ])
              ..limit(1))
            .getSingleOrNull();
    return last == null ? null : ExchangeRate(last.iqdPerUsdX100!);
  }

  @override
  Future<List<RepriceItem>> candidates(
    ExchangeRate from,
    ExchangeRate to, {
    int? roundTo,
  }) async {
    final rows = await _db
        .customSelect(
          '''
SELECT m.id, m.trade_name_ar, m.trade_name_en, m.strength, m.price_iqd,
  (SELECT p.currency FROM purchase_lines pl
     INNER JOIN purchases p ON p.id = pl.purchase_id
     WHERE pl.medicine_id = m.id AND pl.deleted_at IS NULL
     ORDER BY p.invoice_date DESC, pl.created_at DESC LIMIT 1) AS last_currency
FROM medicines m
WHERE m.deleted_at IS NULL
ORDER BY m.trade_name_en COLLATE NOCASE, m.trade_name_ar
''',
          readsFrom: {_db.medicines, _db.purchaseLines, _db.purchases},
        )
        .get();
    return [
      for (final r in rows)
        RepriceItem(
          medicineId: r.read<String>('id'),
          nameAr: r.read<String>('trade_name_ar'),
          nameEn: r.read<String>('trade_name_en'),
          strength: r.read<String>('strength'),
          oldPrice: Iqd(r.read<int>('price_iqd')),
          suggested: suggestPrice(
            Iqd(r.read<int>('price_iqd')),
            from,
            to,
            roundTo: roundTo,
          ),
          boughtInUsd: r.read<String?>('last_currency') == 'USD',
        ),
    ];
  }

  @override
  Future<void> apply(
    ExchangeRate from,
    ExchangeRate to,
    Map<String, Iqd> prices, {
    required String userId,
  }) {
    if (prices.values.any((p) => p.isNegative)) {
      throw ArgumentError('Prices cannot be negative');
    }
    return _db.transaction(() async {
      final now = _ctx.nowMillis();
      for (final e in prices.entries) {
        final old = await (_db.select(
          _db.medicines,
        )..where((m) => m.id.equals(e.key))).getSingle();
        if (old.priceIqd == e.value.value) continue;
        await (_db.update(
          _db.medicines,
        )..where((m) => m.id.equals(e.key))).write(
          MedicinesCompanion(
            priceIqd: Value(e.value.value),
            priceSource: const Value('rate'),
            updatedAt: Value(now),
            version: Value(old.version + 1),
          ),
        );
        await _audit.record(
          action: AuditAction.priceChange,
          userId: userId,
          entityType: 'medicines',
          entityId: e.key,
          before: '{"price_iqd":${old.priceIqd}}',
          after: '{"price_iqd":${e.value.value}}',
          note: 'rate ${from.iqdPerUsdX100} → ${to.iqdPerUsdX100}',
        );
      }
      if (from != to) {
        await _audit.record(
          action: AuditAction.exchangeRateChange,
          userId: userId,
          entityType: 'settings',
          entityId: usdRateSetting,
          before: '{"iqd_per_usd_x100":${from.iqdPerUsdX100}}',
          after: '{"iqd_per_usd_x100":${to.iqdPerUsdX100}}',
        );
      }
      await _settings.write(usdRateSetting, '${to.iqdPerUsdX100}');
    });
  }
}

/// [price] moved from rate [from] to rate [to] and rounded so customers can
/// pay it in notes (F05). Without [roundTo], prices under 1,000 dinars (a
/// single tablet, say) round to 50 and higher prices to 250.
Iqd suggestPrice(
  Iqd price,
  ExchangeRate from,
  ExchangeRate to, {
  int? roundTo,
}) {
  final moved = to.reprice(price, from);
  final step = roundTo ?? (moved.value < 1000 ? 50 : 250);
  if (step <= 1) return moved;
  // Never round a non-zero price down to nothing.
  final r = moved.roundTo(step);
  return r.isZero && !moved.isZero ? Iqd(step) : r;
}
