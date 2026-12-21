import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/domain/accounts/accounts.dart';
import 'package:pharmacy_manager/domain/catalogue/gs1.dart';
import 'package:pharmacy_manager/domain/close/day_close.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/users/users.dart';

void main() {
  group('GS1 DataMatrix (F26)', () {
    const gs = '\u001d';

    test('GTIN, expiry, batch and serial with separators', () {
      final d = parseGs1('01062911000000121727033110AB12C${gs}21X9Y8Z7')!;
      expect(d.gtin, '06291100000012');
      expect(d.expiry, DateTime.utc(2027, 3, 31));
      expect(d.batch, 'AB12C');
      expect(d.serial, 'X9Y8Z7');
    });

    test('scanner symbology prefix and any order', () {
      final d = parseGs1(']d2010629110000001210LOT7${gs}17280100')!;
      expect(d.batch, 'LOT7');
      // Day 00 is the last day of the month.
      expect(d.expiry, DateTime.utc(2028, 1, 31));
    });

    test('separator dropped before a trailing expiry', () {
      final d = parseGs1('010629110000001210LOT717270331')!;
      expect(d.batch, 'LOT7');
      expect(d.expiry, DateTime.utc(2027, 3, 31));
    });

    test('human-readable brackets', () {
      final d = parseGs1('(01)06291100000012(17)270331(10)B-55')!;
      expect(d.gtin, '06291100000012');
      expect(d.batch, 'B-55');
    });

    test('plain barcodes and bad codes are not GS1', () {
      expect(parseGs1('6291100000012'), isNull); // EAN-13
      expect(parseGs1('01062911000000131727033110A'), isNull); // check digit
      expect(parseGs1('0106291100000012171399'), isNull); // month 13
      expect(parseGs1('hello'), isNull);
    });

    test('check digits and code matching', () {
      expect(gtinCheckDigitOk('6291100000012'), isTrue);
      expect(gtinCheckDigitOk('06291100000012'), isTrue);
      expect(gtinCheckDigitOk('6291100000013'), isFalse);
      expect(sameCode('6291100000012', '06291100000012'), isTrue);
      expect(sameCode('ABC', 'ABC'), isTrue);
      expect(sameCode('123', '1234'), isFalse);
      expect(sameCode('', ''), isTrue);
      expect(sameCode('1', ''), isFalse);
    });
  });

  group('WhatsApp reminders (F10)', () {
    test('Iraqi numbers as people write them', () {
      expect(internationalPhone('0770 123 4567'), '9647701234567');
      expect(internationalPhone('+964 770 123 4567'), '9647701234567');
      expect(internationalPhone('00964-0770-123-4567'), '9647701234567');
      expect(internationalPhone('٠٧٧٠١٢٣٤٥٦٧'), '9647701234567');
      expect(internationalPhone('7701234567'), '9647701234567');
      expect(internationalPhone('+44 20 7946 0958'), '442079460958');
      expect(internationalPhone('123'), isNull);
      expect(internationalPhone('01 555 1234'), isNull);
    });

    test('message and link', () {
      final m = reminderMessage(
        customerName: 'أبو علي',
        balance: const Iqd(125000),
        pharmacyName: 'الشفاء',
      );
      expect(m, contains('أبو علي'));
      expect(m, contains('125,000'));
      expect(m, contains('صيدلية الشفاء'));
      final u = whatsappLink('07701234567', m)!;
      expect(u.host, 'wa.me');
      expect(u.path, '/9647701234567');
      expect(u.queryParameters['text'], m);
      expect(whatsappLink('12', m), isNull);
      expect(groupThousands(-1234567), '-1,234,567');
      expect(groupThousands(999), '999');
    });
  });

  group('daily close (F11)', () {
    test('expected cash and profit', () {
      final d = DaySummary(
        day: DateTime.utc(2026, 12, 19),
        saleCount: 3,
        cashSales: const Iqd(100000),
        cardSales: const Iqd(20000),
        accountSales: const Iqd(30000),
        cashRefunds: const Iqd(5000),
        accountRefunds: const Iqd(2000),
        customerPaymentsCash: const Iqd(10000),
        supplierPaymentsCash: const Iqd(40000),
        expensesCash: const Iqd(8000),
        expensesOther: const Iqd(2000),
        costOfSales: const Iqd(90000),
        costOfReturns: const Iqd(4000),
      );
      expect(d.expectedCash, const Iqd(57000));
      expect(d.netSales, const Iqd(143000));
      expect(d.grossProfit, const Iqd(57000));
      expect(d.netProfit, const Iqd(47000));
      final back = DaySummary.decode(d.day, d.encode());
      expect(back.toJson(), d.toJson());
    });

    test('local day range is 24 hours', () {
      final r = dayRange(DateTime.utc(2026, 6, 1));
      expect(r.end - r.start, 24 * 3600 * 1000);
    });
  });

  group('PINs (F12)', () {
    test('Argon2id hash verifies and keeps its parameters', () async {
      const h = PinHasher.fast();
      final hash = await h.hash('2468');
      expect(hash, startsWith(r'$argon2id$v=19$m=64,t=1,p=1$'));
      expect(await h.verify('2468', hash), isTrue);
      expect(await h.verify('2469', hash), isFalse);
      // A hasher with other defaults still reads the stored parameters.
      expect(await const PinHasher().verify('2468', hash), isTrue);
      expect(await h.verify('2468', 'garbage'), isFalse);
      // Salted: the same PIN hashes differently.
      expect(await h.hash('2468'), isNot(hash));
    });

    test('PIN format and permissions', () {
      expect(validPin('1234'), isTrue);
      expect(validPin('12345678'), isTrue);
      expect(validPin('123'), isFalse);
      expect(validPin('12a4'), isFalse);
      const clerk = AppUser(id: 'c', name: 'C', role: Role.clerk);
      expect(clerk.canChangePrices || clerk.canSeeProfit, isFalse);
      expect(AppUser.soleOwner.canSeeProfit, isTrue);
    });
  });
}
