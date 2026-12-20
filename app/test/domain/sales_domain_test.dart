import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/repositories/drift_pricing_repository.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/printing/escpos.dart';
import 'package:pharmacy_manager/domain/sales/receipt.dart';
import 'package:pharmacy_manager/domain/sales/sale.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';

void main() {
  final today = DateTime.utc(2026, 12, 19);

  CartLine line({int qty = 1, int per = 10, int price = 1000, String? pin}) =>
      CartLine(
        medicineId: 'M',
        nameAr: 'دواء',
        nameEn: 'Med',
        strength: '',
        unitId: 'U',
        unit: SaleUnit(name: 'strip', basePerUnit: per),
        qty: qty,
        price: Iqd(price),
        batchId: pin,
      );

  SellableBatch batch(String id, int days, int stock) => SellableBatch(
    batchId: id,
    expiry: today.add(Duration(days: days)),
    stock: Quantity(stock),
  );

  group('allocate', () {
    test('first-expiring first, whole units per batch', () {
      final takes = allocate(line(qty: 3), [
        batch('LATE', 90, 100),
        batch('SOON', 10, 25),
      ], today: today);
      expect(takes, [(batchId: 'SOON', units: 2), (batchId: 'LATE', units: 1)]);
    });

    test('skips expired batches and reports what is available', () {
      expect(
        () => allocate(line(qty: 2), [
          batch('OLD', -1, 50),
          batch('OK', 30, 10),
        ], today: today),
        throwsA(
          isA<InsufficientStock>().having((e) => e.available, 'available', 1),
        ),
      );
    });

    test('a batch expiring today can still be sold', () {
      expect(allocate(line(), [batch('TODAY', 0, 10)], today: today), [
        (batchId: 'TODAY', units: 1),
      ]);
    });

    test('a pinned batch goes first', () {
      expect(
        allocate(line(pin: 'LATE'), [
          batch('SOON', 5, 10),
          batch('LATE', 90, 10),
        ], today: today),
        [(batchId: 'LATE', units: 1)],
      );
    });
  });

  group('sale draft', () {
    test('totals and problems', () {
      final d = SaleDraft(
        lines: [line(qty: 2), line(price: 500)],
        discount: const Iqd(300),
      );
      expect(d.subtotal, const Iqd(2500));
      expect(d.total, const Iqd(2200));
      expect(d.validate(), isEmpty);
      expect(const SaleDraft(lines: []).validate(), [SaleProblem.noLines]);
      expect(SaleDraft(lines: [line()], discount: const Iqd(5000)).validate(), [
        SaleProblem.discountRange,
      ]);
      expect(
        SaleDraft(lines: [line()], payment: PaymentMethod.account).validate(),
        [SaleProblem.customerRequired],
      );
    });

    test('flags prices above the official price', () {
      final above = line(price: 1200).copyWith(officialPrice: const Iqd(1000));
      expect(above.aboveOfficial, isTrue);
      expect(SaleDraft(lines: [above, line()]).aboveOfficial, [above]);
    });

    test('unit price uses the unit override or the base price', () {
      const strip = UnitDraft(kind: UnitKind.strip, basePerUnit: 10);
      const box = UnitDraft(
        kind: UnitKind.box,
        basePerUnit: 30,
        priceIqd: Iqd(6500),
      );
      expect(unitPrice(const Iqd(250), strip), const Iqd(2500));
      expect(unitPrice(const Iqd(250), box), const Iqd(6500));
    });
  });

  test('receipt numbers carry a device prefix', () {
    expect(receiptNumber('01JABCDEFXYZ', 7), 'XYZ-00007');
    expect(receiptNumber('ab', 12), 'AB-00012');
  });

  test('refunds share the discount in proportion', () {
    expect(
      refundFor(
        unitPrice: const Iqd(5000),
        units: 1,
        saleSubtotal: const Iqd(15000),
        saleDiscount: const Iqd(1500),
      ),
      const Iqd(4500),
    );
    expect(
      refundFor(
        unitPrice: const Iqd(5000),
        units: 2,
        saleSubtotal: const Iqd(10000),
        saleDiscount: Iqd.zero,
      ),
      const Iqd(10000),
    );
  });

  test('Baghdad time is UTC+3', () {
    expect(
      baghdadTime(DateTime.utc(2026, 12, 19, 22, 30)),
      DateTime.utc(2026, 12, 20, 1, 30),
    );
  });

  test('suggested prices round by size and never to zero', () {
    const from = ExchangeRate(131000);
    const to = ExchangeRate(145000);
    expect(suggestPrice(const Iqd(150), from, to), const Iqd(150)); // 166
    expect(suggestPrice(const Iqd(18000), from, to), const Iqd(20000));
    expect(suggestPrice(const Iqd(10), from, to, roundTo: 250), const Iqd(250));
  });

  group('ESC/POS raster', () {
    Uint8List image(int w, int h, bool Function(int x, int y) dark) {
      final px = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final v = dark(x, y) ? 0 : 255;
          px
            ..[i] = v
            ..[i + 1] = v
            ..[i + 2] = v
            ..[i + 3] = 255;
        }
      }
      return px;
    }

    test('packs pixels into a GS v 0 block, then feeds and cuts', () {
      // 10 × 2: first row all black, second row only x = 0 and x = 9.
      final bytes = escPosRaster(
        image(10, 2, (x, y) => y == 0 || x == 0 || x == 9),
        10,
        2,
      );
      expect(bytes.sublist(0, 2), [0x1B, 0x40]);
      expect(bytes.sublist(2, 10), [0x1D, 0x76, 0x30, 0, 2, 0, 2, 0]);
      expect(bytes.sublist(10, 14), [0xFF, 0xC0, 0x80, 0x40]);
      expect(bytes.sublist(14), [0x1B, 0x64, 0x04, 0x1D, 0x56, 0x42, 0x00]);
    });

    test('transparent pixels stay white and tall images are split', () {
      final px = Uint8List(8 * 300 * 4); // all transparent black
      final bytes = escPosRaster(px, 8, 300, cut: false);
      // Three blocks of 128, 128 and 44 rows, 1 byte a row, all white.
      expect(bytes.length, 2 + 3 * 8 + 300 + 3);
      expect(bytes.where((b) => b == 0xFF), isEmpty);
      expect(bytes.sublist(2, 10), [0x1D, 0x76, 0x30, 0, 1, 0, 128, 0]);
    });

    test('refuses a buffer of the wrong size', () {
      expect(() => escPosRaster(Uint8List(3), 1, 1), throwsArgumentError);
    });
  });
}
