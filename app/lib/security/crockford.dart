/// Crockford Base32: digits and upper-case letters without I, L, O and U, so
/// codes can be read aloud. Matches tools/licensing/internal/crockford.
library;

import 'dart:typed_data';

const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

String crockfordEncode(List<int> bytes) {
  final out = StringBuffer();
  var buf = 0;
  var bits = 0;
  for (final b in bytes) {
    buf = ((buf << 8) | b) & 0xFFFF;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      out.write(_alphabet[(buf >> bits) & 31]);
    }
  }
  if (bits > 0) out.write(_alphabet[(buf << (5 - bits)) & 31]);
  return out.toString();
}

/// Reads Base32 text. Dashes and spaces are ignored, letters may be lower
/// case, and O, I and L are read as 0, 1 and 1. Throws [FormatException].
Uint8List crockfordDecode(String text) {
  final out = BytesBuilder();
  var buf = 0;
  var bits = 0;
  for (var c in text.toUpperCase().split('')) {
    if (c == '-' || c.trim().isEmpty) continue;
    if (c == 'O') c = '0';
    if (c == 'I' || c == 'L') c = '1';
    final v = _alphabet.indexOf(c);
    if (v < 0) throw FormatException('Unexpected character "$c"');
    buf = ((buf << 5) | v) & 0xFFFF;
    bits += 5;
    if (bits >= 8) {
      bits -= 8;
      out.addByte((buf >> bits) & 0xFF);
    }
  }
  return out.toBytes();
}

/// Splits text into dash-separated groups of [n].
String groupCode(String s, int n) {
  final parts = <String>[];
  for (var i = 0; i < s.length; i += n) {
    parts.add(s.substring(i, i + n > s.length ? s.length : i + n));
  }
  return parts.join('-');
}
