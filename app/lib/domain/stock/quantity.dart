import '../money/money.dart';

/// A quantity in a medicine's base unit (for example tablets).
/// All stock is stored this way; box, strip and unit convert at the edge.
class Quantity implements Comparable<Quantity> {
  const Quantity(this.base);

  static const zero = Quantity(0);

  final int base;

  Quantity operator +(Quantity other) => Quantity(base + other.base);
  Quantity operator -(Quantity other) => Quantity(base - other.base);
  Quantity operator -() => Quantity(-base);

  bool get isNegative => base < 0;
  bool get isZero => base == 0;

  @override
  int compareTo(Quantity other) => base.compareTo(other.base);
  bool operator <(Quantity o) => base < o.base;
  bool operator >(Quantity o) => base > o.base;

  @override
  bool operator ==(Object other) => other is Quantity && other.base == base;
  @override
  int get hashCode => base.hashCode;
  @override
  String toString() => 'Quantity($base)';
}

/// A unit a medicine is sold or bought in: box, strip or single unit.
class SaleUnit {
  const SaleUnit({required this.name, required this.basePerUnit})
    : assert(basePerUnit > 0, 'basePerUnit must be positive');

  /// `box`, `strip` or `unit`.
  final String name;

  /// How many base units one of this unit holds (1 box = 30 tablets → 30).
  final int basePerUnit;

  Quantity of(int count) => Quantity(count * basePerUnit);

  /// Whole units in [q] and what is left over in base units.
  ({int whole, int remainder}) split(Quantity q) =>
      (whole: q.base ~/ basePerUnit, remainder: q.base % basePerUnit);
}

/// Cost per base unit after bonus units (F06): the invoice cost spread over
/// paid and free units, rounded half up to a whole dinar.
Iqd realCostPerBase({
  required Iqd unitCost,
  required int paidQty,
  required int bonusQty,
  required SaleUnit unit,
}) {
  if (paidQty <= 0) throw ArgumentError.value(paidQty, 'paidQty');
  if (bonusQty < 0) throw ArgumentError.value(bonusQty, 'bonusQty');
  final total = unitCost.value * paidQty;
  final baseUnits = (paidQty + bonusQty) * unit.basePerUnit;
  return Iqd((total + baseUnits ~/ 2) ~/ baseUnits);
}
