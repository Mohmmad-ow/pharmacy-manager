/// The medicine library (F13, D7): a signed reference list the pharmacy picks
/// from. It is separate from the pharmacy's own medicines (D23).
library;

import '../catalogue/catalogue.dart';
import '../catalogue/gs1.dart';
import '../money/money.dart';

/// About an installed or offered library file.
class LibraryInfo {
  const LibraryInfo({
    required this.version,
    required this.released,
    required this.items,
    required this.source,
  });

  /// `YYYY-MM`; compares as text.
  final String version;
  final String released;
  final int items;
  final String source;
}

/// One medicine in the library. Prices are for a whole pack.
class LibraryItem {
  LibraryItem({
    required this.id,
    required this.tradeNameAr,
    required this.tradeNameEn,
    required this.scientificName,
    required this.strength,
    required this.form,
    required this.baseUnit,
    required this.packSize,
    this.category,
    this.stripSize,
    this.barcodes = const [],
    this.packPrice,
    this.officialPackPrice,
    this.pricedOn,
    this.prescriptionOnly = false,
    this.chronic = false,
    this.keepCold = false,
  });

  final String id;
  final String tradeNameAr;
  final String tradeNameEn;
  final String scientificName;
  final String strength;
  final String form;
  final String? category;
  final String baseUnit;

  /// Base units in a pack.
  final int packSize;

  /// Base units in a strip, when the pack has strips.
  final int? stripSize;
  final List<String> barcodes;
  final Iqd? packPrice;
  final Iqd? officialPackPrice;
  final String? pricedOn;
  final bool prescriptionOnly;
  final bool chronic;
  final bool keepCold;

  late final String _search = normalizeSearch(
    '$tradeNameAr\n$tradeNameEn\n$scientificName',
  );

  bool hasCode(String code) => barcodes.any((b) => sameCode(b, code));

  /// [query] must already be normalised with [normalizeSearch].
  bool matches(String query) => _search.contains(query) || hasCode(query);

  /// The official price of one base unit. Rounded up, so selling a whole pack
  /// at exactly its official price never warns.
  int? get officialPerBase => officialPackPrice == null
      ? null
      : (officialPackPrice!.value + packSize - 1) ~/ packSize;

  /// Units the medicine gets when it is added from the library.
  List<UnitDraft> units(Iqd price) => [
    UnitDraft(
      kind: UnitKind.box,
      basePerUnit: packSize,
      priceIqd: packSize == 1 ? null : price,
      isDefaultSale: true,
    ),
    if (stripSize != null && stripSize! > 1 && stripSize! < packSize)
      UnitDraft(kind: UnitKind.strip, basePerUnit: stripSize!),
    if (packSize > 1) const UnitDraft(kind: UnitKind.unit, basePerUnit: 1),
  ];

  /// The values an update can change, keyed by [LibraryField.code].
  Map<String, Object?> get values => {
    for (final f in LibraryField.values) f.code: valueOf(f),
  };

  Object? valueOf(LibraryField f) => switch (f) {
    LibraryField.nameAr => tradeNameAr,
    LibraryField.nameEn => tradeNameEn,
    LibraryField.scientificName => scientificName,
    LibraryField.strength => strength,
    LibraryField.form => form,
    LibraryField.category => category,
    LibraryField.price => packPrice?.value,
    LibraryField.officialPrice => officialPerBase,
    LibraryField.prescriptionOnly => prescriptionOnly,
    LibraryField.chronic => chronic,
    LibraryField.keepCold => keepCold,
  };
}

/// Fields a library update can change. Pack sizes are not among them: stock
/// is counted in base units, so changing them needs the pharmacist.
enum LibraryField {
  nameAr('name_ar'),
  nameEn('name_en'),
  scientificName('scientific_name'),
  strength('strength'),
  form('form'),
  category('category'),

  /// Of a whole pack.
  price('price'),

  /// Of one base unit.
  officialPrice('official_price'),
  prescriptionOnly('prescription_only'),
  chronic('chronic'),
  keepCold('keep_cold');

  const LibraryField(this.code);
  final String code;

  bool get isPrice => this == price || this == officialPrice;
}

enum FieldChange {
  /// The library did not change this value, or the pharmacy has it already.
  none,

  /// The pharmacy never edited the value, so the library's is taken.
  take,

  /// Both changed; the pharmacist decides.
  conflict,
}

/// Merge rules for one value: [base] is the library value the pharmacy last
/// accepted or turned down, [mine] what the pharmacy has now and [theirs]
/// what the new library says. An empty library value never wins.
FieldChange compareField({
  required Object? base,
  required Object? mine,
  required Object? theirs,
}) {
  bool blank(Object? v) => v == null || v is String && v.isEmpty;
  bool same(Object? a, Object? b) => a == b || blank(a) && blank(b);
  if (blank(theirs) || same(theirs, mine) || same(theirs, base)) {
    return FieldChange.none;
  }
  return same(mine, base) ? FieldChange.take : FieldChange.conflict;
}

/// A value that differs and waits for the pharmacist.
class LibraryDifference {
  const LibraryDifference({
    required this.medicineId,
    required this.nameAr,
    required this.nameEn,
    required this.field,
    required this.mine,
    required this.theirs,
  });

  final String medicineId;
  final String nameAr;
  final String nameEn;
  final LibraryField field;
  final Object? mine;
  final Object? theirs;
}

/// What loading a library did to the pharmacy's medicines.
class LibraryMergeResult {
  const LibraryMergeResult({
    this.updated = 0,
    this.linked = 0,
    this.differences = 0,
    this.removed = 0,
  });

  /// Medicines that got new library values.
  final int updated;

  /// Quick-added medicines completed by their barcode.
  final int linked;

  /// Values left for the pharmacist to decide.
  final int differences;

  /// Medicines no longer in the library.
  final int removed;
}
