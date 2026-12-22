import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/support/app_log.dart';
import 'package:pharmacy_manager/data/support/support_report.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/labels/instruction.dart';
import 'package:pharmacy_manager/domain/money/money.dart';

import '../support/test_app.dart';

void main() {
  test('templates and one default per medicine', () async {
    final s = testServices();
    addTearDown(s.database.close);
    final repo = s.instructions;
    await expectLater(repo.save(const Instruction()), throwsArgumentError);
    final id = await repo.save(
      const Instruction(
        title: 'Evening',
        dose: 'x',
        times: {DayTime.evening},
        food: FoodTiming.withFood,
        durationDays: 5,
        note: 'n',
      ),
    );
    final t = (await repo.templates()).single;
    expect(
      (t.timesMask, t.food, t.durationDays, t.note),
      ('0010', FoodTiming.withFood, 5, 'n'),
    );
    final m = await s.catalogue.quickAdd(
      const QuickMedicine(name: 'A', packPrice: Iqd(1000)),
      userId: 'owner',
    );
    await repo.save(Instruction(medicineId: m, dose: 'one'));
    await repo.save(Instruction(medicineId: m, dose: 'two'));
    expect((await repo.forMedicine(m))!.dose, 'two');
    expect(await repo.templates(), hasLength(1));
    await repo.delete(id);
    expect(await repo.templates(), isEmpty);
  });

  test('the support file holds no names, prices or error messages', () async {
    final s = testServices();
    addTearDown(s.database.close);
    final dir = Directory.systemTemp.createTempSync('log');
    addTearDown(() => dir.deleteSync(recursive: true));
    await s.catalogue.quickAdd(
      const QuickMedicine(name: 'SecretMed', packPrice: Iqd(98765)),
      userId: 'owner',
    );
    await s.settings.write('pharmacy_name', 'SecretPharmacy');
    final log = AppLog(File('${dir.path}/errors.log'));
    try {
      throw StateError('customer SecretCustomer 0770');
    } on StateError catch (e, st) {
      log.record(
        e,
        StackTrace.fromString(
          'SecretCustomer\n#0 f (package:a/b.dart:1:2)\n$st',
        ),
      );
    }
    final text = await supportReport(s, log: log);
    expect(text, contains('medicines: 1'));
    expect(text, contains('integrity: ok'));
    expect(text, contains('StateError'));
    expect(text, contains('package:a/b.dart:1:2'));
    expect(text, isNot(contains('Secret')));
    expect(text, isNot(contains('98765')));

    // The log stays small.
    for (var i = 0; i < 3; i++) {
      log.file.writeAsStringSync('x\n' * AppLog.maxBytes);
      log.record('e', null);
      expect(log.file.lengthSync(), lessThan(AppLog.maxBytes * 1.1));
    }
  });
}
