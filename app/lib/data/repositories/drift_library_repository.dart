import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/audit/audit_entry.dart';
import '../../domain/catalogue/catalogue.dart';
import '../../domain/device_context.dart';
import '../../domain/library/library.dart';
import '../../domain/money/money.dart';
import '../../domain/repositories.dart';
import '../db/app_database.dart';

class DriftLibraryRepository implements LibraryRepository {
  DriftLibraryRepository(this._db, this._ctx, this._catalogue, this._audit);

  final AppDatabase _db;
  final DeviceContext _ctx;
  final CatalogueRepository _catalogue;
  final AuditLogRepository _audit;

  @override
  Future<String?> medicineFor(String libraryId) async {
    final rows =
        await (_db.select(_db.medicines)
              ..where(
                (m) => m.libraryRef.equals(libraryId) & m.deletedAt.isNull(),
              )
              ..limit(1))
            .get();
    return rows.firstOrNull?.id;
  }

  @override
  Future<String> add(
    LibraryItem item, {
    required Iqd packPrice,
    int minPacks = 0,
    String? scannedCode,
    required String userId,
  }) => _db.transaction(() async {
    final n = item.packSize;
    final id = await _catalogue.saveMedicine(
      MedicineDraft(
        tradeNameAr: item.tradeNameAr,
        tradeNameEn: item.tradeNameEn,
        scientificName: item.scientificName,
        strength: item.strength,
        form: item.form,
        category: item.category,
        baseUnit: item.baseUnit,
        minStockBase: minPacks * n,
        priceIqd: _perBase(packPrice.value, n),
        officialPriceIqd: item.officialPerBase == null
            ? null
            : Iqd(item.officialPerBase!),
        prescriptionOnly: item.prescriptionOnly,
        chronic: item.chronic,
        keepCold: item.keepCold,
        units: item.units(packPrice),
      ),
      userId: userId,
    );
    for (final code in [...item.barcodes, ?scannedCode]) {
      if (code.trim().isEmpty) continue;
      await _catalogue.linkBarcode(id, code, userId: userId);
    }
    await _write(
      id,
      MedicinesCompanion(
        libraryRef: Value(item.id),
        libraryBase: Value(jsonEncode(item.values)),
        priceSource: Value(packPrice == item.packPrice ? 'library' : 'manual'),
      ),
    );
    return id;
  });

  @override
  Future<LibraryMergeResult> merge(
    List<LibraryItem> items, {
    required String userId,
  }) => _db.transaction(() async {
    final byId = {for (final i in items) i.id: i};
    var updated = 0, linked = 0, differences = 0, removed = 0;
    for (final m in await _rows()) {
      var item = byId[m.libraryRef];
      if (m.libraryRef == null) {
        // Quick-added medicines whose barcode is in the library.
        if (!m.incomplete) continue;
        final codes = await _codes(m);
        item = items.where((i) => codes.any(i.hasCode)).firstOrNull;
        if (item == null || await medicineFor(item.id) != null) continue;
        await _link(m, item, userId);
        linked++;
        continue;
      }
      if (item == null) {
        removed++;
        if (!m.libraryRemoved) {
          await _write(
            m.id,
            const MedicinesCompanion(libraryRemoved: Value(true)),
          );
        }
        continue;
      }
      if (m.libraryRemoved) {
        await _write(
          m.id,
          const MedicinesCompanion(libraryRemoved: Value(false)),
        );
      }
      final base = _base(m);
      final mine = await _mine(m, item);
      final take = <LibraryField>[];
      var agreed = false;
      for (final f in mine.keys) {
        final theirs = item.valueOf(f);
        switch (compareField(
          base: base[f.code],
          mine: mine[f],
          theirs: theirs,
        )) {
          case FieldChange.take:
            take.add(f);
          case FieldChange.conflict:
            differences++;
          case FieldChange.none:
            // The pharmacy already had the new value: it counts as unedited.
            if (theirs == mine[f] && theirs != base[f.code]) {
              base[f.code] = theirs;
              agreed = true;
            }
        }
      }
      if (take.isNotEmpty) {
        await _apply(m, item, take, base, mine, userId);
        updated++;
      } else if (agreed) {
        await _write(
          m.id,
          MedicinesCompanion(libraryBase: Value(jsonEncode(base))),
        );
      }
    }
    return LibraryMergeResult(
      updated: updated,
      linked: linked,
      differences: differences,
      removed: removed,
    );
  });

