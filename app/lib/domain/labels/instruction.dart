/// Medicine instruction labels (F14). Everything on a label is written by
/// the pharmacist; the app never suggests a dose.
library;

/// Times of day, in the order of the stored mask.
enum DayTime { morning, noon, evening, night }

enum FoodTiming {
  any,
  before,
  // `with` is a reserved word.
  withFood('with'),
  after;

  const FoodTiming([this._code]);
  final String? _code;
  String get code => _code ?? name;

  static FoodTiming fromCode(String c) =>
      values.firstWhere((f) => f.code == c, orElse: () => any);
}

class Instruction {
  const Instruction({
    this.id,
    this.medicineId,
    this.title = '',
    this.dose = '',
    this.times = const {},
    this.food = FoodTiming.any,
    this.durationDays = 0,
    this.note = '',
  });

  final String? id;

  /// Set when this is the default for one medicine; null for a template.
  final String? medicineId;

  /// Name of a template, such as "Twice a day after food".
  final String title;
  final String dose;
  final Set<DayTime> times;
  final FoodTiming food;

  /// 0 when no duration is printed.
  final int durationDays;
  final String note;

  /// `1010` for morning and evening.
  String get timesMask =>
      [for (final t in DayTime.values) times.contains(t) ? '1' : '0'].join();

  static Set<DayTime> parseMask(String mask) => {
    for (final t in DayTime.values)
      if (t.index < mask.length && mask[t.index] == '1') t,
  };

  /// Whether there is anything for the patient to follow.
  bool get isEmpty =>
      dose.trim().isEmpty && times.isEmpty && note.trim().isEmpty;
}
