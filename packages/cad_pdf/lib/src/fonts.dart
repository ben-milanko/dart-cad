import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:pdf_cos/pdf_cos.dart';
import 'package:pdf_document/pdf_document.dart';

/// Finds the font file (TrueType or OpenType, not a collection) of a family
/// such as `Arial`, or null when there is none. The file is embedded in the
/// PDF, so return only fonts whose licence allows that.
typedef CadPdfFontLookup = Uint8List? Function(
  String family, {
  required bool bold,
  required bool italic,
});

/// A font as the PDF uses it.
sealed class PdfFace {
  PdfFace(this.name);

  /// Resource name.
  final String name;

  /// Advance of [rune] in ems, or null when the font doesn't have it.
  double? advance(int rune);
}

/// A font every PDF reader has, with single-byte codes.
class BuiltInFace extends PdfFace {
  BuiltInFace.standard(super.name, PdfStandardFont font)
    : baseFont = font.baseFont,
      _codes = _winAnsi,
      _width = font.widthOf;

  BuiltInFace.symbol(super.name)
    : baseFont = 'Symbol',
      _codes = _symbol,
      _width = _symbolWidth;

  final String baseFont;
  final Map<int, int> _codes;
  final int Function(int code) _width;

  @override
  double? advance(int rune) {
    final code = _codes[rune];
    return code == null ? null : _width(code) / 1000;
  }

  /// Codes of [text], whose every character has an [advance].
  List<int> encode(String text) => [for (final r in text.runes) _codes[r]!];

  static final _winAnsi = () {
    final out = <int, int>{for (var c = 0x20; c < 0x7F; c++) c: c, 0xAD: 0xAD};
    for (var code = 0x80; code <= 0xFF; code++) {
      final name = winAnsiGlyphName(code);
      final rune = name == null ? null : glyphNameUnicode(name);
      if (rune != null) out.putIfAbsent(rune, () => code);
    }
    // AutoCAD's %%c, which hardly any font has.
    out[0x2300] = out[0xD8]!;
    // The Greek mu is the micro sign.
    out[0x3BC] = out[0xB5]!;
    return out;
  }();

  static final _symbol = () {
    final out = <int, int>{};
    for (var code = 0x20; code <= 0xFF; code++) {
      final rune = symbolUnicode(code);
      if (rune != null && _symbolWidth(code) > 0) {
        out.putIfAbsent(rune, () => code);
      }
    }
    // The ohm and increment signs are capital omega and delta.
    const omega = 0x57, delta = 0x44;
    out[0x2126] = out[0x3A9] = omega;
    out[0x2206] = out[0x394] = delta;
    return out;
  }();

  static int _symbolWidth(int code) => _symbolWidths[code - 0x20];

  /// Advance widths of the standard Symbol font by code, from 0x20 (Adobe's
  /// published metrics; 0 where it has no glyph).
  static const _symbolWidths = [
    250, 333, 713, 500, 549, 833, 778, 439, 333, 333, 500, 549, 250, 549, //
    250, 278, 500, 500, 500, 500, 500, 500, 500, 500, 500, 500, 278, 278, //
    549, 549, 549, 444, 549, 722, 667, 722, 612, 611, 763, 603, 722, 333, //
    631, 722, 686, 889, 722, 722, 768, 741, 556, 592, 611, 690, 439, 768, //
    645, 795, 611, 333, 863, 333, 658, 500, 500, 631, 549, 549, 494, 439, //
    521, 411, 603, 329, 603, 549, 549, 576, 521, 549, 549, 521, 549, 603, //
    439, 576, 713, 686, 493, 686, 494, 480, 200, 480, 549, 0, 0, 0, //
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, //
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, //
    0, 0, 750, 620, 247, 549, 167, 713, 500, 753, 753, 753, 753, 1042, //
    987, 603, 987, 603, 400, 549, 411, 549, 549, 713, 494, 460, 549, 549, //
    549, 549, 1000, 603, 1000, 658, 823, 686, 795, 987, 768, 768, 823, 768, //
    768, 713, 713, 713, 713, 713, 713, 713, 768, 713, 790, 790, 890, 823, //
    549, 250, 713, 603, 603, 1042, 987, 603, 987, 603, 494, 329, 790, 790, //
    786, 713, 384, 384, 384, 384, 384, 384, 494, 494, 494, 494, 0, 329, //
    274, 686, 686, 686, 384, 384, 384, 384, 384, 384, 494, 494, 494, 0, //
  ];
}

/// A font file carried in the PDF.
class EmbeddedFace extends PdfFace {
  EmbeddedFace(super.name, this.font);

  final PdfEmbeddedFont font;

  @override
  double? advance(int rune) {
    if (_needsShaping(rune)) return null;
    final glyph = font.glyphForRune(rune);
    return glyph == 0 ? null : font.advanceForGlyph(glyph) / 1000;
  }

  /// Hebrew, Arabic, Indic, Tibetan, Burmese and Khmer letters run right to
  /// left, join or change places. Set one after the other they would read as
  /// something else, so they count as missing.
  static bool _needsShaping(int r) =>
      r >= 0x590 && r <= 0xDFF ||
      r >= 0xF00 && r <= 0x109F ||
      r >= 0x1780 && r <= 0x17FF ||
      r >= 0xFB1D && r <= 0xFDFF ||
      r >= 0xFE70 && r <= 0xFEFC;
}

