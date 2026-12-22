import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';

import 'fonts.dart';

/// Characters shown in one font, colour and size.
class PlacedText {
  PlacedText({
    required this.face,
    required this.text,
    required this.x,
    required this.y,
    required this.size,
    required this.scaleX,
    required this.slant,
    required this.spacing,
    required this.color,
    this.isHidden = false,
  });

  final PdfFace face;
  final String text;

  /// Start of the baseline.
  double x, y;

  /// Font size.
  final double size;

  /// Width factor and slant (a tangent) of its own.
  final double scaleX, slant;

  /// Extra advance after each character, before [scaleX].
  final double spacing;

  /// As in `CadPrimitive.color`.
  final int color;

  /// Not drawn, but there to be found and copied: the characters of
  /// [PlacedStrokes].
  final bool isHidden;
}

/// Characters drawn with lines.
class PlacedStrokes {
  PlacedStrokes(this.lines, this.x, this.y, this.color);

  /// Interleaved x, y, from the start of the baseline.
  final List<Float64List> lines;
  double x, y;
  final int color;
}

/// A straight line drawn with the text (underlines, fraction bars).
class PlacedRule {
  PlacedRule(this.x0, this.y0, this.x1, this.y1, this.width, this.color);

  double x0, y0, x1, y1;
  final double width;
  final int color;
}

/// A [CadTextRun] broken into lines. The unit is the run's text height, Y
/// up, with the run's anchor at the origin and its width factor, slant and
/// rotation left to apply.
class TextLayout {
  TextLayout._(this.texts, this.strokes, this.rules, this.width);

  factory TextLayout(CadTextRun run, PdfFontSet fonts) =>
      _Layouter(run, fonts).build();

  final List<PlacedText> texts;
  final List<PlacedStrokes> strokes;
  final List<PlacedRule> rules;

  /// Of the widest line, or of the wrapping width.
  final double width;
}

// The same proportions as the viewer's text, so lines break and stand in
// the same places: capitals set the font size, and a line takes 1.25
// of it, 1 above the baseline.
const _em = 1 / cadCapHeight;
const _ascent = _em, _descent = _em * 0.25;

/// Part of a line that is never broken.
class _Atom {
  _Atom(
    this.width, {
    this.texts = const [],
    this.strokes = const [],
    this.rules = const [],
    this.above = 0,
    this.below = 0,
    this.isSpace = false,
    this.isTab = false,
    this.breakBefore = false,
    this.format = CadTextFormat.plain,
  });

  double width;

  /// Placed from the atom's own start, on the baseline.
  final List<PlacedText> texts;
  final List<PlacedStrokes> strokes;
  final List<PlacedRule> rules;
  final double above, below;
  final bool isSpace, isTab;

  /// A line may break before this even without a space (Chinese, Japanese).
  final bool breakBefore;
  final CadTextFormat format;
}

class _Line {
  final atoms = <_Atom>[];

  /// Left edge of each atom.
  final starts = <double>[];
  double start = 0;
  bool isLast = false;

  /// End of the last thing that isn't a space.
  double end = 0;

  bool get hasInk => atoms.any((a) => !a.isSpace && !a.isTab);
}

typedef _Shaped = ({
  List<PlacedText> texts,
  List<PlacedStrokes> strokes,
  double width,
});

class _Layouter {
  _Layouter(this.run, this.fonts);

  final CadTextRun run;
  final PdfFontSet fonts;

  final texts = <PlacedText>[];
  final strokes = <PlacedStrokes>[];
  final rules = <PlacedRule>[];

  double get _widthFactor => run.widthFactor > 0 ? run.widthFactor : 1;

