/// Reading GS1 codes from medicine packs (F26, D20).
///
/// A pack's 2D DataMatrix holds Application Identifiers (AIs): `01` GTIN,
/// `17` expiry `YYMMDD`, `10` batch number and `21` serial number. Fixed-length
/// AIs need no separator; variable-length ones end with the group separator
/// (ASCII 29), which keyboard-wedge scanners often drop or send as another
/// character. Without it the parser still works when the variable fields come
/// last, and it splits a batch number from a trailing `17YYMMDD` expiry.
library;

/// What a GS1 code says about a pack.
class Gs1Data {
  const Gs1Data({this.gtin, this.expiry, this.batch, this.serial});

  /// 14 digits.
  final String? gtin;

  /// Calendar date (UTC midnight). Day `00` means the last day of the month.
  final DateTime? expiry;
  final String? batch;
  final String? serial;

  bool get isEmpty =>
      gtin == null && expiry == null && batch == null && serial == null;
}

const _gs = '\u001d';

/// Fixed lengths of the AIs that may appear before a variable one.
const _fixed = {'01': 14, '02': 14, '11': 6, '13': 6, '15': 6, '17': 6};

/// Variable-length AIs and their maximum length.
const _variable = {'10': 20, '21': 20, '240': 30, '30': 8, '710': 20};

/// Parses a scanned code. Returns null when it is not a GS1 element string
/// (an ordinary EAN-13 barcode, for example).
Gs1Data? parseGs1(String raw) {
  var s = latinFromArabicLayout(raw.trim());
  // Symbology identifiers some scanners prepend: ]d2 (DataMatrix), ]C1, ]Q3.
  for (final p in const [']d2', ']C1', ']Q3', ']e0']) {
    if (s.startsWith(p)) s = s.substring(p.length);
  }
  // Human-readable form: (01)06291234567893(17)270331(10)AB12
  if (s.startsWith('(')) {
    s = s.replaceAllMapped(RegExp(r'\((\d{2,4})\)'), (m) => '$_gs${m[1]}');
    if (s.startsWith(_gs)) s = s.substring(1);
  }
  // Some scanners send the separator as a visible character.
  s = s
      .replaceAll('<GS>', _gs)
      .replaceAll('^]', _gs)
      .replaceAll('\u241d', _gs) // ␝, the printable GS symbol
      .replaceAll('|', _gs);
  // A leading FNC1 is sometimes passed on as a separator.
  while (s.startsWith(_gs)) {
    s = s.substring(1);
  }
  if (!s.startsWith('01') && !s.startsWith('02')) return null;

  String? gtin, batch, serial;
  DateTime? expiry;
  var i = 0;
  while (i < s.length) {
    if (s[i] == _gs) {
      i++;
      continue;
    }
    final ai = _aiAt(s, i);
    if (ai == null) return null;
    i += ai.length;
    final fixed = _fixed[ai];
    if (fixed != null) {
      if (i + fixed > s.length) return null;
      final v = s.substring(i, i + fixed);
      if (!_digits.hasMatch(v)) return null;
      i += fixed;
      if (ai == '01' || ai == '02') {
        gtin = v;
        if (!gtinCheckDigitOk(v)) return null;
      } else if (ai == '17') {
        expiry = _gsDate(v);
        if (expiry == null) return null;
      }
      continue;
    }
    final max = _variable[ai]!;
    var end = s.indexOf(_gs, i);
    if (end < 0) end = s.length;
    var value = s.substring(i, end);
    // No separator: a batch or serial may run into a following
    // "17YYMMDD" expiry (EU and SFDA packs print 21, 17, 10 in that order).
    if (end == s.length) {
      final split = _splitRunOn(value);
      if (split != null) {
        value = split.$1;
        end = i + value.length;
      }
    }
    if (value.length > max) value = value.substring(0, max);
    if (ai == '10') batch = value;
    if (ai == '21') serial = value;
    i = end;
  }
  if (gtin == null) return null;
  return Gs1Data(gtin: gtin, expiry: expiry, batch: batch, serial: serial);
}

final _digits = RegExp(r'^\d+$');

String? _aiAt(String s, int i) {
  for (final len in const [2, 3]) {
    if (i + len > s.length) return null;
    final ai = s.substring(i, i + len);
    if (_fixed.containsKey(ai) || _variable.containsKey(ai)) return ai;
  }
  return null;
}

/// Finds where a batch or serial ends when the scanner dropped the separator
/// before an expiry: the first `17YYMMDD` inside the value that is a likely
/// date and is followed by the end, a batch (`10`) or a serial (`21`).
/// Returns the part before it, or null to keep the whole value.
///
/// A batch running straight into a serial (`10…21…` with no separator) cannot
/// be split safely and stays one value.
(String,)? _splitRunOn(String v) {
  for (final m in RegExp(r'17(\d{6})').allMatches(v)) {
    if (m.start == 0) continue;
    final rest = v.substring(m.end);
    if (rest.isNotEmpty && !rest.startsWith('10') && !rest.startsWith('21')) {
      continue;
    }
    final d = _gsDate(m[1]!);
    if (d == null || d.year < 2015 || d.year > 2050) continue;
    return (v.substring(0, m.start),);
  }
  return null;
}

