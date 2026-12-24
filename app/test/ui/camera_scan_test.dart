// Camera scanning (F03). The camera itself is replaced; the codes are drawn
// and read back by the real engine, so formats and text are covered too.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/domain/catalogue/gs1.dart';
import 'package:pharmacy_manager/ui/l10n/app_localizations.dart';
import 'package:pharmacy_manager/ui/scan/code_scanner.dart';

import '../support/fake_scanner.dart';
import '../support/test_app.dart';
import 'm2_flow_test.dart' show en, settle, stock;

/// Draws [data] and reads it with the formats of [target].
Future<String?> readBack(
  BarcodeFormat format,
  String data, {
  bool gs1 = false,
  ScanTarget target = ScanTarget.pack,
}) async {
  final png = await BarcodeWriter(format, gs1: gs1).toPng(data, size: 400);
  final b = await BarcodeReader(formats: target.formats).read(png);
  return b == null ? null : codeOf(b);
}

void main() {
  const gtin = '9501101530003';
  const pack = '(01)0$gtin(17)281231(10)AB12(21)S-77';

  test('pack codes read as a USB scanner would type them', () async {
    expect(
      await readBack(BarcodeFormat.ean13, '2000000000015'),
      '2000000000015',
    );
    expect(await readBack(BarcodeFormat.ean8, '96385074'), '96385074');
    expect(await readBack(BarcodeFormat.code128, 'AB-1234'), 'AB-1234');

    final raw = await readBack(BarcodeFormat.dataMatrix, pack, gs1: true);
    final d = parseGs1(raw!)!;
    expect(d.gtin, '0$gtin');
    expect(d.expiry, DateTime.utc(2028, 12, 31));
    expect(d.batch, 'AB12');
    expect(d.serial, 'S-77');
    expect(productCodeOf(raw), gtin);
  });

  test('the activation scan reads QR codes only', () async {
    const code = 'ABCDE-FGHJK-MNPQR';
    const target = ScanTarget.activation;
    expect(await readBack(BarcodeFormat.qrCode, code, target: target), code);
    expect(await readBack(BarcodeFormat.ean13, gtin, target: target), isNull);
  });

  test('an ordinary barcode is its own product code', () {
    expect(productCodeOf(' 6291100000029 '), '6291100000029');
    expect(productCodeOf('Panadol'), 'Panadol');
    // A case code keeps its 14 digits.
    expect(productCodeOf('0119501101530000'), '19501101530000');
  });

  testWidgets('scanning at the counter adds to the cart', (t) async {
    final camera = useFakeScanner();
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: gtin);
    await pumpApp(t, prefs: en, services: s);

    // Going back without a code changes nothing.
    await t.tap(find.byKey(const Key('sell-camera')));
    await settle(t);
    expect(find.byKey(const Key('complete-sale')), findsOneWidget);
    expect(find.byKey(const Key('line-qty-0')), findsNothing);

    camera.next = '010${gtin}17281231';
    await t.tap(find.byKey(const Key('sell-camera')));
    await settle(t);
    expect(find.byKey(const Key('line-qty-0')), findsOne);
    final box = t.widget<TextField>(find.byKey(const Key('sell-search')));
    expect(box.controller!.text, isEmpty);
    // The keyboard stays closed.
    expect(box.focusNode!.hasFocus, isFalse);
    expect(camera.targets, everyElement(ScanTarget.pack));
  });

  testWidgets('an unknown code offers to add the medicine', (t) async {
    final camera = useFakeScanner()..next = '2000000000015';
    await pumpApp(t, prefs: en);
    await t.tap(find.byKey(const Key('sell-camera')));
    await settle(t);
    expect(find.text('Barcode 2000000000015 is not in the list'), findsOne);
    await t.tap(find.byKey(const Key('code-add')));
    await settle(t);
    // The barcode field has its own camera button.
    camera.next = '010$gtin';
    await t.ensureVisible(find.byKey(const Key('quick-camera')));
    await t.tap(find.byKey(const Key('quick-camera')));
    await settle(t);
    final field = t.widget<TextField>(find.byKey(const Key('quick-barcode')));
    expect(field.controller!.text, gtin);
  });

  testWidgets('scanning a delivery fills batch and expiry', (t) async {
    final camera = useFakeScanner()
      ..next = '010${gtin}1728123110AB12\u001d21S-77';
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: gtin);
    await pumpApp(t, prefs: en, services: s);
    await t.tap(find.text('Receive stock').first);
    await settle(t);
    await t.tap(find.byKey(const Key('receive-camera')));
    await settle(t);
    expect(find.textContaining('Amoxil'), findsWidgets);
    expect(find.text('AB12'), findsOneWidget);
    expect(camera.targets, [ScanTarget.pack]);
  });

  testWidgets('the stock list finds a scanned medicine', (t) async {
    useFakeScanner().next = gtin;
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: gtin);
    await stock(t, s, name: 'Panadol', barcode: '6291000000011');
    await pumpApp(t, prefs: en, services: s);
    await t.tap(find.text('Medicines & stock').first);
    await settle(t);
    expect(find.textContaining('Panadol'), findsWidgets);
    await t.tap(find.byKey(const Key('stock-camera')));
    await settle(t);
    expect(find.textContaining('Amoxil'), findsWidgets);
    expect(find.textContaining('Panadol'), findsNothing);
  });

  testWidgets('no camera button where there is no camera scanning', (t) async {
    // The tests run on a PC, where the real scanner is not available.
    await pumpApp(t, prefs: en);
    expect(find.byType(ScanButton), findsNothing);
  });

  testWidgets('camera problems are explained in Arabic', (t) async {
    var retries = 0;
    Future<void> show(ScannerException e) => t.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: ScanProblem(e, onRetry: () => retries++),
      ),
    );
    await show(const CameraPermissionException());
    await t.pumpAndSettle();
    expect(find.textContaining('إذن استخدام الكاميرا'), findsOneWidget);
    await t.tap(find.byKey(const Key('scan-retry')));
    expect(retries, 1);
    await show(const CameraNotFoundException());
    expect(find.textContaining('لم يتم العثور على كاميرا'), findsOneWidget);
    await show(const CameraInUseException());
    expect(find.textContaining('تطبيق آخر'), findsOneWidget);
  });
}
