/// Money as whole Iraqi dinars. Never floating point (data model: Money).
class Iqd implements Comparable<Iqd> {
  const Iqd(this.value);

  static const zero = Iqd(0);

  final int value;

  Iqd operator +(Iqd other) => Iqd(value + other.value);
  Iqd operator -(Iqd other) => Iqd(value - other.value);
  Iqd operator -() => Iqd(-value);
  Iqd operator *(int times) => Iqd(value * times);

  bool get isNegative => value < 0;
  bool get isZero => value == 0;

  /// Rounds to the nearest multiple of [step], halves away from zero.
  /// Used for prices, which are rounded to notes customers can pay (250, 500…).
  Iqd roundTo(int step) {
    if (step <= 0) throw ArgumentError.value(step, 'step', 'must be positive');
    final sign = value < 0 ? -1 : 1;
    final abs = value.abs();
    final rounded = ((abs + step ~/ 2) ~/ step) * step;
    return Iqd(sign * rounded);
  }

  /// Splits this amount into [parts] that differ by at most 1 dinar and sum
  /// back to exactly this amount.
  List<Iqd> allocate(int parts) {
    if (parts <= 0) throw ArgumentError.value(parts, 'parts');
    final base = value ~/ parts;
    final rest = value - base * parts;
    return [for (var i = 0; i < parts; i++) Iqd(base + (i < rest ? 1 : 0))];
  }

  static Iqd sum(Iterable<Iqd> items) => items.fold(zero, (a, b) => a + b);

  @override
  int compareTo(Iqd other) => value.compareTo(other.value);
  bool operator <(Iqd o) => value < o.value;
  bool operator >(Iqd o) => value > o.value;
  bool operator <=(Iqd o) => value <= o.value;
  bool operator >=(Iqd o) => value >= o.value;

  @override
  bool operator ==(Object other) => other is Iqd && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() => 'IQD $value';
}

/// US dollars as whole cents (data model: `*_usd_cents`).
class UsdCents implements Comparable<UsdCents> {
  const UsdCents(this.value);

  static const zero = UsdCents(0);

  final int value;

  UsdCents operator +(UsdCents other) => UsdCents(value + other.value);
  UsdCents operator -(UsdCents other) => UsdCents(value - other.value);
  UsdCents operator *(int times) => UsdCents(value * times);

  @override
  int compareTo(UsdCents other) => value.compareTo(other.value);
  @override
  bool operator ==(Object other) => other is UsdCents && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() =>
      'USD ${value ~/ 100}.${(value.abs() % 100).toString().padLeft(2, '0')}';
}

/// Dinars per US dollar, stored ×100 (1,310.50 is 131050).
class ExchangeRate {
  const ExchangeRate(this.iqdPerUsdX100)
    : assert(iqdPerUsdX100 > 0, 'rate must be positive');

  final int iqdPerUsdX100;

  /// Converts dollars to dinars, rounding half away from zero to a whole dinar.
  Iqd toIqd(UsdCents usd) {
    // cents × rate×100 / 10,000 = dinars
    final n = usd.value * iqdPerUsdX100;
    final sign = n < 0 ? -1 : 1;
    return Iqd(sign * ((n.abs() + 5000) ~/ 10000));
  }

  /// Converts dinars to dollars, rounding half away from zero to a whole cent.
  UsdCents toUsd(Iqd iqd) {
    final n = iqd.value * 10000;
    final sign = n < 0 ? -1 : 1;
    final abs = n.abs();
    return UsdCents(sign * ((abs + iqdPerUsdX100 ~/ 2) ~/ iqdPerUsdX100));
  }

  /// Scales a dinar price by the change from [from] to this rate, as on the
  /// repricing screen (F05).
  Iqd reprice(Iqd price, ExchangeRate from) {
    final n = price.value * iqdPerUsdX100;
    final d = from.iqdPerUsdX100;
    final sign = n < 0 ? -1 : 1;
    return Iqd(sign * ((n.abs() + d ~/ 2) ~/ d));
  }

  @override
  bool operator ==(Object other) =>
      other is ExchangeRate && other.iqdPerUsdX100 == iqdPerUsdX100;
  @override
  int get hashCode => iqdPerUsdX100.hashCode;
  @override
  String toString() => 'ExchangeRate(${iqdPerUsdX100 / 100} IQD/USD)';
}
