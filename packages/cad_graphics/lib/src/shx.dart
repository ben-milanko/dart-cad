import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'builtin_shx.dart';
import 'fonts.dart';

/// A character of a stroked font, in text heights: the baseline starts at
/// the origin and capitals are 1 tall, Y up.
class ShxGlyph {
  const ShxGlyph(this.strokes, this.advance);

  /// Lines as interleaved x, y.
  final List<Float64List> strokes;

  /// Where the next character starts.
  final double advance;
}

/// A compiled AutoCAD font (.shx), as Autodesk's documentation of shape
/// descriptions has it. The container isn't documented; what is known of it
/// comes from reading files.
class ShxFont {
  ShxFont._(
    this._records, {
    required this.isUnicode,
    required this.isBigFont,
    required this._above,
    this._width = 0,
    Map<int, ShxGlyph> glyphs = const {},
  }) : _glyphs = {...glyphs};

  /// A font of finished characters, numbered by Unicode.
  ShxFont.ofGlyphs(Map<int, ShxGlyph> glyphs)
    : this._(
        const {},
        isUnicode: true,
        isBigFont: false,
        above: 1,
        glyphs: glyphs,
      );

  /// Reads a font, or returns null when [bytes] aren't one: other files,
  /// and shapes for use in linetypes and SHAPE objects. A file cut short
  /// gives the characters it still has.
  static ShxFont? parse(Uint8List bytes) {
    // "AutoCAD-86 unifont 1.0", CR, LF, 0x1A.
    final start = bytes.take(64).toList().indexOf(0x1A) + 1;
    if (start == 0) return null;
    final header = String.fromCharCodes(bytes, 0, start).toLowerCase();
    if (!header.startsWith('autocad-86 ')) return null;
    final r = _Reader(bytes, start);
    try {
      return switch (header.split(' ')[1]) {
        'shapes' => _shapes(r),
        'unifont' => _unifont(r),
        'bigfont' => _bigFont(r),
        _ => null,
      };
    } on RangeError {
      return null;
    }
  }

  static ShxFont? _shapes(_Reader r) {
    r.at += 4; // First and last shape number.
    final count = r.u16();
    final sizes = [for (var i = 0; i < count; i++) (r.u16(), r.u16())];
    final records = <int, Uint8List>{};
    for (final (code, size) in sizes) {
      if (r.left < size) break;
      records[code] = _afterName(r.take(size));
    }
    final info = records.remove(0);
    if (info == null || info.isEmpty || info[0] == 0) return null;
    return ShxFont._(
      records,
      isUnicode: false,
      isBigFont: false,
      above: info[0],
    );
  }

  static ShxFont? _unifont(_Reader r) {
    r.at += 4; // Number of records.
    final info = _afterName(r.take(r.u16()));
    if (info.isEmpty || info[0] == 0) return null;
    final records = <int, Uint8List>{};
    while (r.left >= 4) {
      final code = r.u16(), size = r.u16();
      if (r.left < size) break;
      records[code] = _afterName(r.take(size));
    }
    return ShxFont._(
      records,
      isUnicode: true,
      isBigFont: false,
      above: info[0],
    );
  }

  static ShxFont? _bigFont(_Reader r) {
    r.at += 2; // Size of an index entry.
    final count = r.u16();
    // Ranges of lead bytes; the drawing's text is decoded already.
    final ranges = r.u16();
    r.at += ranges * 4;
    final records = <int, Uint8List>{};
    for (var i = 0; i < count && r.left >= 8; i++) {
      final code = r.u16(), size = r.u16(), offset = r.u32();
      if (size == 0 || offset + size > r.bytes.length) continue;
      final record = Uint8List.sublistView(r.bytes, offset, offset + size);
      records[code] = code == 0 ? _afterName(record) : _bigRecord(code, record);
    }
    final info = records.remove(0);
    if (info == null || info.isEmpty || info[0] == 0) return null;
    // above, below, modes, 0; or for an "extended" font, whose characters
    // are put together from parts, height, 0, modes, width, 0.
    final extended = info.length >= 5 && info[1] == 0 && info[3] > 0;
    return ShxFont._(
      records,
      isUnicode: false,
      isBigFont: true,
      above: info[0],
      width: extended ? info[3] : 0,
    );
  }

