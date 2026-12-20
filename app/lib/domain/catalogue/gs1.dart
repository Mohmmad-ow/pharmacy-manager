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
  var s = raw.trim();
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
  s = s.replaceAll('<GS>', _gs).replaceAll('|', _gs);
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
    // No separator: a batch number may run into "17YYMMDD" or "21serial".
    if (ai == '10' && end == s.length) {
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

/// Finds where a batch number ends when the scanner dropped the separator
/// before a trailing `17YYMMDD` expiry or a `21` serial of 8 or more
/// characters. Returns the batch part, or null to keep the whole value.
(String,)? _splitRunOn(String v) {
  final exp = RegExp(r'17(\d{6})$').firstMatch(v);
  if (exp != null && exp.start > 0 && _gsDate(exp[1]!) != null) {
    return (v.substring(0, exp.start),);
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
