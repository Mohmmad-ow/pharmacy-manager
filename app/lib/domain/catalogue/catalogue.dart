/// Catalogue values used by screens and repositories (F06).
library;

import '../money/money.dart';
import '../stock/quantity.dart';

/// The three sale units a medicine can have.
enum UnitKind {
  box,
  strip,
  unit;

  static UnitKind fromCode(String code) => values.byName(code);
}

/// A sale unit as entered on the medicine form.
class UnitDraft {
  const UnitDraft({
    this.id,
    required this.kind,
    required this.basePerUnit,
    this.priceIqd,
    this.isDefaultSale = false,
  });

  /// Null for a new unit.
  final String? id;
  final UnitKind kind;
  final int basePerUnit;

  /// Overrides basePerUnit × the medicine's base price when set.
  final Iqd? priceIqd;
  final bool isDefaultSale;

  SaleUnit get saleUnit => SaleUnit(name: kind.name, basePerUnit: basePerUnit);
}

/// Everything the medicine form edits.
class MedicineDraft {
  const MedicineDraft({
    this.id,
    required this.tradeNameAr,
    required this.tradeNameEn,
    required this.scientificName,
    required this.strength,
    required this.form,
    required this.baseUnit,
    required this.priceIqd,
    required this.units,
    this.category,
    this.barcode,
    this.minStockBase = 0,
    this.officialPriceIqd,
    this.prescriptionOnly = false,
    this.chronic = false,
    this.keepCold = false,
  });

  /// Null for a new medicine.
  final String? id;
  final String tradeNameAr;
  final String tradeNameEn;
  final String scientificName;
  final String strength;
  final String form;
  final String? category;
  final String? barcode;

  /// For example `tablet` or `ml`, as the pharmacist writes it.
  final String baseUnit;
  final int minStockBase;

  /// Selling price per base unit.
  final Iqd priceIqd;
  final Iqd? officialPriceIqd;
  final bool prescriptionOnly;
  final bool chronic;
  final bool keepCold;
  final List<UnitDraft> units;

  /// Problems that stop the form from saving, as message keys.
  List<CatalogueProblem> validate() {
    final p = <CatalogueProblem>[];
    if (tradeNameAr.trim().isEmpty && tradeNameEn.trim().isEmpty) {
      p.add(CatalogueProblem.nameRequired);
    }
    if (scientificName.trim().isEmpty) {
      p.add(CatalogueProblem.scientificRequired);
    }
    if (baseUnit.trim().isEmpty) p.add(CatalogueProblem.baseUnitRequired);
    if (priceIqd.isNegative) p.add(CatalogueProblem.priceNegative);
    if (minStockBase < 0) p.add(CatalogueProblem.minStockNegative);
    if (units.isEmpty) p.add(CatalogueProblem.unitRequired);
    if (units.any((u) => u.basePerUnit <= 0)) p.add(CatalogueProblem.unitSize);
    final kinds = units.map((u) => u.kind).toSet();
    if (kinds.length != units.length) p.add(CatalogueProblem.unitDuplicate);
    if (units.where((u) => u.isDefaultSale).length > 1) {
      p.add(CatalogueProblem.unitDefault);
    }
    return p;
  }
}

enum CatalogueProblem {
  nameRequired,
  scientificRequired,
  baseUnitRequired,
  priceNegative,
  minStockNegative,
  unitRequired,
  unitSize,
  unitDuplicate,
  unitDefault,
}

/// Filters on the stock list.
enum StockFilter { all, low, out, expiring }

/// A row on the stock list: the medicine and its stock across batches.
class MedicineSummary {
  const MedicineSummary({
    required this.id,
    required this.tradeNameAr,
    required this.tradeNameEn,
    required this.scientificName,
    required this.strength,
    required this.form,
    required this.baseUnit,
    required this.priceIqd,
    required this.stock,
    required this.minStockBase,
    this.category,
    this.barcode,
    this.nearestExpiry,
    this.largestUnit,
  });

  final String id;
  final String tradeNameAr;
  final String tradeNameEn;
  final String scientificName;
  final String strength;
  final String form;
  final String? category;
  final String? barcode;
  final String baseUnit;
  final Iqd priceIqd;
  final Quantity stock;
  final int minStockBase;

  /// Earliest expiry among batches that still have stock.
  final DateTime? nearestExpiry;

  /// The biggest unit (usually the box), to show stock as "2 boxes + 12".
  final SaleUnit? largestUnit;

  bool get isOut => stock.base <= 0;
  bool get isLow => !isOut && stock.base < minStockBase;
}

/// A batch of a medicine with what is left of it.
class BatchSummary {
  const BatchSummary({
    required this.id,
    required this.batchNo,
    required this.expiry,
    required this.costPerBase,
    required this.stock,
    this.supplierId,
    this.supplierName,
  });

  final String id;
  final String batchNo;
  final DateTime expiry;
  final Iqd costPerBase;
  final Quantity stock;
  final String? supplierId;
  final String? supplierName;
}

/// Parses a `YYYY-MM-DD` date as a calendar date (UTC midnight).
DateTime parseIsoDate(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

/// Formats a calendar date as `YYYY-MM-DD`.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Normalises text for search: lower case, Arabic letter variants folded
/// (أ إ آ → ا, ة → ه, ى → ي), diacritics and tatweel removed.
String normalizeSearch(String s) {
  final lower = s.toLowerCase();
  final out = StringBuffer();
  for (final r in lower.runes) {
    if (r >= 0x064B && r <= 0x0652 || r == 0x0640) continue; // harakat, tatweel
    out.writeCharCode(switch (r) {
      0x0623 || 0x0625 || 0x0622 => 0x0627,
      0x0629 => 0x0647,
      0x0649 => 0x064A,
      _ => r,
    });
  }
  return out.toString().trim();
}