  @override
  Future<List<LibraryDifference>> differences(List<LibraryItem> items) async {
    final byId = {for (final i in items) i.id: i};
    final out = <LibraryDifference>[];
    for (final m in await _rows()) {
      final item = byId[m.libraryRef];
      if (item == null) continue;
      final base = _base(m);
      final mine = await _mine(m, item);
      for (final MapEntry(key: f, value: v) in mine.entries) {
        final theirs = item.valueOf(f);
        if (compareField(base: base[f.code], mine: v, theirs: theirs) !=
            FieldChange.conflict) {
          continue;
        }
        out.add(
          LibraryDifference(
            medicineId: m.id,
            nameAr: m.tradeNameAr,
            nameEn: m.tradeNameEn,
            field: f,
            mine: v,
            theirs: theirs,
          ),
        );
      }
    }
    return out;
  }

  @override
  Future<List<({String id, String nameAr, String nameEn})>> removed() async => [
    for (final m in await _rows())
      if (m.libraryRemoved)
        (id: m.id, nameAr: m.tradeNameAr, nameEn: m.tradeNameEn),
  ];

  @override
  Future<void> resolve(
    List<LibraryDifference> differences, {
    required bool takeLibrary,
    required String userId,
  }) => _db.transaction(() async {
    final byMedicine = <String, List<LibraryDifference>>{};
    for (final d in differences) {
      byMedicine.putIfAbsent(d.medicineId, () => []).add(d);
    }
    for (final MapEntry(key: id, value: diffs) in byMedicine.entries) {
      final m = await (_db.select(
        _db.medicines,
      )..where((t) => t.id.equals(id))).getSingle();
      final base = _base(m);
      if (takeLibrary) {
        await _applyValues(
          m,
          {for (final d in diffs) d.field: d.theirs},
          base,
          {for (final d in diffs) d.field: d.mine},
          userId,
        );
      } else {
        for (final d in diffs) {
          base[d.field.code] = d.theirs;
        }
        await _write(
          id,
          MedicinesCompanion(libraryBase: Value(jsonEncode(base))),
        );
      }
    }
  });

  // ------------------------------------------------------------ helpers

  static Iqd _perBase(int pack, int n) => Iqd((pack + n ~/ 2) ~/ n);

  Future<List<Medicine>> _rows() =>
      (_db.select(_db.medicines)..where((m) => m.deletedAt.isNull())).get();

  static Map<String, Object?> _base(Medicine m) => m.libraryBase == null
      ? {}
      : (jsonDecode(m.libraryBase!) as Map).cast<String, Object?>();

  Future<Set<String>> _codes(Medicine m) async {
    final extra = await (_db.select(
      _db.medicineBarcodes,
    )..where((b) => b.medicineId.equals(m.id) & b.deletedAt.isNull())).get();
    return {?m.barcode, for (final b in extra) b.code};
  }

  /// The biggest unit: the pack its price is compared by.
  Future<Unit?> _pack(String medicineId) async =>
      (await (_db.select(_db.units)
                ..where(
                  (u) => u.medicineId.equals(medicineId) & u.deletedAt.isNull(),
                )
                ..orderBy([(u) => OrderingTerm.desc(u.basePerUnit)])
                ..limit(1))
              .get())
          .firstOrNull;

  /// The pharmacy's values. The price is left out when the pharmacy sells a
  /// different pack size: the two prices then mean different things.
  Future<Map<LibraryField, Object?>> _mine(Medicine m, LibraryItem item) async {
    final pack = await _pack(m.id);
    return {
      LibraryField.nameAr: m.tradeNameAr,
      LibraryField.nameEn: m.tradeNameEn,
      LibraryField.scientificName: m.scientificName,
      LibraryField.strength: m.strength,
      LibraryField.form: m.form,
      LibraryField.category: m.category,
      if (pack != null && pack.basePerUnit == item.packSize)
        LibraryField.price: pack.priceIqd ?? m.priceIqd * pack.basePerUnit,
      LibraryField.officialPrice: m.officialPriceIqd,
      LibraryField.prescriptionOnly: m.prescriptionOnly,
      LibraryField.chronic: m.chronic,
      LibraryField.keepCold: m.keepCold,
    };
  }

