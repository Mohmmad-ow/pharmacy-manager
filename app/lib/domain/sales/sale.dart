/// The sales counter (F03): cart, batch allocation, payment and returns.
/// Pure Dart; the repository turns a checked [SaleDraft] into rows.
library;

import '../catalogue/catalogue.dart';
import '../money/money.dart';
import '../stock/quantity.dart';

/// How a sale is paid. Card payments are recorded only; nothing is charged.
enum PaymentMethod {
  cash,
  account,
  card;

  String get code => name;
  static PaymentMethod fromCode(String code) => values.byName(code);
}

/// Price of one [unit] of a medicine: the unit's own price when set,
/// otherwise the base price times the units it holds.
Iqd unitPrice(Iqd basePrice, UnitDraft unit) =>
    unit.priceIqd ?? basePrice * unit.basePerUnit;

/// One line in the cart: a medicine in one sale unit.
class CartLine {
  const CartLine({
    required this.medicineId,
    required this.nameAr,
    required this.nameEn,
    required this.strength,
    required this.unitId,
    required this.unit,
    required this.qty,
    required this.price,
    this.officialPrice,
    this.batchId,
  });

  final String medicineId;
  final String nameAr;
  final String nameEn;
  final String strength;
  final String unitId;
  final SaleUnit unit;
  final int qty;

  /// Price of one [unit].
  final Iqd price;

  /// Official price of one [unit], when the medicine has one.
  final Iqd? officialPrice;

  /// Set when the pharmacist picks the batch; otherwise first-expiring first.
  final String? batchId;

  Iqd get total => price * qty;
  Quantity get base => unit.of(qty);
  bool get aboveOfficial => officialPrice != null && price > officialPrice!;

  CartLine copyWith({
    String? unitId,
    SaleUnit? unit,
    int? qty,
    Iqd? price,
    Iqd? officialPrice,
    String? batchId,
    bool clearBatch = false,
    bool clearOfficial = false,
  }) => CartLine(
    medicineId: medicineId,
    nameAr: nameAr,
    nameEn: nameEn,
    strength: strength,
    unitId: unitId ?? this.unitId,
    unit: unit ?? this.unit,
    qty: qty ?? this.qty,
    price: price ?? this.price,
    officialPrice: clearOfficial ? null : officialPrice ?? this.officialPrice,
    batchId: clearBatch ? null : batchId ?? this.batchId,
  );
}

/// Everything the counter screen collects before the sale is committed.
class SaleDraft {
  const SaleDraft({
    required this.lines,
    this.payment = PaymentMethod.cash,
    this.customerId,
    this.discount = Iqd.zero,
  });

  final List<CartLine> lines;
  final PaymentMethod payment;

  /// Required when [payment] is [PaymentMethod.account].
  final String? customerId;
  final Iqd discount;

  Iqd get subtotal => Iqd.sum(lines.map((l) => l.total));
  Iqd get total => subtotal - discount;
  List<CartLine> get aboveOfficial => [
    for (final l in lines)
      if (l.aboveOfficial) l,
  ];

  /// Problems that stop the sale. Stock is checked by the repository.
  List<SaleProblem> validate() {
    final p = <SaleProblem>[];
    if (lines.isEmpty) p.add(SaleProblem.noLines);
    if (lines.any((l) => l.qty <= 0)) p.add(SaleProblem.qtyPositive);
    if (lines.any((l) => l.price.isNegative)) p.add(SaleProblem.priceNegative);
    if (discount.isNegative || discount > subtotal) {
      p.add(SaleProblem.discountRange);
    }
    if (payment == PaymentMethod.account && customerId == null) {
      p.add(SaleProblem.customerRequired);
    }
    return p;
  }
}

enum SaleProblem {
  noLines,
  qtyPositive,
  priceNegative,
  discountRange,
  customerRequired,
}

/// Thrown when a cart line asks for more than the batches hold.
class InsufficientStock implements Exception {
  const InsufficientStock({
    required this.medicineId,
    required this.wanted,
    required this.available,
  });

  final String medicineId;

  /// In the line's sale unit.
  final int wanted;
  final int available;

  @override
  String toString() =>
      'InsufficientStock($medicineId: wanted $wanted, available $available)';
}

/// A batch that stock can be taken from.
class SellableBatch {
  const SellableBatch({
    required this.batchId,
    required this.expiry,
    required this.stock,
  });

  final String batchId;
  final DateTime expiry;
  final Quantity stock;
}

/// How many whole sale units to take from one batch.
typedef BatchTake = ({String batchId, int units});

/// Takes [line] from [batches]: the pinned batch first, then the batch that
/// expires first. Expired batches are never sold.
///
/// Each sale unit comes from a single batch (a box is never made up from two
/// batches), so a batch with less than one unit left is skipped for this
/// unit; its loose tablets stay available for smaller units.
List<BatchTake> allocate(
  CartLine line,
  List<SellableBatch> batches, {
  required DateTime today,
}) {
  final per = line.unit.basePerUnit;
  final usable =
      [
        for (final b in batches)
          if (!b.expiry.isBefore(today) && b.stock.base >= per) b,
      ]..sort((a, b) {
        if (a.batchId == line.batchId) return -1;
        if (b.batchId == line.batchId) return 1;
        return a.expiry.compareTo(b.expiry);
      });
  // A pinned batch that is gone, expired or too small simply drops out of
  // [usable], and the line falls back to first-expiring first.
  var left = line.qty;
  final out = <BatchTake>[];
  for (final b in usable) {
    if (left == 0) break;
    final take = (b.stock.base ~/ per).clamp(0, left);
    if (take == 0) continue;
    out.add((batchId: b.batchId, units: take));
    left -= take;
  }
  if (left > 0) {
    throw InsufficientStock(
      medicineId: line.medicineId,
      wanted: line.qty,
      available: line.qty - left,
    );
  }
  return out;
}

/// Receipt numbers are per device so two counters never print the same one
/// (sync-ready rule 8): a short device prefix and a running number.
String receiptNumber(String deviceId, int sequence) {
  final tail = deviceId.length <= 3
      ? deviceId
      : deviceId.substring(deviceId.length - 3);
  return '${tail.toUpperCase()}-${sequence.toString().padLeft(5, '0')}';
}

/// What a customer gets back for returning [units] of a sale line, with the
/// sale's discount shared out in proportion to the line's value.
Iqd refundFor({
  required Iqd unitPrice,
  required int units,
  required Iqd saleSubtotal,
  required Iqd saleDiscount,
}) {
  final gross = unitPrice * units;
  if (saleDiscount.isZero || saleSubtotal.isZero) return gross;
  final share =
      (gross.value * saleDiscount.value + saleSubtotal.value ~/ 2) ~/
      saleSubtotal.value;
  return Iqd(gross.value - share);
}
