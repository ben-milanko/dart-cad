import 'dart:typed_data';

/// Compiles shape descriptions (no names, no trailing 0) into SHX files.
class ShxBuilder {
  final _out = BytesBuilder();

  void _u16(int v) => _out.add([v & 0xFF, v >> 8 & 0xFF]);

  void _header(String kind) =>
      _out.add([...'AutoCAD-86 $kind 1.0'.codeUnits, 13, 10, 0x1A]);

  static List<int> _record(List<int> name, List<int> data) => [
    ...name,
    0,
    for (final v in data) v & 0xFF,
    0,
  ];

  /// An ordinary font, whose capitals are [above] units high.
  static Uint8List shapes(Map<int, List<int>> glyphs, {int above = 6}) {
    final b = ShxBuilder().._header('shapes');
    final records = {
      0: _record('test'.codeUnits, [above, 2, 2]),
      for (final e in glyphs.entries) e.key: _record(const [], e.value),
    };
    b
      .._u16(records.keys.first)
      .._u16(records.keys.last)
      .._u16(records.length);
    for (final e in records.entries) {
      b
        .._u16(e.key)
        .._u16(e.value.length);
    }
    records.values.forEach(b._out.add);
    b._out.add('EOF'.codeUnits);
    return b._out.toBytes();
  }

  static Uint8List unifont(Map<int, List<int>> glyphs, {int above = 6}) {
    final b = ShxBuilder().._header('unifont');
    b
      .._u16(glyphs.length + 1)
      .._u16(0);
    final info = _record('test'.codeUnits, [above, 2, 2, 0, 0]);
    b._u16(info.length);
    b._out.add(info);
    for (final e in glyphs.entries) {
      final r = _record(const [], e.value);
      b
        .._u16(e.key)
        .._u16(r.length);
      b._out.add(r);
    }
    return b._out.toBytes();
  }

  /// A big font; an extended one when [width] isn't 0.
  static Uint8List bigFont(
    Map<int, List<int>> glyphs, {
    int above = 8,
    int width = 0,
    List<int> Function(int code)? nameOf,
    bool endNames = true,
  }) {
    final b = ShxBuilder().._header('bigfont');
    final records = {
      0: _record(
        'test'.codeUnits,
        width > 0 ? [above, 0, 2, width] : [above, 2, 2],
      ),
      for (final e in glyphs.entries)
        e.key: endNames
            ? _record(nameOf?.call(e.key) ?? const [], e.value)
            : [...?nameOf?.call(e.key), for (final v in e.value) v & 0xFF, 0],
    };
    b
      .._u16(8)
      .._u16(records.length)
      .._u16(1)
      .._u16(0x81)
      .._u16(0xFE);
    var at = b._out.length + records.length * 8;
    for (final e in records.entries) {
      b
        .._u16(e.key)
        .._u16(e.value.length)
        .._u16(at)
        .._u16(at >> 16);
      at += e.value.length;
    }
    records.values.forEach(b._out.add);
    return b._out.toBytes();
  }
}

/// A font drawing every letter and digit as a box 4 wide and 6 high with 6
/// to the next character, except `I` (a line, 2 to the next one) and `O` (a
/// circle). It has a space, and a degree sign where AutoCAD's %%d looks.
final boxFont = ShxBuilder.shapes({
  0x20: [2, 0x60],
  for (var c = 0x21; c < 0x7F; c++)
    c: switch (c) {
      0x49 => [0x64, 2, 8, 2, -6],
      0x4F => [2, 8, 6, 3, 1, 10, 3, 0, 2, 8, 0, -3],
      _ => [0x64, 0x40, 0x6C, 0x48, 2, 0x60],
    },
  127: [2, 0x44, 1, 10, 1, 0x40, 2, 8, 3, -4],
});