  /// Links a quick-added medicine: fills what is empty and keeps the rest.
  Future<void> _link(Medicine m, LibraryItem item, String userId) async {
    final mine = await _mine(m, item);
    final fill = {
      for (final f in LibraryField.values)
        // The pharmacist typed a name and a price; those stay.
        if (f != LibraryField.price &&
            (mine[f] == null || mine[f] == '' || mine[f] == false))
          f: item.valueOf(f),
    };
    await _write(m.id, MedicinesCompanion(libraryRef: Value(item.id)));
    await _applyValues(m, fill, item.values, mine, userId);
  }

  Future<void> _apply(
    Medicine m,
    LibraryItem item,
    List<LibraryField> fields,
    Map<String, Object?> base,
    Map<LibraryField, Object?> mine,
    String userId,
  ) => _applyValues(
    m,
    {for (final f in fields) f: item.valueOf(f)},
    base,
    mine,
    userId,
  );

  /// Writes library [values] to the medicine, records them as the new base
  /// and adds one audit entry.
  Future<void> _applyValues(
    Medicine m,
    Map<LibraryField, Object?> values,
    Map<String, Object?> base,
    Map<LibraryField, Object?> before,
    String userId,
  ) async {
    Value<T> v<T>(LibraryField f) =>
        values.containsKey(f) ? Value(values[f] as T) : Value<T>.absent();
    final next = {...base, for (final e in values.entries) e.key.code: e.value};
    final price = values[LibraryField.price] as int?;
    var perBase = const Value<int>.absent();
    if (price != null) {
      final pack = (await _pack(m.id))!;
      perBase = Value(_perBase(price, pack.basePerUnit).value);
      if (pack.basePerUnit > 1) {
        await (_db.update(_db.units)..where((u) => u.id.equals(pack.id))).write(
          UnitsCompanion(
            priceIqd: Value(price),
            updatedAt: Value(_ctx.nowMillis()),
            version: Value(pack.version + 1),
          ),
        );
      }
    }
    String after(LibraryField f, String old) => (values[f] as String?) ?? old;
    await _write(
      m.id,
      MedicinesCompanion(
        tradeNameAr: v(LibraryField.nameAr),
        tradeNameEn: v(LibraryField.nameEn),
        scientificName: v(LibraryField.scientificName),
        strength: v(LibraryField.strength),
        form: v(LibraryField.form),
        category: v(LibraryField.category),
        officialPriceIqd: v(LibraryField.officialPrice),
        prescriptionOnly: v(LibraryField.prescriptionOnly),
        chronic: v(LibraryField.chronic),
        keepCold: v(LibraryField.keepCold),
        priceIqd: perBase,
        priceSource: price == null
            ? const Value.absent()
            : const Value('library'),
        libraryBase: Value(jsonEncode(next)),
        incomplete: Value(
          m.incomplete &&
              [
                after(LibraryField.scientificName, m.scientificName),
                after(LibraryField.strength, m.strength),
                after(LibraryField.form, m.form),
              ].any((x) => x.trim().isEmpty),
        ),
      ),
    );
    await _audit.record(
      action: AuditAction.libraryMerge,
      userId: userId,
      entityType: 'medicines',
      entityId: m.id,
      before: jsonEncode({for (final f in values.keys) f.code: before[f]}),
      after: jsonEncode({for (final e in values.entries) e.key.code: e.value}),
    );
  }

  Future<void> _write(String id, MedicinesCompanion c) async {
    final old = await (_db.select(
      _db.medicines,
    )..where((m) => m.id.equals(id))).getSingle();
    await (_db.update(_db.medicines)..where((m) => m.id.equals(id))).write(
      c.copyWith(
        updatedAt: Value(_ctx.nowMillis()),
        version: Value(old.version + 1),
      ),
    );
  }
}
