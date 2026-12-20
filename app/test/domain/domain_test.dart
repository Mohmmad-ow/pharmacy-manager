import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/domain/ids/ulid.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';
import 'package:pharmacy_manager/ui/format/format.dart';

void main() {
  group('ULID', () {
    test('is 26 valid characters and encodes its time', () {
      final t = DateTime.utc(2026, 12, 19, 10, 30);
      final g = UlidGenerator(nowMillis: () => t.millisecondsSinceEpoch);
      final id = g.next();
      expect(id, hasLength(26));
      expect(UlidGenerator.isValid(id), isTrue);
      expect(UlidGenerator.timeOf(id), t);
    });

    test('strictly increases, also within one millisecond', () {
      final g = UlidGenerator(random: Random(1), nowMillis: () => 1000);
      final ids = [for (var i = 0; i < 1000; i++) g.next()];
      final sorted = [...ids]..sort();
      expect(ids, sorted);
      expect(ids.toSet(), hasLength(1000));
    });

    test('sorts by time across milliseconds', () {
      var now = 1000;
      final g = UlidGenerator(nowMillis: () => now);
      final a = g.next();
      now = 2000;
      final b = g.next();
      expect(a.compareTo(b), lessThan(0));
    });

    test('a clock moving backwards still gives increasing IDs', () {
      var now = 5000;
      final g = UlidGenerator(nowMillis: () => now);
      final a = g.next();
      now = 4000;
      expect(g.next().compareTo(a), greaterThan(0));
    });
  });

  group('Money', () {
    test('adds and compares whole dinars', () {
      expect(const Iqd(1250) + const Iqd(750), const Iqd(2000));
      expect(const Iqd(500) * 3, const Iqd(1500));
      expect(Iqd.sum(const [Iqd(1), Iqd(2), Iqd(3)]), const Iqd(6));
      expect(const Iqd(1) < const Iqd(2), isTrue);
    });

    test('rounds to a note step, halves away from zero', () {
      expect(const Iqd(4125).roundTo(250), const Iqd(4250));
      expect(const Iqd(4124).roundTo(250), const Iqd(4000));
      expect(const Iqd(-4125).roundTo(250), const Iqd(-4250));
    });

    test('allocates without losing a dinar', () {
      final parts = const Iqd(1000).allocate(3);
      expect(parts, const [Iqd(334), Iqd(333), Iqd(333)]);
      expect(Iqd.sum(parts), const Iqd(1000));
    });

    test('converts dollars with a rate stored ×100', () {
      const rate = ExchangeRate(146500); // 1,465.00 IQD per USD
      expect(rate.toIqd(const UsdCents(1000)), const Iqd(14650)); // $10
      expect(rate.toIqd(const UsdCents(1)), const Iqd(15)); // 14.65 → 15
      expect(rate.toUsd(const Iqd(14650)), const UsdCents(1000));
    });

    test('reprices when the rate changes', () {
      const old = ExchangeRate(131000);
      const now = ExchangeRate(146500);
      expect(now.reprice(const Iqd(5000), old), const Iqd(5592));
    });
  });

  group('Quantity', () {
    const box = SaleUnit(name: 'box', basePerUnit: 30);

    test('converts units to base and back', () {
      expect(box.of(2), const Quantity(60));
      final s = box.split(const Quantity(72));
      expect(s.whole, 2);
      expect(s.remainder, 12);
    });

    test('real cost spreads the invoice over bonus units', () {
      // 10 boxes at 9,000 with 2 free boxes: 90,000 over 360 tablets = 250.
      expect(
        realCostPerBase(
          unitCost: const Iqd(9000),
          paidQty: 10,
          bonusQty: 2,
          unit: box,
        ),
        const Iqd(250),
      );
    });
  });

  group('Formats', () {
    test('Arabic uses Arabic-Indic digits unless Western is chosen', () {
      final ar = Formats(languageCode: 'ar');
      expect(ar.number(12500), '١٢٬٥٠٠');
      expect(ar.money(const Iqd(12500)), '١٢٬٥٠٠ د.ع');
      expect(ar.digits('12%'), '١٢٪');
      expect(
        Formats(languageCode: 'ar', westernDigits: true).number(12500),
        '12,500',
      );
      expect(Formats(languageCode: 'en').money(const Iqd(-250)), '-IQD 250');
    });
  });
}
