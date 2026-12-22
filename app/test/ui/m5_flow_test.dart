import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/bootstrap.dart';
import 'package:pharmacy_manager/data/library/library_store.dart';
import 'package:pharmacy_manager/domain/catalogue/catalogue.dart';
import 'package:pharmacy_manager/domain/library/library.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/security/public_keys.dart';
import 'package:pharmacy_manager/ui/l10n/app_localizations.dart';
import 'package:pharmacy_manager/ui/labels/label_screen.dart';
import 'package:pharmacy_manager/ui/library/add_from_library.dart';
import 'package:pharmacy_manager/ui/library/library_screen.dart';
import 'package:pharmacy_manager/ui/services_scope.dart';
import 'package:pharmacy_manager/ui/stock/quick_add.dart';
import 'package:pharmacy_manager/ui/support/support_tile.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import '../support/test_app.dart';
import '../support/test_library.dart';

LibraryItem item({String category = 'a'}) => LibraryItem(
  id: 'S1',
  tradeNameAr: 'ديموكسيل',
  tradeNameEn: 'Demoxil',
  scientificName: 'Amoxicillin',
  strength: '500 mg',
  form: 'capsule',
  category: category,
  baseUnit: 'capsule',
  packSize: 28,
  barcodes: const ['2000000000015'],
  packPrice: const Iqd(3000),
);

Future<AppServices> pump(
  WidgetTester t,
  Widget home, {
  List<LibraryItem>? library,
  bool demo = false,
  Size size = const Size(1000, 1400),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  LibraryStore? store;
  if (library != null) {
    await t.runAsync(() async {
      final dir = Directory.systemTemp.createTempSync('uilib');
      addTearDown(() => dir.deleteSync(recursive: true));
      store = LibraryStore(dir, publicKey: hexBytes(testSigningPublic));
      await store!.install(await testLibraryFile(library));
    });
  }
  final s = testServices(library: store, demo: demo);
  addTearDown(() async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(s.database.close);
  });
  const prefs = ThemePrefs(locale: Locale('en'));
  await t.pumpWidget(
    ServicesScope(
      services: s,
      child: MaterialApp(
        locale: prefs.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: buildTheme(prefs, Brightness.light),
        home: home,
      ),
    ),
  );
  await t.pumpAndSettle();
  return s;
}

Widget button(Future<void> Function(BuildContext) go) => Scaffold(
  body: Builder(
    builder: (c) => TextButton(onPressed: () => go(c), child: const Text('go')),
  ),
);

void main() {
  testWidgets('add from the library by search', (t) async {
    MedicineSummary? got;
    final s = await pump(
      t,
      button((c) async => got = await showAddMedicine(c)),
      library: [item()],
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('library-search')), 'amoxi');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('library-S1')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('library-price')), '');
    await t.tap(find.byKey(const Key('library-add')));
    await t.pumpAndSettle();
    expect(find.text('Enter the pack price'), findsOneWidget);
    await t.enterText(find.byKey(const Key('library-price')), '3250');
    await t.enterText(find.byKey(const Key('library-min')), '2');
    await t.tap(find.byKey(const Key('library-add')));
    await t.pumpAndSettle();
    final m = (await s.catalogue.medicine(got!.id))!;
    expect(m.units.first.priceIqd, const Iqd(3250));
    expect(m.minStockBase, 56);

    // Picking it again gives the same medicine, not a copy.
    final first = got!.id;
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('library-S1')));
    await t.pumpAndSettle();
    expect(got!.id, first);
  });

  testWidgets('not in the library: quick add keeps the typed name', (t) async {
    await pump(t, button(showAddMedicine), library: [item()]);
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('library-search')), 'Zzz');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('library-not-found')));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Zzz'), findsOneWidget);
  });

  testWidgets('an unknown barcode opens the library item', (t) async {
    MedicineSummary? got;
    await pump(
      t,
      button((c) async => got = await resolveUnknownCode(c, '2000000000015')),
      library: [item()],
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('library-add')));
    await t.pumpAndSettle();
    expect(got!.tradeNameEn, 'Demoxil');
  });

  testWidgets('differences: keep mine and take the library', (t) async {
    final s = await pump(
      t,
      button(
        (c) => Navigator.of(
          c,
        ).push(MaterialPageRoute<void>(builder: (_) => const LibraryScreen())),
      ),
      library: [item(category: 'new')],
      size: const Size(360, 1400),
    );
    final id = await s.libraryLinks.add(
      item(category: 'old'),
      packPrice: const Iqd(3000),
      userId: 'owner',
    );
    await s.database.customStatement("UPDATE medicines SET category = 'mine'");
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    expect(find.text('Yours: mine'), findsOneWidget);
    expect(find.text('Library: new'), findsOneWidget);
    await t.tap(find.text("Take the library's"));
    await t.pumpAndSettle();
    expect(find.text('Yours: mine'), findsNothing);
    expect((await s.catalogue.medicine(id))!.category, 'new');
  });

  testWidgets('label: pattern, dose, save for the medicine, print', (t) async {
    late String id;
    final s = await pump(
      t,
      button(
        (c) => Navigator.of(c).push(
          MaterialPageRoute<void>(
            builder: (_) => LabelScreen(medicineId: id, medicine: 'Demoxil'),
          ),
        ),
      ),
      demo: true,
      size: const Size(360, 1400),
    );
    id = await s.catalogue.quickAdd(
      const QuickMedicine(name: 'Demoxil', packPrice: Iqd(1000)),
      userId: 'owner',
    );
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    // Nothing to print yet.
    await t.tap(find.byKey(const Key('label-print')));
    await t.pump();
    expect(find.text('Write a dose, a time or a note first'), findsOneWidget);
    await t.pumpAndSettle(const Duration(seconds: 5));

    await t.tap(find.byKey(const Key('pattern-1010')));
    await t.enterText(find.byKey(const Key('label-dose')), 'one capsule');
    await t.enterText(find.byKey(const Key('label-days')), '7');
    await t.tap(find.byKey(const Key('label-default')));
    await t.pumpAndSettle();
    final saved = (await s.instructions.forMedicine(id))!;
    expect(
      (saved.timesMask, saved.dose, saved.durationDays),
      ('1010', 'one capsule', 7),
    );
    await t.tap(find.byKey(const Key('label-print')));
    await t.pumpAndSettle();
    final label = find.byType(LabelView);
    expect(
      find.descendant(
        of: label,
        matching: find.text('After food · For 7 days'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: label, matching: find.byIcon(Icons.check_box)),
      findsNWidgets(2),
    );
    // Demo prints are marked.
    expect(find.byKey(const Key('demo-print-mark')), findsOneWidget);
  });

  testWidgets('the support file is shown before it is saved', (t) async {
    await pump(t, const Scaffold(body: SupportTile()));
    await t.tap(find.byKey(const Key('support-file')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('support-text')), findsOneWidget);
  });
}