  /// A record without the shape's name, which a 0 ends.
  static Uint8List _afterName(Uint8List record) =>
      Uint8List.sublistView(record, record.indexOf(0) + 1);

  /// The same for a big font's character. Some name it by its own two
  /// bytes, some without the 0 after them, and some not at all.
  static Uint8List _bigRecord(int code, Uint8List record) {
    final end = record.indexOf(0);
    if (end >= 0 &&
        end + 1 < record.length &&
        record.take(end).every((b) => b >= 0x20)) {
      return Uint8List.sublistView(record, end + 1);
    }
    return code > 0xFF &&
            record.length > 2 &&
            record[0] == code >> 8 &&
            record[1] == code & 0xFF
        ? Uint8List.sublistView(record, 2)
        : record;
  }

  final Map<int, Uint8List> _records;

  /// Whether characters are numbered by Unicode, rather than by the bytes
  /// of a code page.
  final bool isUnicode;

  /// Whether it holds the characters of an East Asian code page, for use
  /// beside another font.
  final bool isBigFont;

  /// Height of capitals, in the font's own units.
  final int _above;

  /// For an extended big font, the width its parts are drawn in; else 0.
  final int _width;

  final Map<int, ShxGlyph?> _glyphs;

  /// The character numbered [code], or null when the font lacks it.
  ShxGlyph? glyph(int code) =>
      _glyphs.putIfAbsent(code, () => code == 0 ? null : _draw(code));

  ShxGlyph? _draw(int code) {
    if (!_records.containsKey(code)) return null;
    final pen = _Pen(this)..run(code, 1, 1, 0);
    pen.lift();
    final k = 1 / _above;
    var advance = pen.x;
    if (isBigFont && advance <= 0) {
      // Some leave out the move to the next character.
      advance = _width.toDouble();
      for (final s in pen.strokes) {
        for (var i = 0; i < s.length; i += 2) {
          advance = math.max(advance, s[i]);
        }
      }
    }
    return ShxGlyph([
      for (final s in pen.strokes)
        Float64List.fromList([for (final v in s) v * k]),
    ], advance * k);
  }
}

class _Reader {
  _Reader(this.bytes, this.at);

  final Uint8List bytes;
  int at;

  int get left => bytes.length - at;

  int u16() {
    at += 2;
    return bytes[at - 2] | bytes[at - 1] << 8;
  }

  int u32() => u16() + u16() * 0x10000;

  Uint8List take(int n) {
    at += n;
    return Uint8List.sublistView(bytes, at - n, at);
  }
}

/// Carries out shape descriptions.
class _Pen {
  _Pen(this.font);

  final ShxFont font;
  final strokes = <List<double>>[];
  var _line = <double>[];
  double x = 0, y = 0;
  bool _down = true;
  final _saved = <(double, double)>[];

  /// Commands left, so that a damaged font can't call itself forever.
  int _budget = 20000;

  static const _maxDepth = 8;

  /// Ends the line being drawn.
  void lift() {
    if (_line.length > 2) strokes.add(_line);
    _line = [];
  }

  void _to(double nx, double ny) {
    if (_down) {
      if (_line.isEmpty) _line.addAll([x, y]);
      _line.addAll([nx, ny]);
    }
    x = nx;
    y = ny;
  }

