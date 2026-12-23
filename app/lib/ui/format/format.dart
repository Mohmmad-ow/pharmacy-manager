import 'package:intl/intl.dart';

import '../../domain/money/money.dart';

/// Number, money and date formatting for the UI. Arabic uses Arabic-Indic
/// digits (٠١٢٣) unless the user chose Western digits.
class Formats {
  Formats({required this.languageCode, this.westernDigits = false});

  final String languageCode;
  final bool westernDigits;

  bool get _arabicDigits => languageCode == 'ar' && !westernDigits;

  static const _arabicIndic = [
    '٠',
    '١',
    '٢',
    '٣',
    '٤',
    '٥',
    '٦',
    '٧',
    '٨',
    '٩',
  ];

  /// Replaces Western digits, separators and % with their Arabic forms.
  String digits(String s) {
    if (!_arabicDigits) return s;
    final out = StringBuffer();
    for (final ch in s.runes) {
      final c = String.fromCharCode(ch);
      if (ch >= 0x30 && ch <= 0x39) {
        out.write(_arabicIndic[ch - 0x30]);
      } else if (c == ',') {
        out.write('٬');
      } else if (c == '.') {
        out.write('٫');
      } else if (c == '%') {
        out.write('٪');
      } else {
        out.write(c);
      }
    }
    return out.toString();
  }

  /// A code or phone number: receipt A-V-00005, batch AX-2310. Isolated in
  /// Arabic text, which would otherwise show its parts in reverse.
  String code(String s) =>
      languageCode == 'ar' ? '\u2066${digits(s)}\u2069' : digits(s);

  static final _grouped = NumberFormat('#,##0', 'en');

  String number(int n) => digits(_grouped.format(n));

  /// "12,500 د.ع" in Arabic, "IQD 12,500" in English.
  String money(Iqd amount) {
    final n = number(amount.value.abs());
    final sign = amount.isNegative ? '-' : '';
    return languageCode == 'ar' ? '$sign$n د.ع' : '${sign}IQD $n';
  }

  /// Day, month name and year in the user's language.
  String date(DateTime d) {
    final local = d.toLocal();
    final text = DateFormat.yMMMd(languageCode == 'ar' ? 'ar' : 'en')
        .format(local);
    // Normalise whatever digits intl produced, then apply the user's choice.
    return digits(_toWestern(text));
  }

  static String _toWestern(String s) => s.replaceAllMapped(
    RegExp('[٠-٩]'),
    (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0x0660 + 0x30),
  );
}

/// Reads a whole number typed with Western or Arabic-Indic digits, ignoring
/// thousands separators. Returns null if the text is not a number.
int? parseWhole(String text) {
  final t = _westernDigits(text).replaceAll(RegExp(r'[,\s٬]'), '');
  if (t.isEmpty) return null;
  return int.tryParse(t);
}

/// Reads an amount with up to two decimals and returns it ×100
/// (dollars to cents, or a rate to its stored form).
int? parseHundredths(String text) {
  final t = _westernDigits(text)
      .replaceAll(RegExp(r'[,\s٬]'), '')
      .replaceAll('٫', '.');
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  final frac = (m[2] ?? '').padRight(2, '0');
  return int.parse(m[1]!) * 100 + int.parse(frac);
}

/// Formats a value stored ×100 with two decimals (cents, rates).
String formatHundredths(int v) =>
    '${v ~/ 100}.${(v.abs() % 100).toString().padLeft(2, '0')}';

String _westernDigits(String s) => s.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
  final c = m[0]!.codeUnitAt(0);
  final base = c >= 0x06F0 ? 0x06F0 : 0x0660;
  return String.fromCharCode(c - base + 0x30);
});
