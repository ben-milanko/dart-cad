import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:flutter/widgets.dart';

import 'cad_view.dart' show CadView;

/// Compares paragraphs by value, for cache keys.
class CadTextParagraphsKey {
  CadTextParagraphsKey(this.paragraphs);

  final List<CadTextParagraph> paragraphs;

  @override
  late final int hashCode = Object.hashAll(paragraphs);

  @override
  bool operator ==(Object other) {
    if (other is! CadTextParagraphsKey || other.hashCode != hashCode) {
      return false;
    }
    final a = paragraphs, b = other.paragraphs;
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// A [CadTextRun] laid out at a fixed font size, Y down from the top left
/// of the text. The recorder scales it to the run's height.
class CadTextLayout {
  /// [maxWidth] is the wrapping width in layout units, before
  /// [widthFactor]. [fontFamily] replaces every font of the drawing.
  factory CadTextLayout(
    CadTextRun run, {
    required double maxWidth,
    required Color Function(int color) resolveColor,
    String? fontFamily,
  }) => _Builder(run, maxWidth, resolveColor, fontFamily).build();

  CadTextLayout._(
    this._parts, {
    required this.width,
    required this.height,
    required this.baseline,
    required this.capTop,
    required this.widthFactor,
  });

  static const fontSize = 100.0;

  /// Cap height at [fontSize], from the usual proportions of sans fonts.
  static const capHeight = 0.7 * fontSize;

  final List<_Part> _parts;
  final double width, height;

  /// First baseline, and the top of the capitals above it.
  final double baseline, capTop;

  /// Width factor all the text shares, left for the caller to apply.
  final double widthFactor;

  void paint(Canvas canvas, Offset offset) {
    for (final p in _parts) {
      p.paint(canvas, offset);
    }
  }

  void dispose() {
    for (final p in _parts) {
      p.dispose();
    }
  }

  /// What distinguishes layouts in the drawing font [font].
  static String fontKey(String font) => _fontKeys[font] ??= () {
    final f = _font(font);
    return '${f.family}|${f.bold}|${f.italic}';
  }();

  static final _fontKeys = <String, String>{};

  static final _fonts = <String, CadFont>{};

  static CadFont _font(String name) => _fonts[name] ??= resolveCadFont(name);

  static bool? _hasNarrow;

  /// Whether the platform has Arial Narrow or its twin. A missing family
  /// is laid out in the default font, which is wider.
  static bool _narrowAvailable(CadFont font) => _hasNarrow ??= () {
    double width(String family, List<String> fallback) {
      final p = TextPainter(
        text: TextSpan(
          text: 'HAMBURGEFONSTIV 0123456789',
          style: TextStyle(
            fontFamily: family,
            fontFamilyFallback: fallback,
            fontSize: fontSize,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final w = p.width;
      p.dispose();
      return w;
    }

    const missing = 'dart_cad no such font';
    return width(font.family!, font.fallback) != width(missing, const []);
  }();
}

/// A text painter at its place, with the boxes standing in its line.
class _Part {
  _Part(this.painter, this.offset, this.boxes);

  final TextPainter painter;
  Offset offset;
  final List<_Box> boxes;

  void paint(Canvas canvas, Offset origin) {
    final at = origin + offset;
    painter.paint(canvas, at);
    if (boxes.isEmpty) return;
    final places = painter.inlinePlaceholderBoxes!;
    for (var i = 0; i < boxes.length; i++) {
      final p = places[i];
      boxes[i].paint(canvas, at + Offset(p.left, p.top));
    }
  }

  void dispose() {
    painter.dispose();
    for (final b in boxes) {
      b.dispose();
    }
  }
}

/// Something in a line that a [TextStyle] can't express.
abstract class _Box {
  double get width;

  /// Extent above and below the line's baseline.
  double get ascent;
  double get descent;

  void paint(Canvas canvas, Offset topLeft) {}

  void dispose() {}
}

/// Room for a tab or an indent.
class _Gap extends _Box {
  _Gap(this.width);

  @override
  final double width;
  @override
  double get ascent => 1;
  @override
  double get descent => 0;
}

/// A word with its own width factor or slant.
class _Word extends _Box {
  _Word(this.painter, this.scaleX, double oblique)
    : slant = math.tan(oblique),
      ascent = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);

  final TextPainter painter;
  final double scaleX, slant;

  @override
  final double ascent;
  @override
  double get descent => painter.height - ascent;
  @override
  double get width => painter.width * scaleX;

  @override
  void paint(Canvas canvas, Offset topLeft) {
    canvas.save();
    canvas.translate(topLeft.dx, topLeft.dy + ascent);
    canvas.transform(
      Float64List.fromList([
        scaleX, 0, 0, 0, //
        -slant, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 1,
      ]),
    );
    painter.paint(canvas, Offset(0, -ascent));
    canvas.restore();
  }

  @override
  void dispose() => painter.dispose();
}

/// Stacked text.
class _Stack extends _Box {
  _Stack(this.stack, this.upper, this.lower, double lineCap, Color color)
    : cap = CadTextLayout.capHeight * stack.format.heightScale,
      _paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke {
    final gap = cap * (stack.kind == CadStackKind.fraction ? 0.5 : 0.3);
    if (stack.kind == CadStackKind.diagonal) {
      // The upper half's feet are level with the lower half's middle.
      _lowerBase = 0;
      _upperBase = -cap * 0.6;
    } else {
      _lowerBase = 0;
      _upperBase = -cap - gap;
    }
    final top = _upperBase - cap;
    final shift = switch (stack.align) {
      CadStackAlign.bottom => 0.0,
      CadStackAlign.center => -(lineCap + top) / 2,
      CadStackAlign.top => -lineCap - top,
    };
    _upperBase += shift;
    _lowerBase += shift;
    _paint.strokeWidth = cap * 0.08;
  }

  final CadTextStack stack;
  final TextPainter upper, lower;
  final double cap;
  final Paint _paint;

  /// Baselines of the halves, Y down from the line's baseline.
  late double _upperBase, _lowerBase;

  double get _pad => cap * 0.12;

  bool get _diagonal => stack.kind == CadStackKind.diagonal;

  /// Horizontal run of the slanted line.
  double get _slash => _diagonal ? cap * 0.6 : 0;

  @override
  double get width =>
      _pad * 2 +
      (_diagonal
          ? upper.width + _slash + lower.width
          : math.max(upper.width, lower.width));

  @override
  double get ascent => math.max(1, -_upperBase + cap * 1.1);
  @override
  double get descent => math.max(0, _lowerBase + cap * 0.3);

  @override
  void paint(Canvas canvas, Offset topLeft) {
    final base = topLeft.dy + ascent;
    final left = topLeft.dx + _pad, inner = width - _pad * 2;
    void half(TextPainter p, double x, double y) => p.paint(
      canvas,
      Offset(
        x,
        base + y - p.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
    if (_diagonal) {
      half(upper, left, _upperBase);
      half(lower, left + upper.width + _slash, _lowerBase);
      canvas.drawLine(
        Offset(left + upper.width, base + _lowerBase),
        Offset(left + upper.width + _slash, base + _upperBase - cap),
        _paint,
      );
      return;
    }
    // Tolerances line up on the left, fractions are centred.
    double x(TextPainter p) => stack.kind == CadStackKind.fraction
        ? left + (inner - p.width) / 2
        : left;
    half(upper, x(upper), _upperBase);
    half(lower, x(lower), _lowerBase);
    if (stack.kind == CadStackKind.fraction) {
      final y = base + (_upperBase + _lowerBase - cap) / 2;
      canvas.drawLine(
        Offset(topLeft.dx, y),
        Offset(topLeft.dx + width, y),
        _paint,
      );
    }
  }

  @override
  void dispose() {
    upper.dispose();
    lower.dispose();
  }
}

class _Builder {
  _Builder(this.run, this.maxWidth, this.resolveColor, this.fontFamily);

  final CadTextRun run;
  final double maxWidth;
  final Color Function(int color) resolveColor;

  /// Replaces every font of the drawing.
  final String? fontFamily;

  /// Width factor shared by all the pieces.
  double common = 1;

  CadFont _fontOf(CadTextFormat f) => CadTextLayout._font(f.font ?? run.font);

  bool _isSqueezed(CadFont font) =>
      fontFamily == null &&
      font.condensed &&
      !CadTextLayout._narrowAvailable(font);

  /// The piece's width factor, including the squeeze that makes Arial
  /// stand in for a missing Arial Narrow.
  double _widthOf(CadTextFormat f) =>
      f.widthFactor * (_isSqueezed(_fontOf(f)) ? CadFont.condensedWidth : 1);

  TextStyle _style(CadTextFormat f) {
    final font = _fontOf(f);
    final face = _isSqueezed(font) ? CadTextLayout._font('Arial') : font;
    final size = CadTextLayout.fontSize * f.heightScale;
    final spare = CadView.defaultFontFamily;
    final forced = fontFamily;
    return TextStyle(
      color: resolveColor(f.color ?? run.color),
      fontFamily: forced ?? face.family ?? spare,
      fontFamilyFallback: forced != null || face.family == null
          ? null
          : [...face.fallback, ?spare],
      fontSize: size,
      height: 1.25,
      fontWeight: f.bold || font.bold ? FontWeight.bold : null,
      fontStyle: f.italic || font.italic ? FontStyle.italic : null,
      // Tracking scales the advance, which averages about 0.6 em.
      letterSpacing: f.tracking == 1 ? null : (f.tracking - 1) * 0.6 * size,
      decoration: f.underline || f.overline || f.strike
          ? TextDecoration.combine([
              if (f.underline) TextDecoration.underline,
              if (f.overline) TextDecoration.overline,
              if (f.strike) TextDecoration.lineThrough,
            ])
          : null,
      decorationColor: resolveColor(f.color ?? run.color),
    );
  }

  static TextPainter _painter(
    InlineSpan text, {
    TextAlign align = TextAlign.left,
  }) => TextPainter(
    text: text,
    textAlign: align,
    textDirection: TextDirection.ltr,
  );

  TextAlign get _runAlign => switch (run.anchorX) {
    CadTextAnchorX.left => TextAlign.left,
    CadTextAnchorX.center => TextAlign.center,
    CadTextAnchorX.right => TextAlign.right,
  };

  CadTextLayout build() {
    final paragraphs = run.paragraphs;
    return paragraphs == null ? _plain() : _formatted(paragraphs);
  }

  CadTextLayout _plain() {
    common = _widthOf(CadTextFormat.plain);
    final painter = _painter(
      TextSpan(text: run.text, style: _style(CadTextFormat.plain)),
      align: _runAlign,
    )..layout(maxWidth: maxWidth / common);
    final baseline = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    return CadTextLayout._(
      [_Part(painter, Offset.zero, const [])],
      width: painter.width,
      height: painter.height,
      baseline: baseline,
      capTop: baseline - CadTextLayout.capHeight,
      widthFactor: common,
    );
  }

  CadTextLayout _formatted(List<CadTextParagraph> paragraphs) {
    final widths = {
      for (final p in paragraphs)
        for (final piece in p.pieces) _widthOf(piece.format),
    };
    if (widths.length == 1) common = widths.single;
    // Paragraph distances are in text heights, and [common] and the run's
    // width factor don't stretch them.
    final unit = CadTextLayout.capHeight / (run.widthFactor * common);
    final wrap = maxWidth / common;

    final parts = <_Part>[];
    final spares = <(int, int, double)>[]; // parts to align, and their width
    var y = 0.0, width = 0.0;
    double? baseline;
    for (final p in paragraphs) {
      final f = p.format;
      final align = switch (f.align) {
        null => _runAlign,
        CadParagraphAlign.left => TextAlign.left,
        CadParagraphAlign.center => TextAlign.center,
        CadParagraphAlign.right => TextAlign.right,
        CadParagraphAlign.justify => TextAlign.justify,
      };
      final left = f.left * unit;
      final first = math.max(0.0, (f.left + f.firstLine) * unit);
      final start = parts.length;
      var pieces = p.pieces;
      var x = left;
      _Part? label;
      if (first < left) {
        // A hanging indent: what comes before the first tab (a list
        // number) hangs, and the rest is a block of its own.
        final split = _splitAtTab(pieces);
        if (split == null) {
          x = first;
        } else {
          label = _paragraph(split.$1, TextAlign.left, 0, first, f, unit);
          pieces = split.$2;
          final end = first + label.painter.width;
          if (end > left) x = _nextStop(end, f, unit);
        }
      }
      final part = _paragraph(pieces, align, first - left, x, f, unit);
      final room = math.max(CadTextLayout.capHeight, wrap - x - f.right * unit);
      part.painter.layout(maxWidth: room);
      double base(_Part p) =>
          p.painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      var line = base(part);
      if (label != null) line = math.max(line, base(label));
      part.offset = Offset(x, y + line - base(part));
      label?.offset = Offset(first, y + line - base(label));
      baseline ??= line;
      if (label != null) parts.add(label);
      parts.add(part);
      final w = part.painter.width;
      width = math.max(width, x + w);
      spares.add((
        start,
        parts.length,
        align == TextAlign.center
            ? 0.5
            : align == TextAlign.right
            ? 1
            : 0,
      ));
      y = [
        for (final p in [?label, part]) p.offset.dy + p.painter.height,
      ].reduce(math.max);
    }
    if (wrap.isFinite) width = math.max(width, wrap);
    // Each paragraph was laid out as wide as its text; put it where it
    // belongs in the full width.
    for (final (start, end, share) in spares) {
      if (share == 0) continue;
      final last = parts[end - 1];
      final spare = width - last.offset.dx - last.painter.width;
      for (var i = start; i < end; i++) {
        parts[i].offset += Offset(spare * share, 0);
      }
    }
    final top = [
      for (final piece in paragraphs.first.pieces) piece.format.heightScale,
    ].fold(0.0, math.max);
    return CadTextLayout._(
      parts,
      width: width,
      height: y,
      baseline: baseline!,
      capTop: baseline - CadTextLayout.capHeight * (top > 0 ? top : 1),
      widthFactor: common,
    );
  }

  static double _nextStop(double x, CadParagraphFormat f, double unit) {
    for (final t in f.tabs) {
      if (t * unit > x) return t * unit;
    }
    // Past the paragraph's own stops the default ones carry on.
    final step = 4 * unit;
    return ((x / step).floor() + 1) * step;
  }

  static (List<CadTextPiece>, List<CadTextPiece>)? _splitAtTab(
    List<CadTextPiece> pieces,
  ) {
    for (final (i, p) in pieces.indexed) {
      if (p is! CadTextSpan) continue;
      final at = p.text.indexOf('\t');
      if (at < 0) continue;
      return (
        [...pieces.take(i), CadTextSpan(p.text.substring(0, at), p.format)],
        [
          CadTextSpan(p.text.substring(at + 1), p.format),
          ...pieces.skip(i + 1),
        ],
      );
    }
    return null;
  }

  static final _words = RegExp(r'\s+|\S+');

  /// Builds and lays out one paragraph on a single line. It starts at [x]
  /// (for its tab stops), with its first line moved right by [indent].
  _Part _paragraph(
    List<CadTextPiece> pieces,
    TextAlign align,
    double indent,
    double x,
    CadParagraphFormat f,
    double unit,
  ) {
    final spans = <InlineSpan>[];
    final boxes = <_Box>[];
    void add(_Box b) {
      boxes.add(b);
      spans.add(
        const WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: SizedBox.shrink(),
        ),
      );
    }

    if (indent > 0) add(_Gap(indent));
    var lineScale = 1.0;
    for (final piece in pieces) {
      final format = piece.format;
      final style = _style(format);
      switch (piece) {
        case CadTextStack(:final upper, :final lower):
          TextPainter half(String s) =>
              _painter(TextSpan(text: s, style: style))..layout();
          add(
            _Stack(
              piece,
              half(upper),
              half(lower),
              CadTextLayout.capHeight * lineScale,
              style.color!,
            ),
          );
        case CadTextSpan(:final text):
          lineScale = format.heightScale;
          final scale = _widthOf(format) / common;
          final boxed = scale != 1 || format.oblique != 0;
          for (final (i, bit) in text.split('\t').indexed) {
            if (i > 0) {
              final probe = _measure(spans, boxes, align);
              final at = x + probe;
              add(_Gap(_nextStop(at, f, unit) - at));
            }
            if (!boxed) {
              if (bit.isNotEmpty) spans.add(TextSpan(text: bit, style: style));
              continue;
            }
            for (final m in _words.allMatches(bit)) {
              final word = m[0]!;
              if (word.trim().isEmpty) {
                // A space has no shape, so its size alone sets its width.
                spans.add(
                  TextSpan(
                    text: word,
                    style: style.copyWith(fontSize: style.fontSize! * scale),
                  ),
                );
                continue;
              }
              add(
                _Word(
                  _painter(TextSpan(text: word, style: style))..layout(),
                  scale,
                  format.oblique,
                ),
              );
            }
          }
      }
    }
    final painter = _assemble(spans, boxes, align)..layout();
    return _Part(painter, Offset.zero, boxes);
  }

  static double _measure(
    List<InlineSpan> spans,
    List<_Box> boxes,
    TextAlign align,
  ) {
    final p = _assemble(List.of(spans), boxes, align)..layout();
    // Trailing spaces count here, unlike in the painter's width.
    final end = p.getOffsetForCaret(
      TextPosition(offset: p.plainText.length),
      Rect.zero,
    );
    p.dispose();
    return end.dx;
  }

  static TextPainter _assemble(
    List<InlineSpan> spans,
    List<_Box> boxes,
    TextAlign align,
  ) {
    final painter = _painter(
      TextSpan(
        style: const TextStyle(fontSize: CadTextLayout.fontSize, height: 1.25),
        children: spans,
      ),
      align: align,
    );
    if (boxes.isNotEmpty) {
      painter.setPlaceholderDimensions([
        for (final b in boxes)
          PlaceholderDimensions(
            size: Size(b.width, b.ascent + b.descent),
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            baselineOffset: b.ascent,
          ),
      ]);
    }
    return painter;
  }
}
