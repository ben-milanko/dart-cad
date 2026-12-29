import 'dart:math' as math;
import 'dart:typed_data';

/// Goes through a text file word by word without making strings of it, as
/// these can be hundreds of megabytes of numbers.
class Tokens {
  Tokens(this.bytes, [this.at = 0, int? end]) : end = end ?? bytes.length;

  final Uint8List bytes;
  final int end;
  int at;

  /// The word last found.
  int from = 0, to = 0;

  bool get isDone => at >= end;

  // 0 = word char, 1 = separator, 2 = newline.
  static final _cls = () {
    final t = Uint8List(256);
    t[0x20] = 1;
    t[0x09] = 1;
    t[0x2C] = 1;
    t[0x3B] = 1;
    t[0x0D] = 1;
    t[0x0A] = 2;
    return t;
  }();

  /// Moves to the next word on this line; false when there is none.
  bool next() {
    final b = bytes;
    final e = end;
    final cls = _cls;
    var p = at;
    while (p < e && cls[b[p]] == 1) {
      p++;
    }
    if (p >= e || cls[b[p]] == 2) {
      at = p;
      return false;
    }
    from = p;
    while (p < e && cls[b[p]] == 0) {
      p++;
    }
    to = p;
    at = p;
    return true;
  }

  /// Moves to the start of the next line.
  void line() {
    final b = bytes;
    final e = end;
    var p = at;
    while (p < e && b[p] != 0x0A) {
      p++;
    }
    at = p + 1;
  }

  String get text => String.fromCharCodes(bytes, from, math.min(to, end));

  bool matches(String word) {
    final len = word.length;
    if (to - from != len) return false;
    final b = bytes;
    final start = from;
    for (var i = 0; i < len; i++) {
      if ((b[start + i] | 0x20) != (word.codeUnitAt(i) | 0x20)) return false;
    }
    return true;
  }

  static final _tens = Float64List.fromList([
    for (var i = 0; i <= 22; i++) double.parse('1e$i'),
  ]);

  /// The word as a number, not a number when it isn't one.
  double get number {
    final b = bytes;
    final endTok = to;
    var i = from;
    var negative = false;
    final first = b[i];
    if (first == 0x2D || first == 0x2B) {
      negative = first == 0x2D;
      i++;
    }
    var digits = 0, value = 0, power = 0;
    var point = false;
    for (; i < endTok; i++) {
      final c = b[i];
      if (c >= 0x30 && c <= 0x39) {
        // As many as a double holds exactly.
        if (digits < 15) {
          value = value * 10 + c - 0x30;
          if (value > 0) digits++;
          if (point) power--;
        } else if (!point) {
          power++;
        }
      } else if (c == 0x2E && !point) {
        point = true;
      } else {
        break;
      }
    }
    if (i < endTok || power < -22 || power > 22) {
      return double.tryParse(text) ?? double.nan;
    }
    final v = power < 0 ? value / _tens[-power] : value * _tens[power];
    return negative ? -v : v;
  }

  /// The word as a whole number up to a slash, as in the faces of an OBJ.
  int? get index {
    final b = bytes;
    final endTok = to;
    var i = from, value = 0;
    final negative = b[i] == 0x2D;
    if (negative) i++;
    final start = i;
    while (i < endTok) {
      final d = b[i] - 0x30;
      if (d < 0 || d > 9) break;
      value = value * 10 + d;
      i++;
    }
    if (i == start) return null;
    return negative ? -value : value;
  }
}