  /// Draws shape [code] with its units [sx] wide and [sy] high.
  void run(int code, double sx, double sy, int depth) {
    final d = font._records[code];
    if (d == null || depth > _maxDepth) return;
    var i = 0;
    // Past the end reads 0, which ends the shape.
    int u8() => i < d.length ? d[i++] : 0;
    int i8() => u8().toSigned(8);
    var skip = false;
    while (i < d.length && _budget-- > 0) {
      final op = d[i++];
      final draw = !skip;
      skip = false;
      switch (op) {
        case 0:
          return;
        case 1:
          if (draw) _down = true;
        case 2:
          if (draw) {
            lift();
            _down = false;
          }
        case 3 || 4:
          final f = u8();
          if (draw && f > 0) {
            sx = op == 3 ? sx / f : sx * f;
            sy = op == 3 ? sy / f : sy * f;
          }
        case 5:
          if (draw) _saved.add((x, y));
        case 6:
          if (draw && _saved.isNotEmpty) {
            lift();
            final (px, py) = _saved.removeLast();
            x = px;
            y = py;
          }
        case 7:
          final first = u8();
          if (font.isUnicode) {
            // Two bytes. Descriptions of the format differ on their order.
            final second = u8();
            final part = first << 8 | second, swapped = second << 8 | first;
            if (draw) {
              run(
                font._records.containsKey(part) ? part : swapped,
                sx,
                sy,
                depth + 1,
              );
            }
          } else if (font.isBigFont && first == 0) {
            final part = u8() << 8 | u8();
            final px = i8() * sx, py = i8() * sy;
            final w = u8(), h = font._width > 0 ? u8() : w;
            if (draw) {
              _part(
                part,
                px,
                py,
                w * sx / (font._width > 0 ? font._width : font._above),
                h * sy / font._above,
                depth,
              );
            }
          } else if (draw) {
            run(first, sx, sy, depth + 1);
          }
        case 8:
          final dx = i8(), dy = i8();
          if (draw) _to(x + dx * sx, y + dy * sy);
        case 9:
          while (i < d.length) {
            final dx = i8(), dy = i8();
            if (dx == 0 && dy == 0) break;
            if (draw) _to(x + dx * sx, y + dy * sy);
          }
        case 10:
          final radius = u8(), octants = u8();
          final span = octants & 7;
          if (draw) {
            _arc(
              radius * 1.0,
              (octants >> 4 & 7) * 256,
              (span == 0 ? 8 : span) * 256,
              octants & 0x80 != 0,
              sx,
              sy,
            );
          }
        case 11:
          // Starts and ends between octants, by 256ths of one.
          final from = u8(), to = u8();
          final radius = (u8() << 8 | u8()) * 1.0;
          final octants = u8();
          final span = octants & 7;
          // The end is counted from the last octant the arc enters.
          final end = (span == 0 ? 8 : span) * 256 - (to == 0 ? 0 : 256 - to);
          final backwards = octants & 0x80 != 0;
          if (draw) {
            _arc(
              radius,
              (octants >> 4 & 7) * 256 + (backwards ? -from : from),
              end - from,
              backwards,
              sx,
              sy,
            );
          }
        case 12:
          final dx = i8(), dy = i8(), bulge = i8();
          if (draw) _bulge(dx, dy, bulge, sx, sy);
        case 13:
          while (i < d.length) {
            final dx = i8(), dy = i8();
            if (dx == 0 && dy == 0) break;
            final bulge = i8();
            if (draw) _bulge(dx, dy, bulge, sx, sy);
          }
        case 14:
          // The next command is for text written downwards.
          skip = true;
        case 15:
          break;
        default:
          if (draw) {
            final (dx, dy) = _directions[op & 15];
            final n = op >> 4;
            _to(x + dx * n * sx, y + dy * n * sy);
          }
      }
    }
  }

  /// Draws a part of an extended big font's character, placed from the
  /// character's own start.
  void _part(int code, double px, double py, double sx, double sy, int depth) {
    final (x0, y0, down, lines) = (x, y, _down, strokes.length);
    lift();
    x = px;
    y = py;
    _down = true;
    run(code, sx, sy, depth + 1);
    lift();
    _down = down;
    // The pen comes back, unless the part only moves it.
    if (strokes.length > lines) {
      x = x0;
      y = y0;
    }
  }

  static const _directions = [
    (1.0, 0.0), (1.0, 0.5), (1.0, 1.0), (0.5, 1.0), //
    (0.0, 1.0), (-0.5, 1.0), (-1.0, 1.0), (-1.0, 0.5),
    (-1.0, 0.0), (-1.0, -0.5), (-1.0, -1.0), (-0.5, -1.0),
    (0.0, -1.0), (0.5, -1.0), (1.0, -1.0), (1.0, -0.5),
  ];

