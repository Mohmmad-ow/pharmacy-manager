/// Expiry list (F07) and reorder list (F08).
library;

import '../money/money.dart';
import 'quantity.dart';

/// Tabs on the expiry list.
enum ExpiryWindow {
  days30(30),
  days60(60),
  days90(90),
  expired(0);

  const ExpiryWindow(this.days);
  final int days;

  /// Whether a batch expiring on [expiry] belongs in this tab on [today].
  /// Tabs are cumulative: 60 days includes everything in 30 days.
  bool contains(DateTime expiry, DateTime today) {
    final left = daysUntil(expiry, today);
    if (this == expired) return left < 0;
    return left >= 0 && left <= days;
  }
}

/// Whole calendar days from [today] to [date]; negative once expired.
int daysUntil(DateTime date, DateTime today) {
  final a = DateTime.utc(today.year, today.month, today.day);
  final b = DateTime.utc(date.year, date.month, date.day);
  return b.difference(a).inDays;
}

/// A batch with stock that expires soon or has expired.
class ExpiryItem {
  const ExpiryItem({
    required this.batchId,
    required this.medicineId,
    required this.medicineNameAr,
    required this.medicineNameEn,
    required this.strength,
    required this.baseUnit,
    required this.batchNo,
    required this.expiry,
    required this.stock,
    required this.costPerBase,
    this.supplierName,
  });

  final String batchId;
  final String medicineId;
  final String medicineNameAr;
  final String medicineNameEn;
  final String strength;
  final String baseUnit;
  final String batchNo;
  final DateTime expiry;
  final Quantity stock;
  final Iqd costPerBase;
  final String? supplierName;

  Iqd get costAtRisk => costPerBase * stock.base;
}

/// A medicine below its minimum, with a suggested order.
class ReorderItem {
  const ReorderItem({
    required this.medicineId,
    required this.nameAr,
    required this.nameEn,
    required this.strength,
    required this.baseUnit,
    required this.stock,
    required this.minStockBase,
    required this.orderUnit,
    required this.suggestedUnits,
    this.supplierId,
    this.supplierName,
    this.supplierPhone,
  });

  final String medicineId;
  final String nameAr;
  final String nameEn;
  final String strength;
  final String baseUnit;
  final Quantity stock;
  final int minStockBase;

  /// The unit orders are placed in (the largest unit, usually the box).
  final SaleUnit orderUnit;
  final int suggestedUnits;

  /// The supplier the last batch came from; null if never purchased.
  final String? supplierId;
  final String? supplierName;
  final String? supplierPhone;
}

/// Suggested order: enough whole [orderUnit]s to bring stock up to twice
/// the minimum, and at least one unit when below the minimum.
int suggestOrder({
  required Quantity stock,
  required int minStockBase,
  required SaleUnit orderUnit,
}) {
  if (minStockBase <= 0 || stock.base >= minStockBase) return 0;
  final target = minStockBase * 2;
  final missing = target - (stock.base < 0 ? 0 : stock.base);
  final units = (missing + orderUnit.basePerUnit - 1) ~/ orderUnit.basePerUnit;
  return units < 1 ? 1 : units;
}

/// Plain-text order for one supplier, to send by WhatsApp.
String reorderMessage({
  required String pharmacyName,
  required String? supplierName,
  required List<({String name, String strength, int qty, String unit})> lines,
  required bool arabic,
}) {
  final b = StringBuffer();
  if (arabic) {
    b.writeln('السلام عليكم${supplierName == null ? '' : ' $supplierName'}،');
    b.writeln('طلبية من $pharmacyName:');
  } else {
    b.writeln('Hello${supplierName == null ? '' : ' $supplierName'},');
    b.writeln('Order from $pharmacyName:');
  }
  for (final l in lines) {
    // Latin names and strengths stay as written.
    b.writeln('• ${l.name} ${l.strength} — ${l.qty} ${l.unit}');
  }
  b.write(arabic ? 'شكراً' : 'Thank you');
  return b.toString();
}
