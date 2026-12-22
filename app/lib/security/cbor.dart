/// A small CBOR reader (RFC 8949) for the activation payload: maps, text,
/// byte strings and integers. Anything else is refused.
library;

import 'dart:convert';
import 'dart:typed_data';

Object? decodeCbor(Uint8List bytes) {
  final r = _Reader(bytes);
  final v = r.read();
  if (r.pos != bytes.length) {
    throw const FormatException('Extra data after CBOR value');
  }
  return v;
}

class _Reader {
  _Reader(this.b);
  final Uint8List b;
  int pos = 0;

  int _byte() {
    if (pos >= b.length) throw const FormatException('CBOR cut short');
    return b[pos++];
  }

  int _arg(int info) {
    if (info < 24) return info;
    final n = switch (info) {
      24 => 1,
      25 => 2,
      26 => 4,
      27 => 8,
      _ => throw FormatException('Unsupported CBOR length $info'),
    };
    var v = 0;
    for (var i = 0; i < n; i++) {
      v = (v << 8) | _byte();
    }
    return v;
  }

  Uint8List _take(int n) {
    if (n < 0 || pos + n > b.length) {
      throw const FormatException('CBOR cut short');
    }
    final out = Uint8List.sublistView(b, pos, pos + n);
    pos += n;
    return out;
  }

  Object? read() {
    final head = _byte();
    final major = head >> 5;
    final arg = _arg(head & 31);
    return switch (major) {
      0 => arg,
      1 => -1 - arg,
      2 => Uint8List.fromList(_take(arg)),
      3 => utf8.decode(_take(arg)),
      4 => [for (var i = 0; i < arg; i++) read()],
      5 => {for (var i = 0; i < arg; i++) read(): read()},
      _ => throw FormatException('Unsupported CBOR type $major'),
    };
  }
}
