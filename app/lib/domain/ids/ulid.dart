import 'dart:math';

/// ULID generator (https://github.com/ulid/spec).
///
/// IDs are made on the device so two devices can create records at the same
/// time without clashing (sync-ready rule 1). They sort by creation time.
///
/// Within one millisecond the random part is incremented, so IDs from one
/// generator are strictly increasing.
class UlidGenerator {
  UlidGenerator({Random? random, int Function()? nowMillis})
    : _random = random ?? Random.secure(),
      _now = nowMillis ?? _systemMillis;

  static int _systemMillis() => DateTime.now().toUtc().millisecondsSinceEpoch;

  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const int maxTime = 0xFFFFFFFFFFFF; // 48 bits

  final Random _random;
  final int Function() _now;

  int _lastTime = -1;
  // 80 random bits kept as 16 five-bit digits so incrementing is simple.
  final List<int> _lastRandom = List.filled(16, 0);

  /// Returns a new 26-character ULID.
  String next() {
    var time = _now();
    if (time < 0 || time > maxTime) {
      throw StateError('Time out of ULID range: $time');
    }
    if (time <= _lastTime) {
      time = _lastTime;
      _increment();
    } else {
      _lastTime = time;
      for (var i = 0; i < 16; i++) {
        _lastRandom[i] = _random.nextInt(32);
      }
    }
    final out = StringBuffer();
    for (var i = 9; i >= 0; i--) {
      out.write(_alphabet[(time ~/ pow(32, i).toInt()) % 32]);
    }
    for (final d in _lastRandom) {
      out.write(_alphabet[d]);
    }
    return out.toString();
  }

  void _increment() {
    for (var i = 15; i >= 0; i--) {
      if (_lastRandom[i] < 31) {
        _lastRandom[i]++;
        return;
      }
      _lastRandom[i] = 0;
    }
    throw StateError('ULID random part overflowed within one millisecond');
  }

  /// The creation time encoded in [ulid].
  static DateTime timeOf(String ulid) {
    if (!isValid(ulid)) throw FormatException('Not a ULID', ulid);
    var ms = 0;
    for (var i = 0; i < 10; i++) {
      ms = ms * 32 + _alphabet.indexOf(ulid[i]);
    }
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  static final _pattern = RegExp(r'^[0-7][0-9A-HJKMNP-TV-Z]{25}$');

  static bool isValid(String s) => _pattern.hasMatch(s);
}

/// Shared generator for the app.
final ulids = UlidGenerator();