  TextLayout build() {
    final paragraphs =
        run.paragraphs ??
        [
          for (final line in run.text.split('\n'))
            CadTextParagraph([CadTextSpan(line)]),
        ];
    // Paragraph distances aren't stretched by the width factor.
    final unit = 1 / _widthFactor;
    final wrap = run.wrapWidth > 0
        ? run.wrapWidth / run.height * unit
        : double.infinity;

    final broken = [for (final p in paragraphs) _break(p, wrap, unit)];
    var width = wrap.isFinite ? wrap : 0.0;
    for (final lines in broken) {
      for (final l in lines) {
        width = math.max(width, l.end);
      }
    }

    var y = 0.0; // top of the line, downwards
    double? baseline;
    for (final (i, lines) in broken.indexed) {
      final f = paragraphs[i].format;
      for (final line in lines) {
        var above = 0.0, below = 0.0;
        for (final a in line.atoms) {
          above = math.max(above, a.above);
          below = math.max(below, a.below);
        }
        if (above == 0) (above, below) = (_ascent, _descent);
        baseline ??= above;
        _place(line, f, width - f.right * unit, -(y + above));
        y += above + below;
      }
    }

    final top = [
      for (final piece in paragraphs.first.pieces) piece.format.heightScale,
    ].fold(0.0, math.max);
    final capTop = baseline! - (top > 0 ? top : 1);
    final dx = switch (run.anchorX) {
      CadTextAnchorX.left => 0.0,
      CadTextAnchorX.center => -width / 2,
      CadTextAnchorX.right => -width,
    };
    // Vertical anchors are relative to the first line for single-line text
    // and to the whole block for MTEXT.
    final block = run.wrapWidth > 0 || run.text.contains('\n');
    final dy = switch (run.anchorY) {
      CadTextAnchorY.baseline => baseline,
      CadTextAnchorY.bottom => block ? y : baseline,
      CadTextAnchorY.middle => block ? y / 2 : (capTop + baseline) / 2,
      CadTextAnchorY.top => capTop,
    };
    for (final t in texts) {
      t
        ..x += dx
        ..y += dy;
    }
    for (final s in strokes) {
      s
        ..x += dx
        ..y += dy;
    }
    for (final r in rules) {
      r
        ..x0 += dx
        ..x1 += dx
        ..y0 += dy
        ..y1 += dy;
    }
    return TextLayout._(texts, strokes, rules, width);
  }

  /// Breaks a paragraph into lines, left-aligned.
  List<_Line> _break(CadTextParagraph p, double wrap, double unit) {
    final f = p.format;
    final left = f.left * unit;
    final first = math.max(0.0, (f.left + f.firstLine) * unit);
    final limit = wrap - f.right * unit;
    final atoms = _atoms(p.pieces);
    final lines = [_Line()..start = first];
    var x = first;
    lines.last.end = x;
    void add(_Atom a) {
      final line = lines.last;
      line.atoms.add(a);
      line.starts.add(x);
      x += a.width;
      if (!a.isSpace) line.end = x;
    }

    for (var i = 0; i < atoms.length;) {
      final a = atoms[i];
      if (a.isTab) {
        // A hanging indent's first stop is where the rest of it starts.
        final stop = x < left - 1e-9 ? left : _nextStop(x, f, unit);
        a.width = stop - x;
        add(a);
        i++;
        continue;
      }
      if (a.isSpace) {
        add(a);
        i++;
        continue;
      }
      // Up to the next place a line may break.
      var j = i + 1, w = a.width;
      while (j < atoms.length &&
          !atoms[j].isSpace &&
          !atoms[j].isTab &&
          !atoms[j].breakBefore) {
        w += atoms[j++].width;
      }
      // A word wider than the text box sticks out, as in AutoCAD.
      // A box made to fit its text can come out a hair narrower than it.
      if (x + w > limit * 1.002 + 1e-9 && lines.last.hasInk) {
        lines.add(_Line()..start = left);
        x = left;
        lines.last.end = x;
      }
      for (; i < j; i++) {
        add(atoms[i]);
      }
    }
    lines.last.isLast = true;
    return lines;
  }

