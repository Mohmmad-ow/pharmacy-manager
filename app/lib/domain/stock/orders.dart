/// Order templates: orders a pharmacy writes again and again (F08).
library;

import 'quantity.dart';

/// One line of an order: a medicine of the pharmacy, or anything typed by
/// hand (then [medicineId] is null and both names hold the text).
class OrderLine {
  const OrderLine({
    this.medicineId,
    required this.nameAr,
    required this.nameEn,
    this.strength = '',
    this.baseUnit = '',
    this.stock = Quantity.zero,
    this.minStockBase = 0,
    required this.qty,
    required this.unit,
  });

  const OrderLine.text(String text, {this.qty = 1, this.unit = 'box'})
    : medicineId = null,
      nameAr = text,
      nameEn = text,
      strength = '',
      baseUnit = '',
      stock = Quantity.zero,
      minStockBase = 0;

  final String? medicineId;
  final String nameAr;
  final String nameEn;
  final String strength;

  /// Stock now, to help choose the quantity. Not part of the order.
  final String baseUnit;
  final Quantity stock;
  final int minStockBase;

  final int qty;

  /// `box`, `strip` or `unit`.
  final String unit;

  bool get isLow => medicineId != null && stock.base < minStockBase;
}

class OrderTemplate {
  const OrderTemplate({
    this.id,
    required this.name,
    this.supplierId,
    this.supplierName,
    required this.lines,
  });

  final String? id;
  final String name;
  final String? supplierId;
  final String? supplierName;
  final List<OrderLine> lines;
}

/// Orders by how close a medicine is to running out: the smallest share of
/// its minimum left comes first.
int compareUrgency(int stockA, int minA, int stockB, int minB) {
  final a = stockA < 0 ? 0 : stockA;
  final b = stockB < 0 ? 0 : stockB;
  if (minA <= 0 || minB <= 0) return minA <= 0 ? (minB <= 0 ? 0 : 1) : -1;
  return (a * minB).compareTo(b * minA);
}
