import 'dart:typed_data';

/// Writes a page's content stream. Coordinates are points, kept to a
/// thousandth (a third of a micrometre on paper).
class PdfContent {
  var _bytes = Uint8List(1 << 16);
  var _length = 0;

  Uint8List takeBytes() => Uint8List.sublistView(_bytes, 0, _length);

  void _byte(int b) {
    if (_length == _bytes.length) {
      _bytes = Uint8List(_length * 2)..setRange(0, _length, _bytes);
    }
    _bytes[_length++] = b;
  }

  /// Operators, names and hex strings: Latin-1 text as it is.
  void raw(String s) {
    for (var i = 0; i < s.length; i++) {
      _byte(s.codeUnitAt(i));
    }
  }

  void op(String operator) {
    raw(operator);
    _byte(0x0A);
  }

  /// [v] and a space, to [decimals] places without trailing zeros.
  void number(double v, [int decimals = 3]) {
    var scale = 1;
    for (var i = 0; i < decimals; i++) {
      scale *= 10;
    }
    var n = (v * scale).round();
    if (n < 0) {
      _byte(0x2D);
      n = -n;
    }
    final whole = n ~/ scale;
    var rest = n - whole * scale;
    raw('$whole');
    if (rest != 0) {
      _byte(0x2E);
      while (rest != 0) {
        scale ~/= 10;
        _byte(0x30 + rest ~/ scale);
        rest %= scale;
      }
    }
    _byte(0x20);
  }

  void point(double x, double y, String operator) {
    number(x);
    number(y);
    // The first points of a curve have none.
    if (operator.isNotEmpty) op(operator);
  }

  /// A literal string of single-byte codes, and the operator showing it.
  void show(List<int> codes) {
    _byte(0x28);
    for (final c in codes) {
      if (c == 0x28 || c == 0x29 || c == 0x5C) _byte(0x5C);
      _byte(c);
    }
    raw(') Tj\n');
  }
}