DateTime? _gsDate(String yymmdd) {
  final y = 2000 + int.parse(yymmdd.substring(0, 2));
  final m = int.parse(yymmdd.substring(2, 4));
  final d = int.parse(yymmdd.substring(4, 6));
  if (m < 1 || m > 12 || d > 31) return null;
  if (d == 0) return DateTime.utc(y, m + 1, 0); // last day of the month
  final out = DateTime.utc(y, m, d);
  return out.month == m ? out : null;
}

/// Whether the last digit of a GTIN-8/12/13/14 is its check digit.
bool gtinCheckDigitOk(String gtin) {
  if (!_digits.hasMatch(gtin) || gtin.length < 8) return false;
  var sum = 0;
  for (var k = 0; k < gtin.length - 1; k++) {
    final digit = gtin.codeUnitAt(gtin.length - 2 - k) - 48;
    sum += k.isEven ? digit * 3 : digit;
  }
  return (10 - sum % 10) % 10 == gtin.codeUnitAt(gtin.length - 1) - 48;
}

/// The product code in a scan: the GTIN of a GS1 code, written as the EAN-13
/// printed on the pack when it is one, or the scan itself.
String productCodeOf(String raw) {
  final gtin = parseGs1(raw)?.gtin;
  if (gtin == null) return raw.trim();
  return gtin.startsWith('0') ? gtin.substring(1) : gtin;
}

/// Whether two scanned codes are the same product: equal text, or the same
/// GTIN written with a different number of leading zeros (EAN-13 inside a
/// GTIN-14, for example).
bool sameCode(String a, String b) {
  final x = a.trim(), y = b.trim();
  if (x == y) return true;
  if (x.isEmpty || y.isEmpty) return false;
  if (!_digits.hasMatch(x) || !_digits.hasMatch(y)) return false;
  if (x.length > 14 || y.length > 14) return false;
  return x.padLeft(14, '0') == y.padLeft(14, '0');
}

/// Undoes a keyboard-wedge scanner typing while the Arabic (101) keyboard
/// layout is active: each key then gives the Arabic character printed on it
/// (`A` → kasra, `B` → لآ, `.` → ز, …). Digits are unaffected, and
/// Arabic-Indic digits are turned into ASCII. Text with no Arabic character
/// is returned unchanged.
///
/// The mapping follows the Windows Arabic (101) layout; check it with a real
/// scanner (issue #64).
String latinFromArabicLayout(String s) {
  if (!RegExp('[\u0600-\u06FF\uFE70-\uFEFF]').hasMatch(s)) return s;
  var out = s;
  // Lam-alef pairs first: one key gives two characters.
  for (final e in _arabicPairs.entries) {
    out = out.replaceAll(e.key, e.value);
  }
  final b = StringBuffer();
  for (final r in out.runes) {
    final c = String.fromCharCode(r);
    b.write(_arabicKeys[c] ?? c);
  }
  return b.toString();
}

const _arabicPairs = {
  '\u0644\u0622': 'B', // لآ
  '\uFEF5': 'B',
  '\u0644\u0623': 'G', // لأ
  '\uFEF7': 'G',
  '\u0644\u0625': 'T', // لإ
  '\uFEF9': 'T',
  '\u0644\u0627': 'b', // لا
  '\uFEFB': 'b',
};

const _arabicKeys = {
  // Unshifted letters (lower case).
  'ض': 'q', 'ص': 'w', 'ث': 'e', 'ق': 'r', 'ف': 't', 'غ': 'y', 'ع': 'u',
  'ه': 'i', 'خ': 'o', 'ح': 'p', 'ش': 'a', 'س': 's', 'ي': 'd', 'ب': 'f',
  'ل': 'g', 'ا': 'h', 'ت': 'j', 'ن': 'k', 'م': 'l', 'ئ': 'z', 'ء': 'x',
  'ؤ': 'c', 'ر': 'v', 'ى': 'n', 'ة': 'm',
  // Punctuation keys that carry letters on the Arabic layout.
  'ج': '[', 'د': ']', 'ك': ';', 'ط': "'", 'و': ',', 'ز': '.', 'ظ': '/',
  'ذ': '`',
  // Shifted letters (upper case), as most batch numbers are.
  '\u064E': 'Q', '\u064B': 'W', '\u064F': 'E', '\u064C': 'R', 'إ': 'Y',
  '\u2018': 'U', '÷': 'I', '×': 'O', '؛': 'P', '\u0650': 'A', '\u064D': 'S',
  ']': 'D', '[': 'F', 'أ': 'H', 'ـ': 'J', '،': 'K', '/': 'L', '~': 'Z',
  '\u0652': 'X', '}': 'C', '{': 'V', 'آ': 'N', '\u2019': 'M',
  // Arabic-Indic and Eastern Arabic-Indic digits.
  '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
  '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9',
  '۰': '0', '۱': '1', '۲': '2', '۳': '3', '۴': '4',
  '۵': '5', '۶': '6', '۷': '7', '۸': '8', '۹': '9',
};
