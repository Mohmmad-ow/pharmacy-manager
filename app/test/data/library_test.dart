import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/library/library_store.dart';
import 'package:pharmacy_manager/data/library/library_updater.dart';
import 'package:pharmacy_manager/domain/audit/audit_entry.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/library/library.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/security/public_keys.dart';

import '../support/test_app.dart';
import '../support/test_library.dart';

LibraryItem demoxil({
  String strength = '500 mg',
  String category = 'antibiotic',
  int price = 3000,
  int official = 3500,
  int pack = 28,
}) => LibraryItem(
  id: 'S1',
  tradeNameAr: 'ديموكسيل',
  tradeNameEn: 'Demoxil',
  scientificName: 'Amoxicillin',
  strength: strength,
  form: 'capsule',
  category: category,
  baseUnit: 'كبسولة',
  packSize: pack,
  stripSize: 14,
  barcodes: const ['2000000000015'],
  packPrice: Iqd(price),
  officialPackPrice: Iqd(official),
  prescriptionOnly: true,
);

Matcher problem(LibraryProblem p) =>
    throwsA(isA<LibraryException>().having((e) => e.problem, 'problem', p));

void main() {
  late Directory dir;
  late AppServices s;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('library');
    s = testServices();
  });
  tearDown(() async {
    await s.database.close();
    dir.deleteSync(recursive: true);
  });
  LibraryStore store() =>
      LibraryStore(dir, publicKey: hexBytes(testSigningPublic));

  Future<LibraryMergeResult> merge(List<LibraryItem> items) =>
      s.libraryLinks.merge(items, userId: 'owner');

  test('verifies a file signed by the Go tool', () async {
    final v = jsonDecode(
      File('test/fixtures/licensing_vectors.json').readAsStringSync(),
    ) as Map;
    final db = await verifyLibrary(
      Uint8List.fromList(hexBytes(v['library_signed'] as String)),
      hexBytes(v['signing_public'] as String),
    );
    expect(db, hexBytes(v['library_db'] as String));
  });

  test('installs, reopens, and refuses bad, older and newer files', () async {
    final good = await testLibraryFile([demoxil()]);
    final lib = await store().install(good);
    expect(lib.info.version, '2026-12');
    expect(lib.byCode('02000000000015')!.id, 'S1');
    final again = (await store().installed())!;
    expect(again.items.single.officialPackPrice, const Iqd(3500));
    expect(again.items.single.matches(normalizeSearch('ديمو')), isTrue);

    final st = store();
    await expectLater(
      st.install(Uint8List.fromList([...good]..last ^= 1)),
      problem(LibraryProblem.badSignature),
    );
    await expectLater(
      st.install(Uint8List.fromList(utf8.encode('x' * 200))),
      problem(LibraryProblem.unreadable),
    );
    await expectLater(
      st.install(await testLibraryFile([demoxil()], version: '2026-11')),
      problem(LibraryProblem.older),
    );
    await expectLater(
      st.install(await testLibraryFile([demoxil()], format: '2')),
      problem(LibraryProblem.newerFormat),
    );
    expect((await store().installed())!.info.version, '2026-12');

    // A file changed on disk is not trusted.
    st.file.writeAsBytesSync([...good]..last ^= 1);
    expect(await store().installed(), isNull);
  });

  test('add: price from the pharmacy, everything else filled', () async {
    final id = await s.libraryLinks.add(
      demoxil(),
      packPrice: const Iqd(3250),
      minPacks: 2,
      scannedCode: '2000000000022',
      userId: 'owner',
    );
    final m = (await s.catalogue.medicine(id))!;
    expect(m.scientificName, 'Amoxicillin');
    expect(m.minStockBase, 56);
    expect(m.priceIqd, const Iqd(116));
    // 3,500 / 28 = 125 exactly.
    expect(m.officialPriceIqd, const Iqd(125));
    expect(m.units.map((u) => (u.basePerUnit, u.priceIqd?.value)), [
      (28, 3250),
      (14, null),
      (1, null),
    ]);
    for (final code in ['2000000000015', '2000000000022']) {
      expect((await s.catalogue.findByCode(code, today: s.today))!.id, id);
    }
    expect(await s.libraryLinks.medicineFor('S1'), id);
    // A barcode another medicine owns stops it, and nothing is half-added.
    await expectLater(
      s.libraryLinks.add(demoxil(), packPrice: Iqd.zero, userId: 'owner'),
      throwsStateError,
    );
    expect(
      await s.catalogue.watchMedicines(today: s.today).first,
      hasLength(1),
    );
  });

  test(
    'update: untouched values follow, edited ones become differences',
    () async {
      final id = await s.libraryLinks.add(
        demoxil(),
        packPrice: const Iqd(3000),
        userId: 'owner',
      );
      // The same library changes nothing.
      expect((await merge([demoxil()])).updated, 0);

      final m = (await s.catalogue.medicine(id))!;
      await s.catalogue.saveMedicine(
        MedicineDraft(
          id: id,
          tradeNameAr: m.tradeNameAr,
          tradeNameEn: m.tradeNameEn,
          scientificName: m.scientificName,
          strength: m.strength,
          form: m.form,
          category: 'my shelf A',
          barcode: m.barcode,
          baseUnit: m.baseUnit,
          priceIqd: m.priceIqd,
          officialPriceIqd: m.officialPriceIqd,
          prescriptionOnly: m.prescriptionOnly,
          units: m.units,
        ),
        userId: 'owner',
      );
      // The edit alone is not a difference.
      expect(await s.libraryLinks.differences([demoxil()]), isEmpty);

      final next = demoxil(
        strength: '500 mg/cap',
        category: 'antibacterial',
        price: 3500,
      );
      final r = await merge([next]);
      expect((r.updated, r.differences), (1, 1));
      final after = (await s.catalogue.medicine(id))!;
      expect(after.strength, '500 mg/cap');
      expect(after.priceIqd, const Iqd(125));
      expect(after.units.first.priceIqd, const Iqd(3500));
      expect(after.category, 'my shelf A');
      expect(
        await s.audit.list(action: AuditAction.libraryMerge),
        hasLength(1),
      );

      // Keep mine: not asked again until the library changes it once more.
      final d = await s.libraryLinks.differences([next]);
      expect(d.single.field, LibraryField.category);
      await s.libraryLinks.resolve(d, takeLibrary: false, userId: 'owner');
      expect(await s.libraryLinks.differences([next]), isEmpty);
      expect((await merge([next])).updated, 0);
      expect((await s.catalogue.medicine(id))!.category, 'my shelf A');

      final third = demoxil(
        strength: '500 mg/cap',
        category: 'penicillins',
        price: 3500,
      );
      final d3 = await s.libraryLinks.differences([third]);
      await s.libraryLinks.resolve(d3, takeLibrary: true, userId: 'owner');
      expect((await s.catalogue.medicine(id))!.category, 'penicillins');
      expect(await s.libraryLinks.differences([third]), isEmpty);
    },
  );

  test('another pack size never changes the price', () async {
    final id = await s.libraryLinks.add(
      demoxil(),
      packPrice: const Iqd(3000),
      userId: 'owner',
    );
    await merge([demoxil(pack: 14, price: 1600, official: 1750)]);
    expect(
      (await s.catalogue.medicine(id))!.units.first.priceIqd,
      const Iqd(3000),
    );
  });

  test('removed items are kept and marked, and unmarked when back', () async {
    final id = await s.libraryLinks.add(
      demoxil(),
      packPrice: const Iqd(3000),
      userId: 'owner',
    );
    Future<bool> marked() async =>
        (await s.database.select(s.database.medicines).getSingle())
            .libraryRemoved;
    expect((await merge([])).removed, 1);
    expect(await marked(), isTrue);
    expect(await s.catalogue.medicine(id), isNotNull);
    await merge([demoxil()]);
    expect(await marked(), isFalse);
  });

  test('a quick-added medicine is completed by its barcode', () async {
    final id = await s.catalogue.quickAdd(
      const QuickMedicine(
        name: 'demoxil my name',
        packPrice: Iqd(2750),
        packSize: 28,
        barcode: '2000000000015',
      ),
      userId: 'owner',
    );
    expect((await merge([demoxil()])).linked, 1);
    final m = (await s.catalogue.medicine(id))!;
    expect(m.tradeNameEn, 'demoxil my name');
    expect(m.tradeNameAr, 'ديموكسيل');
    expect(m.scientificName, 'Amoxicillin');
    expect(m.units.first.priceIqd, const Iqd(2750));
    expect(await s.catalogue.watchNeedsDetailsCount().first, 0);
    // Its own name and price are not differences.
    expect(await s.libraryLinks.differences([demoxil()]), isEmpty);
  });

  test('internet check: newer is downloaded, the rest is refused', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final file = await testLibraryFile([demoxil()], version: '2027-01');
    server.listen((r) {
      if (r.uri.path == '/m.json') {
        r.response.write('{"version":"2027-01","url":"l.phlib"}');
      } else if (r.uri.path == '/l.phlib') {
        r.response.add(file);
      } else {
        r.response.statusCode = 404;
      }
      r.response.close();
    });
    final base = 'http://127.0.0.1:${server.port}';
    final u = LibraryUpdater(manifestUrl: '$base/m.json', allowHttp: true);
    expect(await u.download('2026-12'), file);
    expect(await u.download('2027-01'), isNull);
    await expectLater(
      LibraryUpdater(manifestUrl: '$base/m.json').download(null),
      problem(LibraryProblem.offline),
    );
    await expectLater(
      LibraryUpdater(manifestUrl: '$base/none', allowHttp: true).download(null),
      problem(LibraryProblem.offline),
    );
  });
}
