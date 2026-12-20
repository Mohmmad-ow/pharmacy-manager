import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/dev/demo_seed.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/stock/reports.dart';

import '../support/test_app.dart';

void main() {
  late AppServices s;

  setUp(() => s = testServices());
  tearDown(() => s.database.close());

  Future<DemoSeedResult> seed() => seedDemoData(
    catalogue: s.catalogue,
    purchases: s.purchases,
    settings: s.settings,
    today: s.today,
    userId: s.userId,
  );

  Future<Set<String>> names(StockFilter f) async => {
    for (final m
        in await s.catalogue.watchMedicines(filter: f, today: s.today).first)
      m.tradeNameEn,
  };

  test('seeds every stock state the M1 screens show', () async {
    final r = await seed();
    expect(r.medicines, 20);
    expect(r.suppliers, 3);
    expect(r.invoices, 5);

    expect(await names(StockFilter.all), hasLength(20));
    expect(await names(StockFilter.out), {'Zithromax', 'Zyrtec'});
    expect(
      await names(StockFilter.low),
      containsAll(['Brufen', 'Amaryl', 'Ventolin Inhaler']),
    );

    final expired = await s.reports.expiring(
      ExpiryWindow.expired,
      today: s.today,
    );
    expect(expired.map((e) => e.batchNo).toSet(), {
      'CN-2311',
      'VC-0923',
      'OT-1123',
    });
    final soon = await s.reports.expiring(ExpiryWindow.days30, today: s.today);
    expect(soon.map((e) => e.batchNo).toSet(), {'AX-2310', 'OT-2402'});
    final in90 = await s.reports.expiring(ExpiryWindow.days90, today: s.today);
    expect(in90, hasLength(6));

    expect(await s.reports.reorder(), isNotEmpty);
    expect(await s.pharmacyName(), isNotNull);
  });

  test('does nothing when the database already has data', () async {
    await seed();
    final again = await seed();
    expect(again.skipped, isTrue);
    expect(await s.catalogue.suppliers(), hasLength(3));
  });
}
