import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/repositories/drift_movement_repository.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/stock/movement.dart';
import 'package:pharmacy_manager/domain/stock/quantity.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late TestClock clock;
  late DriftMovementRepository repo;

  Future<void> seed() async {
    final now = clock.now.millisecondsSinceEpoch;
    MedicinesCompanion med(String id) => MedicinesCompanion.insert(
      id: id,
      pharmacyId: 'PHARM-1',
      deviceId: 'DEV-A',
      createdAt: now,
      updatedAt: now,
      tradeNameAr: 'بنادول',
      tradeNameEn: 'Panadol',
      scientificName: 'Paracetamol',
      strength: '500 mg',
      form: 'tablet',
      baseUnit: 'tablet',
      priceIqd: 250,
    );
    BatchesCompanion batch(String id, String medId) => BatchesCompanion.insert(
      id: id,
      pharmacyId: 'PHARM-1',
      deviceId: 'DEV-A',
      createdAt: now,
      updatedAt: now,
      medicineId: medId,
      batchNo: 'L-$id',
      expiryDate: '2027-06-30',
      costPerBaseIqd: 150,
    );
    await db.into(db.medicines).insert(med('M1'));
    await db.into(db.medicines).insert(med('M2'));
    await db.into(db.batches).insert(batch('B1', 'M1'));
    await db.into(db.batches).insert(batch('B2', 'M1'));
    await db.into(db.batches).insert(batch('B3', 'M2'));
  }

  setUp(() async {
    db = openTestDatabase();
    clock = TestClock();
    repo = DriftMovementRepository(db, testContext(clock));
    await seed();
  });
  tearDown(() => db.close());

  NewMovement stock(MovementKind kind, String batch, int qty) => NewMovement(
    kind: kind,
    batchId: batch,
    qtyBase: qty,
    refType: 'test',
    refId: 'R',
    userId: 'U1',
  );

  test('stock is the sum of movements per batch and per medicine', () async {
    await repo.append([
      stock(MovementKind.purchase, 'B1', 300),
      stock(MovementKind.bonus, 'B1', 30),
      stock(MovementKind.purchase, 'B2', 100),
      stock(MovementKind.purchase, 'B3', 50),
    ]);
    await repo.append([stock(MovementKind.sale, 'B1', -12)]);

    expect(await repo.batchStock('B1'), const Quantity(318));
    expect(await repo.batchStock('B2'), const Quantity(100));
    expect(await repo.medicineStock('M1'), const Quantity(418));
    expect(await repo.medicineStock('M2'), const Quantity(50));
    expect(await repo.batchStock('NONE'), Quantity.zero);
  });

  test('party balances are the sum of money movements', () async {
    NewMovement money(MovementKind k, PartyType t, String id, int amount) =>
        NewMovement(
          kind: k,
          partyType: t,
          partyId: id,
          amountIqd: amount,
          refType: 'test',
          refId: 'R',
          userId: 'U1',
        );
    await repo.append([
      money(MovementKind.purchase, PartyType.supplier, 'S1', 1500000),
      money(MovementKind.supplierPayment, PartyType.supplier, 'S1', -500000),
      money(MovementKind.saleOnAccount, PartyType.customer, 'C1', 42000),
    ]);
    expect(
      await repo.partyBalance(PartyType.supplier, 'S1'),
      const Iqd(1000000),
    );
    expect(await repo.partyBalance(PartyType.customer, 'C1'), const Iqd(42000));
    expect(await repo.partyBalance(PartyType.customer, 'S1'), Iqd.zero);
  });

  test('device_seq increases by one per movement on each device', () async {
    await repo.append([
      stock(MovementKind.purchase, 'B1', 10),
      stock(MovementKind.purchase, 'B2', 10),
    ]);
    await repo.append([stock(MovementKind.sale, 'B1', -1)]);
    final other = DriftMovementRepository(
      db,
      testContext(clock, deviceId: 'DEV-B'),
    );
    await other.append([stock(MovementKind.sale, 'B2', -1)]);

    final rows =
        await (db.select(db.movements)..orderBy([
              (m) => OrderingTerm.asc(m.deviceId),
              (m) => OrderingTerm.asc(m.deviceSeq),
            ]))
            .get();
    expect(
      [for (final r in rows) '${r.deviceId}:${r.deviceSeq}'],
      ['DEV-A:1', 'DEV-A:2', 'DEV-A:3', 'DEV-B:1'],
    );
  });

  test('rows carry pharmacy, device, ULID id and UTC timestamps', () async {
    final ids = await repo.append([stock(MovementKind.purchase, 'B1', 5)]);
    final row = await (db.select(
      db.movements,
    )..where((m) => m.id.equals(ids.single))).getSingle();
    expect(row.id, hasLength(26));
    expect(row.pharmacyId, 'PHARM-1');
    expect(row.deviceId, 'DEV-A');
    expect(row.createdAt, clock.now.millisecondsSinceEpoch);
    expect(row.kind, 'purchase');
  });

  test('a batch of movements is all-or-nothing', () async {
    await expectLater(
      repo.append([
        stock(MovementKind.purchase, 'B1', 5),
        stock(MovementKind.purchase, 'NO-SUCH-BATCH', 5),
      ]),
      throwsA(anything),
    );
    expect(await db.select(db.movements).get(), isEmpty);
  });

  test('the same device sequence cannot be written twice', () async {
    await repo.append([stock(MovementKind.purchase, 'B1', 5)]);
    final now = clock.now.millisecondsSinceEpoch;
    await expectLater(
      db
          .into(db.movements)
          .insert(
            MovementsCompanion.insert(
              id: 'X',
              pharmacyId: 'PHARM-1',
              deviceId: 'DEV-A',
              createdAt: now,
              updatedAt: now,
              deviceSeq: 1,
              kind: 'adjust',
              refType: 't',
              refId: 'r',
              userId: 'U1',
            ),
          ),
      throwsA(anything),
    );
  });

  test('movement kinds round-trip through their stored code', () {
    for (final k in MovementKind.values) {
      expect(MovementKind.fromCode(k.code), k);
    }
    expect(MovementKind.saleReturn.code, 'return');
  });
}