  /// An arc from the pen on. Angles are in 256ths of an octant.
  void _arc(
    double radius,
    int from,
    int sweep,
    bool clockwise,
    double sx,
    double sy,
  ) {
    const unit = math.pi / 4 / 256;
    _sweep(radius, from * unit, (clockwise ? -sweep : sweep) * unit, sx, sy);
  }

  void _sweep(double r, double from, double sweep, double sx, double sy) {
    final cx = x - r * math.cos(from) * sx, cy = y - r * math.sin(from) * sy;
    // Steps of 7.5 degrees at most.
    final n = _down ? math.max(1, (sweep.abs() / (math.pi / 24)).ceil()) : 1;
    for (var k = 1; k <= n; k++) {
      final a = from + sweep * k / n;
      _to(cx + r * math.cos(a) * sx, cy + r * math.sin(a) * sy);
    }
  }

  /// An arc to ([dx], [dy]) from the pen that rises [bulge] 127ths of half
  /// the distance from the straight line, to its right when positive.
  void _bulge(int dx, int dy, int bulge, double sx, double sy) {
    final x1 = x + dx * sx, y1 = y + dy * sy;
    final chord = math.sqrt(dx * dx + dy * dy);
    if (bulge != 0 && chord > 0) {
      final sweep = 4 * math.atan(bulge / 127);
      final r = chord / 2 / math.sin(sweep.abs() / 2);
      final side = sweep > 0 ? -math.pi / 2 : math.pi / 2;
      _sweep(r, math.atan2(dy, dx) - sweep / 2 + side, sweep, sx, sy);
    } else {
      _to(x1, y1);
    }
    // Without the arc's rounding.
    x = x1;
    y = y1;
  }
}

/// The stroked font of a text style: a font, a big font for East Asian
/// characters, or both.
class CadStrokeFace {
  CadStrokeFace._(
    this._font,
    this._bigFont,
    this._codePage, {
    this.isStandIn = false,
  });

  /// Whether the font is one of ours, in the place of a file that isn't
  /// there.
  final bool isStandIn;

  final ShxFont? _font, _bigFont;

  /// The code page characters outside ASCII are numbered by.
  final CadCodePage _codePage;

  final _glyphs = <int, ShxGlyph?>{};

  /// The character [rune], or null when the fonts lack it.
  ShxGlyph? glyph(int rune) => _glyphs.putIfAbsent(
    rune,
    () =>
        _find(rune) ??
        switch (_alike[rune]) {
          final other? => _find(other),
          null => null,
        },
  );

  ShxGlyph? _find(int rune) {
    if (_font case final font?) {
      for (final code in _codes(font, rune)) {
        if (font.glyph(code) case final g?) return g;
      }
    }
    if (_bigFont case final font? when rune > 0x7F) {
      if (_codePage.encode(rune) case final code? when code > 0xFF) {
        return font.glyph(code);
      }
    }
    return null;
  }

  Iterable<int> _codes(ShxFont font, int rune) sync* {
    // Fonts for single bytes have the degree, plus-minus and diameter signs
    // where AutoCAD's %%d, %%p and %%c look for them.
    final special = switch (rune) {
      0xB0 => 127,
      0xB1 => 128,
      0x2300 => 129,
      _ => null,
    };
    if (font.isUnicode) {
      yield rune;
      if (rune == 0x2300) yield 0x2205;
    } else if (special != null) {
      yield special;
    } else if (rune < 0x7F) {
      yield rune;
      return;
    }
    if (font.isUnicode) {
      if (special != null) yield special;
      return;
    }
    final code = _codePage.encode(rune);
    if (code != null && code > 129 && code <= 0xFF) yield code;
  }

  /// Plain characters to draw where a font lacks these.
  static const _alike = {
    0xA0: 0x20, 0x2010: 0x2D, 0x2011: 0x2D, 0x2012: 0x2D, 0x2013: 0x2D, //
    0x2014: 0x2D, 0x2212: 0x2D, 0x2018: 0x27, 0x2019: 0x27, 0x201C: 0x22,
    0x201D: 0x22, 0x2300: 0xD8, 0x2205: 0x2300, 0x3000: 0x20, 0x202F: 0x20,
  };