  static double _nextStop(double x, CadParagraphFormat f, double unit) {
    for (final t in f.tabs) {
      if (t * unit > x + 1e-9) return t * unit;
    }
    final step = 4 * unit;
    return ((x / step + 1e-9).floor() + 1) * step;
  }

  void _place(_Line line, CadParagraphFormat f, double right, double y) {
    // Below 0 for a word that sticks out: on both sides when centred.
    final spare = right - line.end;
    var shift = 0.0, stretch = 0.0, from = 0;
    final align =
        f.align ??
        switch (run.anchorX) {
          CadTextAnchorX.left => CadParagraphAlign.left,
          CadTextAnchorX.center => CadParagraphAlign.center,
          CadTextAnchorX.right => CadParagraphAlign.right,
        };
    switch (align) {
      case CadParagraphAlign.left:
        break;
      case CadParagraphAlign.center:
        shift = spare / 2;
      case CadParagraphAlign.right:
        shift = spare;
      case CadParagraphAlign.justify:
        // Only what follows the last tab can move.
        from = line.atoms.lastIndexWhere((a) => a.isTab) + 1;
        final last = line.atoms.lastIndexWhere((a) => !a.isSpace);
        final gaps = [
          for (var i = from; i < last; i++)
            if (line.atoms[i].isSpace) i,
        ].length;
        if (!line.isLast && gaps > 0 && spare > 0) stretch = spare / gaps;
    }
    for (final (i, a) in line.atoms.indexed) {
      final x = line.starts[i] + shift;
      for (final t in a.texts) {
        texts.add(
          t
            ..x += x
            ..y += y,
        );
      }
      for (final s in a.strokes) {
        strokes.add(
          s
            ..x += x
            ..y += y,
        );
      }
      for (final r in a.rules) {
        rules.add(
          r
            ..x0 += x
            ..x1 += x
            ..y0 += y
            ..y1 += y,
        );
      }
      final gap = i >= from && a.isSpace ? stretch : 0.0;
      // Spaces past the end of the line aren't underlined.
      if (x < line.end + shift) _decorate(a.format, x, a.width + gap, y);
      shift += gap;
    }
  }

  void _decorate(CadTextFormat f, double x, double width, double y) {
    if (width <= 0) return;
    final s = _em * f.heightScale;
    void rule(double at) {
      final y0 = y + at * s;
      for (final r in rules.reversed.take(3)) {
        if (r.y0 == y0 && r.y1 == y0 && (r.x1 - x).abs() < 1e-6) {
          if (r.color == _colorOf(f)) {
            r.x1 = x + width;
            return;
          }
        }
      }
      rules.add(PlacedRule(x, y0, x + width, y0, 0.06 * s, _colorOf(f)));
    }

    if (f.underline) rule(-0.13);
    if (f.overline) rule(0.85);
    if (f.strike) rule(0.28);
  }

  int _colorOf(CadTextFormat f) => f.color ?? run.color;

  // A line doesn't break at a no-break space.
  static final _bits = RegExp(r'(\t)|([^\S\t\u00A0\u202F]+)|[\S\u00A0\u202F]+');

  List<_Atom> _atoms(List<CadTextPiece> pieces) {
    final out = <_Atom>[];
    var lineScale = 1.0;
    for (final piece in pieces) {
      final f = piece.format;
      if (piece is CadTextStack) {
        out.add(_stack(piece, lineScale));
        continue;
      }
      lineScale = f.heightScale;
      for (final m in _bits.allMatches((piece as CadTextSpan).text)) {
        final bit = m[0]!;
        if (m[1] != null) {
          out.add(_Atom(0, isTab: true, format: f));
        } else if (m[2] != null) {
          out.add(_word(bit, f, isSpace: true));
        } else {
          _words(bit, f, out);
        }
      }
    }
    return out;
  }