/// What a drawing font turns into.
class FontChoice {
  FontChoice(this.faces, this.widthFactor);

  /// Tried in order for each character.
  final List<PdfFace> faces;

  /// Squeeze that makes a wider font stand in for a narrow one.
  final double widthFactor;
}

/// The fonts of one PDF, shared by its pages.
class PdfFontSet {
  PdfFontSet({
    this.lookup,
    List<Uint8List> fallback = const [],
    this.fontsFor,
  }) {
    for (final bytes in fallback) {
      if (_embed(bytes) case final f?) _fallback.add(f);
    }
  }

  final CadPdfFontLookup? lookup;
  final Iterable<Uint8List> Function(int rune)? fontsFor;
  final _fallback = <EmbeddedFace>[];
  final _fallbackFor = <int, EmbeddedFace?>{};
  final _embedded = <EmbeddedFace>[];
  final _standard = <PdfStandardFont, BuiltInFace>{};
  final _choices = <(String, bool, bool), FontChoice>{};
  final _found = <(String, bool, bool), EmbeddedFace?>{};
  late final _symbolFace = BuiltInFace.symbol('Sy');

  /// Faces shown somewhere, which the PDF has to define.
  final used = <PdfFace>{};

  /// Characters no font had, shown as question marks.
  final missing = <int>{};

  bool get hasEmbedded => used.any((f) => f is EmbeddedFace);

  /// A font with [rune], for when those of the text don't have it.
  PdfFace? fallbackFor(int rune) => _fallbackFor.putIfAbsent(rune, () {
    for (final f in _fallback) {
      if (f.advance(rune) != null) return f;
    }
    for (final bytes in fontsFor?.call(rune) ?? const <Uint8List>[]) {
      final f = _embed(bytes);
      if (f == null || f.advance(rune) == null) continue;
      if (!_fallback.contains(f)) _fallback.add(f);
      return f;
    }
    return null;
  });

  FontChoice choose(String font, {required bool bold, required bool italic}) =>
      _choices[(font, bold, italic)] ??= _choose(font, bold, italic);

  FontChoice _choose(String font, bool bold, bool italic) {
    final f = resolveCadFont(font);
    bold |= f.bold;
    italic |= f.italic;
    EmbeddedFace? own;
    if (f.family case final family?) {
      for (final name in [family, ...f.fallback]) {
        own ??= _find(name, bold, italic);
      }
    }
    final standard = PdfStandardFont.styled(
      _familyOf([?f.family, ...f.fallback]),
      bold: bold,
      italic: italic,
    );
    return FontChoice([
      ?own,
      _standard[standard] ??= BuiltInFace.standard(
        'S${standard.index}',
        standard,
      ),
      _symbolFace,
    ], own == null && f.condensed ? CadFont.condensedWidth : 1);
  }

  static final _serif = RegExp(
    'times|roman|georgia|cambria|garamond|palatino|book|century(?! gothic)'
    '|(?<!sans[ -]?)serif|song|simsun|mincho|batang',
  );
  static final _mono = RegExp('courier|consol|mono|typewriter');

  static PdfStandardFontFamily _familyOf(List<String> names) {
    final all = names.join('|').toLowerCase();
    if (_mono.hasMatch(all)) return PdfStandardFontFamily.mono;
    if (_serif.hasMatch(all)) return PdfStandardFontFamily.serif;
    return PdfStandardFontFamily.sans;
  }

  EmbeddedFace? _find(String family, bool bold, bool italic) =>
      _found.putIfAbsent((family, bold, italic), () {
        final bytes = lookup?.call(family, bold: bold, italic: italic);
        return bytes == null ? null : _embed(bytes);
      });

  /// Null for a file that isn't a font we can embed; the text then takes
  /// the next font in line.
  EmbeddedFace? _embed(Uint8List bytes) {
    for (final f in _embedded) {
      if (identical(f.font.fontBytes, bytes)) return f;
    }
    final name = 'E${_embedded.length}';
    try {
      final face = EmbeddedFace(
        name,
        PdfEmbeddedFont.parse(bytes, resourceName: name),
      );
      _embedded.add(face);
      return face;
    } on ArgumentError {
      // Also a RangeError, from a truncated file.
      return null;
    }
  }

  /// The /Font resources. Call once every page is written.
  CosDictionary build(CosReference Function(CosObject) add) {
    final out = CosDictionary();
    for (final face in used) {
      switch (face) {
        case BuiltInFace():
          out[face.name] = add(
            CosDictionary({
              'Type': const CosName('Font'),
              'Subtype': const CosName('Type1'),
              'BaseFont': CosName(face.baseFont),
              // Symbol has an encoding of its own.
              if (face.baseFont != 'Symbol')
                'Encoding': const CosName('WinAnsiEncoding'),
            }),
          );
        case EmbeddedFace():
          out[face.name] = face.font.buildResource(add)[face.name]!;
      }
    }
    return out;
  }
}
