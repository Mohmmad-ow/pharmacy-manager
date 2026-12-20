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