  /// Splits [text], which has no spaces, where a line may break.
  void _words(String text, CadTextFormat f, List<_Atom> out) {
    final part = StringBuffer();
    var breakBefore = false;
    void flush() {
      if (part.isEmpty) return;
      out.add(_word('$part', f, breakBefore: breakBefore));
      part.clear();
    }

    var previousWide = false;
    for (final (i, r) in text.runes.indexed) {
      final wide = _breaksAnywhere(r);
      if (i > 0 && (wide || previousWide) && !_noStart.contains(r)) {
        flush();
        breakBefore = true;
      }
      part.writeCharCode(r);
      previousWide = wide;
    }
    flush();
  }

  static bool _breaksAnywhere(int r) =>
      r >= 0x2E80 && r <= 0x9FFF ||
      r >= 0xF900 && r <= 0xFAFF ||
      r >= 0xFF00 && r <= 0xFF60 ||
      r >= 0x20000 && r <= 0x3FFFF;

  /// Closing punctuation, which never starts a line.
  static final _noStart = '、。，．：；！？）］｝」』】〉》)]},.:;!?'.runes.toSet();

  _Atom _word(
    String text,
    CadTextFormat f, {
    bool isSpace = false,
    bool breakBefore = false,
  }) {
    final (:texts, :strokes, :width) = _shape(text, f);
    return _Atom(
      width,
      // A space only takes up room.
      texts: isSpace ? const [] : texts,
      strokes: strokes,
      above: _ascent * f.heightScale,
      below: _descent * f.heightScale,
      isSpace: isSpace,
      breakBefore: breakBefore,
      format: f,
    );
  }

  /// [text] from the origin, in lines when it is in an SHX font.
  _Shaped _shape(String text, CadTextFormat f) {
    final face = run.strokeFace(f);
    if (face == null) {
      final (texts, width) = _type(text, f);
      return (texts: texts, strokes: const [], width: width);
    }
    final texts = <PlacedText>[];
    final strokes = <PlacedStrokes>[];
    final slant = math.tan(f.oblique);
    var x = 0.0;
    for (final piece in face.split(text)) {
      final (type, typeWidth) = _type(
        piece.text,
        f,
        fitTo: piece.isStroked
            ? piece.width(f.tracking) * f.heightScale * f.widthFactor
            : null,
      );
      for (final t in type) {
        texts.add(t..x += x);
      }
      if (piece.isStroked) {
        final lines = <Float64List>[];
        piece.draw(tracking: f.tracking, (xy) {
          for (var i = 0; i + 1 < xy.length; i += 2) {
            xy[i] = (xy[i] * f.widthFactor + xy[i + 1] * slant) * f.heightScale;
            xy[i + 1] *= f.heightScale;
          }
          lines.add(xy);
        });
        strokes.add(PlacedStrokes(lines, x, 0, _colorOf(f)));
      }
      x += typeWidth;
    }
    return (texts: texts, strokes: strokes, width: x);
  }

