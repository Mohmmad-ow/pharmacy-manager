import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/data/db/app_database.dart';
import 'package:pharmacy_manager/data/repositories/drift_audit_log_repository.dart';
import 'package:pharmacy_manager/data/repositories/drift_settings_repository.dart';
import 'package:pharmacy_manager/domain/audit/audit_entry.dart';

import '../support/test_db.dart';

void main() {
  late AppDatabase db;
  late TestClock clock;

  setUp(() {
    db = openTestDatabase();
    clock = TestClock();
  });
  tearDown(() => db.close());

  group('audit log', () {
    test('records an entry with who, what, before and after', () async {
      final log = DriftAuditLogRepository(db, testContext(clock));
      final e = await log.record(
        action: AuditAction.priceChange,
        userId: 'U1',
        entityType: 'medicines',
        entityId: 'M1',
        before: '{"price_iqd":4000}',
        after: '{"price_iqd":4250}',
      );
      final listed = await log.list();
      expect(listed.single.id, e.id);
      expect(listed.single.action, AuditAction.priceChange);
      expect(listed.single.before, '{"price_iqd":4000}');
      expect(listed.single.after, '{"price_iqd":4250}');
      expect(listed.single.at, clock.now);
    });

    test('lists newest first and filters by action, user and time', () async {
      final log = DriftAuditLogRepository(db, testContext(clock));
      await log.record(action: AuditAction.priceChange, userId: 'U1');
      clock.advance(const Duration(hours: 1));
      await log.record(
        action: AuditAction.saleVoided,
        userId: 'U2',
        note: 'Wrong item',
      );
      clock.advance(const Duration(hours: 1));
      await log.record(action: AuditAction.priceChange, userId: 'U2');

      final all = await log.list();
      expect(all.map((e) => e.action), [
        AuditAction.priceChange,
        AuditAction.saleVoided,
        AuditAction.priceChange,
      ]);
      expect(
        (await log.list(action: AuditAction.saleVoided)).single.note,
        'Wrong item',
      );
      expect(await log.list(userId: 'U1'), hasLength(1));
      final start = DateTime.utc(2026, 12, 19, 9, 30);
      expect(await log.list(from: start), hasLength(2));
      expect(await log.list(to: start), hasLength(1));
      expect(await log.list(limit: 1), hasLength(1));
    });

    test('action codes round-trip', () {
      for (final a in AuditAction.values) {
        expect(AuditAction.fromCode(a.code), a);
      }
    });
  });

  group('settings', () {
    test('writes, reads and raises the version on change', () async {
      final s = DriftSettingsRepository(db, testContext(clock));
      expect(await s.read('language'), isNull);
      await s.write('language', 'ar');
      expect(await s.read('language'), 'ar');

      await s.write('language', 'ar'); // unchanged: no new version
      clock.advance(const Duration(minutes: 5));
      await s.write('language', 'en');
      expect(await s.read('language'), 'en');

      final row = await db.select(db.settings).getSingle();
      expect(row.version, 2);
      expect(row.updatedAt, clock.now.millisecondsSinceEpoch);
    });
  });
}