  /// [text] from the origin, split where a character has to come from
  /// another font: those pieces have no glyphs.
  List<CadStrokePiece> split(String text) {
    final out = <CadStrokePiece>[];
    final part = StringBuffer();
    var glyphs = <ShxGlyph>[];
    void flush() {
      if (part.isEmpty) return;
      out.add(CadStrokePiece('$part', glyphs));
      part.clear();
      glyphs = [];
    }

    var had = true;
    for (final r in text.runes) {
      if (r < 0x20) continue;
      final g = glyph(r);
      if ((g != null) != had) flush();
      had = g != null;
      if (g != null) glyphs.add(g);
      part.writeCharCode(r);
    }
    flush();
    return out;
  }

  /// About how long [text] is, in text heights.
  double widthOf(String text) {
    var w = 0.0;
    for (final r in text.runes) {
      w += glyph(r)?.advance ?? 0.7;
    }
    return w;
  }
}

/// Characters next to each other that come from the same font.
class CadStrokePiece {
  const CadStrokePiece(this.text, this.glyphs);

  final String text;

  /// One for each character; empty when the stroked font lacks them.
  final List<ShxGlyph> glyphs;

  bool get isStroked => glyphs.isNotEmpty;

  /// Length in text heights, with each character's advance times
  /// [tracking].
  double width([double tracking = 1]) =>
      glyphs.fold(0.0, (w, g) => w + g.advance) * tracking;

  /// Gives [line] every line of the text in turn, in text heights from the
  /// start of the baseline.
  void draw(void Function(Float64List xy) line, {double tracking = 1}) {
    var x = 0.0;
    for (final g in glyphs) {
      for (final s in g.strokes) {
        final out = Float64List.fromList(s);
        for (var i = 0; i < out.length; i += 2) {
          out[i] += x;
        }
        line(out);
      }
      x += g.advance * tracking;
    }
  }
}

/// The SHX fonts that came with a drawing (see [CadDrawing.fonts]), and
/// fonts of our own for those that didn't.
class CadStrokeFonts {
  CadStrokeFonts._(this._files, this._codePage);

  static final _known = Expando<CadStrokeFonts>();

  static final _none = CadStrokeFonts._(const {}, null);

  static CadStrokeFonts of(CadDrawing drawing) => drawing.fonts.isEmpty
      ? _none
      : _known[drawing.fonts] ??= CadStrokeFonts._(
          drawing.fonts,
          drawing.codePage,
        );

  final Map<String, Uint8List> _files;
  final CadCodePage? _codePage;
  final _fonts = <String, ShxFont?>{};
  final _faces = <(String, String), CadStrokeFace?>{};

  /// The face for a text style's fonts, or for the fonts an MTEXT code
  /// names (`romans,extfont`). Null when they aren't SHX fonts, as far as
  /// their names and the files tell.
  CadStrokeFace? face(String font, String bigFont) =>
      _faces.putIfAbsent((font, bigFont), () {
        final names = font.split(',');
        if (_isOutline(names.first)) return null;
        var main = _load(names.first);
        var big = _load(names.length > 1 ? names[1] : bigFont);
        // Either can stand in the other's place.
        if (main != null && main.isBigFont) {
          big ??= main;
          main = null;
        }
        if (big != null && !big.isBigFont) {
          main ??= big;
          big = null;
        }
        final standIn = main == null ? _standIn(names.first) : null;
        if (main == null && standIn == null && big == null) return null;
        final page = big == null ? null : _pageOf(names, bigFont);
        return CadStrokeFace._(
          main ?? standIn,
          big,
          page ?? _codePage ?? CadCodePage.windows1252,
          isStandIn: standIn != null,
        );
      });

  /// Without an extension only the names CAD programs' own fonts have are
  /// taken for an SHX font: others can be a font of the computer.
  static ShxFont? _standIn(String name) {
    final file = shxFileName(name);
    if (file == null) return null;
    final named = name.trim().toLowerCase().endsWith('.shx');
    return named || hasBuiltInShxFont(file) ? builtInShxFont(file) : null;
  }

  ShxFont? _load(String name) {
    final file = shxFileName(name);
    if (file == null) return null;
    return _fonts.putIfAbsent(
      file,
      () => switch (_files[file]) {
        final bytes? => ShxFont.parse(bytes),
        null => null,
      },
    );
  }