  /// [text] from the origin, split where a character needs another font.
  /// With [fitTo] it is hidden and that wide, to lie behind lines.
  (List<PlacedText>, double) _type(
    String text,
    CadTextFormat f, {
    double? fitTo,
  }) {
    final font = fonts.choose(
      f.font ?? run.font,
      bold: f.bold,
      italic: f.italic,
    );
    final size = _em * f.heightScale;
    var scaleX = f.widthFactor * font.widthFactor;
    // Tracking scales the advance, which averages about 0.6 em.
    final spacing = (f.tracking - 1) * 0.6 * size;
    if (fitTo != null) {
      if (fitTo <= 0) return (const [], math.max(0, fitTo));
      var own = 0.0;
      for (final r in text.runes) {
        final advance = font.faces
            .map((c) => c.advance(_isSpace(r) ? 0x20 : r))
            .nonNulls
            .firstOrNull;
        // Not found by searching, then, but it is drawn all the same.
        if (advance == null) return (const [], fitTo);
        own += advance * size + spacing;
      }
      if (own <= 0) return (const [], fitTo);
      scaleX = fitTo / own;
    }
    final out = <PlacedText>[];
    final part = StringBuffer();
    PdfFace? face;
    var x = 0.0, start = 0.0;
    void flush() {
      final used = face;
      if (used == null) return;
      fonts.used.add(used);
      out.add(
        PlacedText(
          face: used,
          text: '$part',
          x: start,
          y: 0,
          size: size,
          scaleX: scaleX,
          slant: math.tan(f.oblique),
          spacing: spacing,
          color: _colorOf(f),
          isHidden: fitTo != null,
        ),
      );
      part.clear();
      start = x;
    }

    for (var r in text.runes) {
      if (r < 0x20) continue;
      if (_isSpace(r)) r = 0x20;
      PdfFace? has;
      double? advance;
      for (final candidate in font.faces) {
        advance = candidate.advance(r);
        if (advance != null) {
          has = candidate;
          break;
        }
      }
      if (has == null) {
        has = fonts.fallbackFor(r);
        advance = has?.advance(r);
      }
      if (has == null) {
        fonts.missing.add(r);
        r = 0x3F;
        has = font.faces.firstWhere((c) => c.advance(r) != null);
        advance = has.advance(r);
      }
      if (!identical(has, face)) {
        flush();
        face = has;
      }
      part.writeCharCode(r);
      x += (advance! * size + spacing) * scaleX;
    }
    flush();
    return (out, x);
  }

  static bool _isSpace(int r) =>
      r == 0xA0 || r >= 0x2000 && r <= 0x200A || r == 0x202F || r == 0x3000;

  /// Stacked text, laid out as in the viewer.
  _Atom _stack(CadTextStack s, double lineScale) {
    final cap = s.format.heightScale;
    final pad = cap * 0.12;
    final diagonal = s.kind == CadStackKind.diagonal;
    final upper = _shape(s.upper, s.format), upperWidth = upper.width;
    final lower = _shape(s.lower, s.format), lowerWidth = lower.width;
    final gap = cap * (s.kind == CadStackKind.fraction ? 0.5 : 0.3);
    var lowerY = 0.0, upperY = diagonal ? cap * 0.6 : cap + gap;
    final shift = switch (s.align) {
      CadStackAlign.bottom => 0.0,
      CadStackAlign.center => (lineScale - upperY - cap) / 2,
      CadStackAlign.top => lineScale - upperY - cap,
    };
    lowerY += shift;
    upperY += shift;
    final slash = diagonal ? cap * 0.6 : 0.0;
    final inner = diagonal
        ? upperWidth + slash + lowerWidth
        : math.max(upperWidth, lowerWidth);
    final color = _colorOf(s.format);
    // Tolerances line up on the left, fractions are centred.
    final centered = s.kind == CadStackKind.fraction;
    void move(_Shaped half, double x, double y) {
      for (final t in half.texts) {
        t
          ..x += x
          ..y += y;
      }
      for (final s in half.strokes) {
        s
          ..x += x
          ..y += y;
      }
    }

    move(upper, pad + (centered ? (inner - upperWidth) / 2 : 0), upperY);
    move(
      lower,
      pad +
          (diagonal
              ? upperWidth + slash
              : centered
              ? (inner - lowerWidth) / 2
              : 0),
      lowerY,
    );
    final width = inner + pad * 2;
    return _Atom(
      width,
      texts: [...upper.texts, ...lower.texts],
      strokes: [...upper.strokes, ...lower.strokes],
      rules: [
        if (diagonal)
          PlacedRule(
            pad + upperWidth,
            lowerY,
            pad + upperWidth + slash,
            upperY + cap,
            cap * 0.08,
            color,
          )
        else if (centered)
          PlacedRule(
            0,
            (upperY + lowerY + cap) / 2,
            width,
            (upperY + lowerY + cap) / 2,
            cap * 0.08,
            color,
          ),
      ],
      above: math.max(_ascent * cap, upperY + cap * 1.1),
      below: math.max(0, cap * 0.3 - lowerY),
      format: s.format,
    );
  }
}
