/// Shortcuts at the counter: common items and the change to give back.
library;

import '../catalogue/catalogue.dart';
import '../money/money.dart';

/// A medicine offered as a button on the counter, with the unit it adds.
class CommonItem {
  const CommonItem({
    required this.medicine,
    required this.unit,
    required this.timesSold,
  });

  final MedicineSummary medicine;
  final UnitDraft unit;

  /// Sales it was in lately; 0 for one of the usual medicines, offered
  /// until there are enough sales to go by.
  final int timesSold;
}

/// What pharmacies sell every day, by scientific name. Fills the common items
/// of a pharmacy that has not sold much yet.
const everydayMedicines = [
  'paracetamol',
  'ibuprofen',
  'amoxicillin',
  'omeprazole',
  'metformin',
  'cetirizine',
  'diclofenac',
  'azithromycin',
  'loratadine',
  'amlodipine',
  'salbutamol',
  'atorvastatin',
  'hyoscine',
  'metronidazole',
  'ascorbic acid',
  'aspirin',
  'xylometazoline',
  'bisoprolol',
];

/// Position of [scientificName] in [everydayMedicines]; past the end when it
/// is not one of them.
int everydayRank(String scientificName) {
  final s = scientificName.toLowerCase();
  final i = everydayMedicines.indexWhere(s.contains);
  return i < 0 ? everydayMedicines.length : i;
}

/// Amounts a customer is likely to hand over for [total]: the exact price
/// first, then the next round sums in Iraqi notes.
List<Iqd> likelyCash(Iqd total, {int limit = 4}) {
  if (total.value <= 0) return const [];
  final out = <int>{total.value};
  for (final note in const [1000, 5000, 10000, 25000, 50000]) {
    out.add((total.value + note - 1) ~/ note * note);
  }
  return [for (final v in (out.toList()..sort()).take(limit)) Iqd(v)];
}