  /// The code page of a big font, which the file doesn't say.
  CadCodePage? _pageOf(List<String> names, String bigFont) {
    if (_codePage case final page? when page.isDoubleByte) return page;
    final all = [...names, bigFont].join('|').toLowerCase();
    for (final (pattern, page) in _pages) {
      if (all.contains(pattern)) return CadCodePage.named(page);
    }
    return CadCodePage.named('ansi932');
  }

  static const _pages = [
    ('gb', 'ansi936'),
    ('hz', 'ansi936'),
    ('chineset', 'ansi950'),
    ('wh', 'ansi949'),
  ];
}

final _separators = RegExp(r'[\\/]');
final _outline = RegExp(r'\.(ttf|ttc|otf|pfb|pfm)$');

bool _isOutline(String font) => _outline.hasMatch(font.trim().toLowerCase());

/// The lower-case file name for a font called [name] in a text style or in
/// MTEXT, or null when it can't be an SHX font.
String? shxFileName(String name) {
  var base = name.split(_separators).last.trim().toLowerCase();
  if (base.startsWith('@')) base = base.substring(1);
  if (base.isEmpty || _isOutline(base)) return null;
  return base.endsWith('.shx') ? base : '$base.shx';
}

// Lower-case \f is for outline fonts, but may name an SHX file.
final _fontCode = RegExp(r'\\(?:F([^|;\\{}]+)|f([^|;\\{}]+\.[sS][hH][xX]))');

final _anyFontCode = RegExp(r'\\[fF]([^|;\\{}]+)');

/// The fonts of the computer that [drawing] names, as [resolveCadFont] takes
/// them: families, or files without an extension.
Set<String> outlineFontsOf(CadDrawing drawing) {
  final out = <String>{};
  void add(String font) {
    final family = resolveCadFont(font).family;
    final file = shxFileName(font.split(',').first);
    if (family == null ||
        file != null &&
            (font.toLowerCase().contains('.shx') || hasBuiltInShxFont(file))) {
      return;
    }
    out.add(family);
  }

  for (final s in drawing.textStyles.values) {
    add(s.shownFont);
  }
  for (final list in [
    drawing.modelSpace,
    for (final b in drawing.blocks.values) b.entities,
  ]) {
    for (final e in list) {
      if (e is! CadMText || !e.text.contains(r'\')) continue;
      for (final m in _anyFontCode.allMatches(e.text)) {
        add(m[1]!);
      }
    }
  }
  return out;
}

/// Files of the SHX fonts [drawing] may use, in lower case, for a host to
/// put in [CadDrawing.fonts]. A name without an extension is among them,
/// though it can be an outline font's, unless [inUse] is set: that leaves
/// only names of SHX files that some text is in.
Set<String> shxFontFiles(CadDrawing drawing, {bool inUse = false}) {
  final out = <String>{};
  void add(String fonts) {
    if (_isOutline(fonts)) return;
    for (final f in fonts.split(',')) {
      if (inUse && !f.trim().toLowerCase().endsWith('.shx')) continue;
      if (shxFileName(f) case final file?) out.add(file);
    }
  }

  void addStyle(CadTextStyle? s) {
    if (s == null || _isOutline(s.font)) return;
    add(s.font);
    add(s.bigFont);
  }

  if (!inUse) drawing.textStyles.values.forEach(addStyle);
  final styles = <String>{};
  for (final list in [
    drawing.modelSpace,
    for (final b in drawing.blocks.values) b.entities,
  ]) {
    for (final e in list) {
      switch (e) {
        case CadText():
          styles.add(e.style);
        case CadMText():
          styles.add(e.style);
          if (!e.text.contains(r'\')) continue;
          for (final m in _fontCode.allMatches(e.text)) {
            add(m[1] ?? m[2]!);
          }
        case CadInsert():
          for (final a in e.attributes) {
            styles.add(a.style);
          }
        default:
      }
    }
  }
  if (inUse) {
    for (final s in styles) {
      addStyle(drawing.textStyles[s]);
    }
  }
  return out;
}
