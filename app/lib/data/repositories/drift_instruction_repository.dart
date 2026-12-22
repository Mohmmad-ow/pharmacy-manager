import 'package:drift/drift.dart';

import '../../domain/device_context.dart';
import '../../domain/ids/ulid.dart';
import '../../domain/labels/instruction.dart';
import '../../domain/repositories.dart';
import '../db/app_database.dart';

class DriftInstructionRepository implements InstructionRepository {
  DriftInstructionRepository(this._db, this._ctx, {UlidGenerator? ids})
    : _ids = ids ?? ulids;

  final AppDatabase _db;
  final DeviceContext _ctx;
  final UlidGenerator _ids;

  static Instruction _map(InstructionTemplate t) => Instruction(
    id: t.id,
    medicineId: t.medicineId,
    title: t.title,
    dose: t.dose,
    times: Instruction.parseMask(t.timesMask),
    food: FoodTiming.fromCode(t.food),
    durationDays: t.durationDays,
    note: t.note ?? '',
  );

  @override
  Future<List<Instruction>> templates() async {
    final rows =
        await (_db.select(_db.instructionTemplates)
              ..where((t) => t.medicineId.isNull() & t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.title)]))
            .get();
    return rows.map(_map).toList();
  }

  @override
  Future<Instruction?> forMedicine(String medicineId) async {
    final rows =
        await (_db.select(_db.instructionTemplates)
              ..where(
                (t) => t.medicineId.equals(medicineId) & t.deletedAt.isNull(),
              )
              ..limit(1))
            .get();
    return rows.isEmpty ? null : _map(rows.first);
  }

  @override
  Future<String> save(Instruction i) => _db.transaction(() async {
    if (i.medicineId == null && i.title.trim().isEmpty) {
      throw ArgumentError('A template needs a name');
    }
    // One default per medicine: saving again replaces it.
    final id =
        i.id ??
        (i.medicineId == null ? null : (await forMedicine(i.medicineId!))?.id);
    final now = _ctx.nowMillis();
    final note = i.note.trim().isEmpty ? null : i.note.trim();
    if (id == null) {
      final fresh = _ids.next();
      await _db
          .into(_db.instructionTemplates)
          .insert(
            InstructionTemplatesCompanion.insert(
              id: fresh,
              pharmacyId: _ctx.pharmacyId,
              deviceId: _ctx.deviceId,
              createdAt: now,
              updatedAt: now,
              medicineId: Value(i.medicineId),
              title: i.title.trim(),
              dose: i.dose.trim(),
              timesMask: Value(i.timesMask),
              food: Value(i.food.code),
              durationDays: Value(i.durationDays),
              note: Value(note),
            ),
          );
      return fresh;
    }
    final old = await _row(id);
    await (_db.update(
      _db.instructionTemplates,
    )..where((t) => t.id.equals(id))).write(
      InstructionTemplatesCompanion(
        updatedAt: Value(now),
        version: Value(old.version + 1),
        title: Value(i.title.trim()),
        dose: Value(i.dose.trim()),
        timesMask: Value(i.timesMask),
        food: Value(i.food.code),
        durationDays: Value(i.durationDays),
        note: Value(note),
      ),
    );
    return id;
  });

  @override
  Future<void> delete(String id) async {
    final now = _ctx.nowMillis();
    final old = await _row(id);
    await (_db.update(
      _db.instructionTemplates,
    )..where((t) => t.id.equals(id))).write(
      InstructionTemplatesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        version: Value(old.version + 1),
      ),
    );
  }

  Future<InstructionTemplate> _row(String id) => (_db.select(
    _db.instructionTemplates,
  )..where((t) => t.id.equals(id))).getSingle();
}
