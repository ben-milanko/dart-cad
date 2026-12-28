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

  static bool _separates(int c) =>
      c == 0x20 || c == 0x09 || c == 0x2C || c == 0x3B || c == 0x0D;

  /// Moves to the next word on this line; false when there is none.
  bool next() {
    while (at < end && _separates(bytes[at])) {
      at++;
    }
    if (at >= end || bytes[at] == 0x0A) return false;
    from = at;
    while (at < end && bytes[at] != 0x0A && !_separates(bytes[at])) {
      at++;
    }
    to = at;
    return true;
  }

  /// Moves to the start of the next line.
  void line() {
    while (at < end && bytes[at] != 0x0A) {
      at++;
    }
    at++;
  }

  String get text => String.fromCharCodes(bytes, from, math.min(to, end));

  bool matches(String word) {
    if (to - from != word.length) return false;
    for (var i = 0; i < word.length; i++) {
      if (bytes[from + i] | 0x20 != word.codeUnitAt(i) | 0x20) return false;
    }
    return true;
  }

  static final _tens = Float64List.fromList([
    for (var i = 0; i <= 22; i++) double.parse('1e$i'),
  ]);

  /// The word as a number, not a number when it isn't one.
  double get number {
    var i = from;
    var negative = false;
    if (bytes[i] == 0x2D || bytes[i] == 0x2B) {
      negative = bytes[i] == 0x2D;
      i++;
    }
    var digits = 0, value = 0, power = 0;
    var point = false;
    for (; i < to; i++) {
      final c = bytes[i];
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
    if (i < to || power.abs() > 22) {
      return double.tryParse(text) ?? double.nan;
    }
    final v = power < 0 ? value / _tens[-power] : value * _tens[power];
    return negative ? -v : v;
  }

  /// The word as a whole number up to a slash, as in the faces of an OBJ.
  int? get index {
    var i = from, value = 0;
    final negative = bytes[i] == 0x2D;
    if (negative) i++;
    final start = i;
    for (; i < to && bytes[i] >= 0x30 && bytes[i] <= 0x39; i++) {
      value = value * 10 + bytes[i] - 0x30;
    }
    if (i == start) return null;
    return negative ? -value : value;
  }
}
