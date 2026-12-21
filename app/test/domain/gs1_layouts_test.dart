import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/domain/catalogue/gs1.dart';

/// Pack codes laid out the way real packs and scanners produce them.
///
/// These follow the published layouts: the GS1 General Specifications example
/// GTIN, and the EU FMD / Saudi SFDA order (01, 21, 17, 10). They are not yet
/// scans of real packs sold in Iraq; issue #64 tracks checking them with a
/// real scanner and real packs.
void main() {
  const gs = '\u001d';
  // GS1's own example GTIN, used throughout the GS1 standards.
  const gtin = '09506000134352';

  test('the GS1 example GTIN has a valid check digit', () {
    expect(gtinCheckDigitOk(gtin), isTrue);
    expect(gtinCheckDigitOk('9506000134352'), isTrue); // as EAN-13
  });

  test('GS1 General Specifications example in brackets', () {
    final d = parseGs1('(01)$gtin(17)201225(10)ABC123')!;
    expect(d.gtin, gtin);
    expect(d.expiry, DateTime.utc(2020, 12, 25));
    expect(d.batch, 'ABC123');
  });

  group('EU FMD / SFDA order: 01, 21 serial, 17, 10 batch', () {
    const serial = 'PK7Q2M9X4T1B';
    const batch = 'LOT2604';

    test('with the separator and DataMatrix prefix', () {
      final d = parseGs1(']d201${gtin}21$serial${gs}1727043010$batch')!;
      expect(d.gtin, gtin);
      expect(d.serial, serial);
      expect(d.expiry, DateTime.utc(2027, 4, 30));
      expect(d.batch, batch);
    });

    test('separator dropped by a keyboard-wedge scanner', () {
      final d = parseGs1('01${gtin}21${serial}1727043010$batch')!;
      expect(d.serial, serial);
      expect(d.expiry, DateTime.utc(2027, 4, 30));
      expect(d.batch, batch);
    });

    test('a serial holding "17" and digits is not split at a bad date', () {
      // "17991231" would be 2099: not a likely expiry, so the serial stays
      // whole up to the real one.
      final d = parseGs1('01${gtin}21A17991231B1727043010$batch')!;
      expect(d.serial, 'A17991231B');
      expect(d.expiry, DateTime.utc(2027, 4, 30));
      expect(d.batch, batch);
    });

    test('expiry last, with day 00 meaning the end of the month', () {
      final d = parseGs1('01${gtin}21$serial${gs}10$batch${gs}17270400')!;
      expect(d.serial, serial);
      expect(d.batch, batch);
      expect(d.expiry, DateTime.utc(2027, 4, 30));
    });
  });

  group('separators scanners send in place of GS', () {
    for (final sep in ['<GS>', '^]', '\u241d', '|']) {
      test('"$sep"', () {
        final d = parseGs1('01${gtin}10B-77${sep}21SN001${sep}17280131')!;
        expect(d.batch, 'B-77');
        expect(d.serial, 'SN001');
        expect(d.expiry, DateTime.utc(2028, 1, 31));
      });
    }

    test('a leading FNC1 passed on as GS', () {
      final d = parseGs1('${gs}01${gtin}17280131')!;
      expect(d.gtin, gtin);
      expect(d.expiry, DateTime.utc(2028, 1, 31));
    });
  });

  group('scanner typing with the Arabic keyboard layout on', () {
    test('upper-case batch letters come back', () {
      // "AB12" typed on Arabic (101): Shift+A = kasra, Shift+B = لآ.
      final typed = '01${gtin}1727043010\u0650\u0644\u062212';
      final d = parseGs1(typed)!;
      expect(d.batch, 'AB12');
      expect(d.expiry, DateTime.utc(2027, 4, 30));
    });

    test('lower-case letters and a dropped separator', () {
      // "lot5" → م خ ف 5, serial "sn9" → س ى 9.
      final typed = '01${gtin}21سى91727043010مخف5';
      final d = parseGs1(typed)!;
      expect(d.serial, 'sn9');
      expect(d.batch, 'lot5');
    });

    test('Arabic-Indic digits', () {
      final d = parseGs1('٠١٠٩٥٠٦٠٠٠١٣٤٣٥٢١٧٢٧٠٤٣٠')!;
      expect(d.gtin, gtin);
      expect(d.expiry, DateTime.utc(2027, 4, 30));
    });

    test('plain text without Arabic is left alone', () {
      expect(latinFromArabicLayout('AB[1]/x'), 'AB[1]/x');
    });
  });

  group('known limits', () {
    test('a batch running straight into a serial stays one value', () {
      // Without the separator, "10LOT9" + "21SER" cannot be told apart from a
      // batch "LOT921SER"; the expiry before it is still read.
      final d = parseGs1('01${gtin}1727043010LOT921SER')!;
      expect(d.expiry, DateTime.utc(2027, 4, 30));
      expect(d.batch, 'LOT921SER');
      expect(d.serial, isNull);
    });

    test('a cut-off scan is refused rather than half read', () {
      expect(parseGs1('01${gtin.substring(0, 10)}'), isNull);
      expect(parseGs1('01${gtin}17270'), isNull);
    });
  });
}
