import 'dart:async';

import 'package:drift/drift.dart';

import '../../domain/catalogue/catalogue.dart';
import '../db/app_database.dart';

/// The names and codes of every medicine, kept in memory and ready to compare
/// (issue #14). Read again only after a medicine or a barcode changes, not
/// after each sale.
class MedicineIndex {
  MedicineIndex(this._db) {
    // Updates arrive before the write that caused them returns, so a search
    // started after a save always sees it.
    _db
        .tableUpdates(
          TableUpdateQuery.onAllTables([_db.medicines, _db.medicineBarcodes]),
        )
        .listen((_) {
          _changes++;
          _entries = null;
        });
  }

  final AppDatabase _db;
  int _changes = 0;
  Future<List<_Entry>>? _entries;

  /// Ids of the medicines whose names contain [query] or that have one of
  /// [codes]. In name order; with a [limit], names starting with [query] come
  /// first so that the best matches are never cut.
  Future<List<String>> search(
    String query, {
    required List<String> codes,
    int? limit,
  }) async {
    final q = normalizeSearch(query);
    final wanted = codes.toSet();
    final best = <String>[], others = <String>[];
    for (final e in await _load()) {
      final at = e.text.indexOf(q);
      final hasCode = e.codes.any(wanted.contains);
      if (at < 0 && !hasCode) continue;
      final first =
          limit != null &&
          (hasCode || at == 0 || e.text.contains('$_separator$q'));
      (first ? best : others).add(e.id);
    }
    final all = best.followedBy(others);
    return (limit == null ? all : all.take(limit)).toList();
  }

  Future<List<_Entry>> _load() async {
    while (true) {
      final before = _changes;
      final entries = await (_entries ??= _read());
      if (before == _changes) return entries;
    }
  }

  Future<List<_Entry>> _read() async {
    final rows = await _db.customSelect('''
SELECT m.id, m.trade_name_ar, m.trade_name_en, m.scientific_name, m.barcode,
  (SELECT group_concat(x.code, char(31)) FROM medicine_barcodes x
     WHERE x.medicine_id = m.id AND x.deleted_at IS NULL) AS extra_codes
FROM medicines m
WHERE m.deleted_at IS NULL
ORDER BY m.trade_name_en COLLATE NOCASE, m.trade_name_ar
''').get();
    return [
      for (final r in rows)
        _Entry(
          id: r.read<String>('id'),
          text: [
            r.read<String>('trade_name_ar'),
            r.read<String>('trade_name_en'),
            r.read<String>('scientific_name'),
          ].map(normalizeSearch).join(_separator),
          codes: [
            ?r.read<String?>('barcode')?.trim(),
            ...?r.read<String?>('extra_codes')?.split(_separator),
          ],
        ),
    ];
  }
}

/// Between two names, so that a search never matches across them.
const _separator = '\u001f';

class _Entry {
  const _Entry({required this.id, required this.text, required this.codes});

  final String id;

  /// Every name, normalised with [normalizeSearch].
  final String text;
  final List<String> codes;
}
