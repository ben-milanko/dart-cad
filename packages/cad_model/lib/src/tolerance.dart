import 'dart:math' as math;

import 'color.dart';
import 'entities.dart';
import 'geometry.dart';

/// What a tolerance frame looks like, as plain entities.
extension CadToleranceParts on CadTolerance {
  /// Height of one row.
  double get rowHeight => textHeight + gap * 2;

  /// Length of the longest row.
  double get frameWidth => _rows().fold(
    0,
    (w, row) => math.max(w, row.fold(0, (s, cell) => s + _cellWidth(cell))),
  );

  /// Its boxes, symbols and text.
  List<CadEntity> toEntities() {
    if (!(textHeight > 0)) return const [];
    final x = xAxis.normalized(), y = normal.cross(xAxis).normalized();
    CadVec3 at(double u, double v) => position + x * u + y * v;
    final dir = wcsToOcs(normal, x);
    final turn = math.atan2(dir.y, dir.x);
    final lines = props.copyWith(
      color: lineColor is CadByBlock ? null : lineColor,
    );
    final texts = props.copyWith(
      color: textColor is CadByBlock ? null : textColor,
    );
    final out = <CadEntity>[];
    void line(double u0, double v0, double u1, double v1, CadEntityProps p) =>
        out.add(CadLine(p, start: at(u0, v0), end: at(u1, v1)));

    void letters(String s, double u, double v, double width, double height) =>
        out.add(
          CadText(
            texts,
            text: s,
            position: wcsToOcs(normal, at(u, v - height / 2)),
            alignPoint: wcsToOcs(normal, at(u + width, v - height / 2)),
            height: height,
            rotation: turn,
            hAlign: CadTextHAlign.fit,
            style: textStyle,
            normal: normal,
          ),
        );

    void symbol(String s, double u, double v) {
      final h = textHeight, strokes = _symbols[s]!;
      for (final l in strokes.lines) {
        line(u + l.$1 * h, v + l.$2 * h, u + l.$3 * h, v + l.$4 * h, texts);
      }
      for (final (cu, cv, r, sweep) in strokes.arcs) {
        final center = wcsToOcs(normal, at(u + cu * h, v + cv * h));
        out.add(
          sweep >= 2 * math.pi
              ? CadCircle(texts, center: center, radius: r * h, normal: normal)
              : CadArc(
                  texts,
                  center: center,
                  radius: r * h,
                  startAngle: turn,
                  endAngle: turn + sweep,
                  normal: normal,
                ),
        );
      }
      if (strokes.letter case final l?) {
        final w = _width(l) * h * 0.7;
        letters(l, u - w / 2, v, w, h * 0.7);
      }
    }

    var v = 0.0;
    for (final row in _rows()) {
      final top = v + rowHeight / 2, bottom = v - rowHeight / 2;
      var u = 0.0;
      for (final cell in row) {
        final end = u + _cellWidth(cell);
        line(u, bottom, end, bottom, lines);
        line(u, top, end, top, lines);
        line(u, bottom, u, top, lines);
        var pen = u + gap;
        for (final piece in cell) {
          final w = piece.width * textHeight;
          if (piece.symbol) {
            symbol(piece.text, pen + w / 2, v);
          } else if (piece.text.trim().isNotEmpty) {
            letters(piece.text, pen, v, w, textHeight);
          }
          pen += w;
        }
        u = end;
      }
      if (row.isNotEmpty) line(u, bottom, u, top, lines);
      v -= rowHeight;
    }
    return out;
  }

  double _cellWidth(List<_Piece> cell) =>
      cell.fold(0.0, (s, p) => s + p.width * textHeight) + gap * 2;

  /// The boxes of each row that hold anything.
  List<List<List<_Piece>>> _rows() => [
    for (final row in text.replaceAll('^J', '\n').split(RegExp(r'\r?\n|\\P')))
      if (row.trim().isNotEmpty)
        [
          for (final cell in row.split(RegExp('%%[vV]')).map(_pieces))
            if (cell.isNotEmpty) cell,
        ],
  ];

  static final _token = RegExp(
    r'\\[fF]([^;|]*)[^;]*;|\\[AHWQTCc][^;]*;|\\([LlOoKk])|\\(.)|'
    r'%%([cCdDpP])|([{}])|([^{}\\%]+|.)',
    dotAll: true,
  );

  static List<_Piece> _pieces(String cell) {
    final out = <_Piece>[];
    var gdt = false;
    final outer = <bool>[];
    void plain(String s) {
      if (s.isEmpty) return;
      if (out.isNotEmpty && !out.last.symbol) {
        s = out.removeLast().text + s;
      }
      out.add(_Piece(s, false));
    }

    for (final m in _token.allMatches(cell)) {
      if (m[1] case final font?) {
        gdt = font.toLowerCase().startsWith('gdt');
      } else if (m[3] case final literal?) {
        plain(literal);
      } else if (m[4] case final code?) {
        switch (code.toLowerCase()) {
          case 'c':
            out.add(_Piece('n', true));
          case 'd':
            plain('°');
          default:
            plain('±');
        }
      } else if (m[5] case final brace?) {
        if (brace == '{') {
          outer.add(gdt);
        } else if (outer.isNotEmpty) {
          gdt = outer.removeLast();
        }
      } else if (m[6] case final s?) {
        if (!gdt) {
          plain(s);
          continue;
        }
        for (final c in s.split('')) {
          if (_symbols.containsKey(c.toLowerCase())) {
            out.add(_Piece(c.toLowerCase(), true));
          } else {
            plain(c);
          }
        }
      }
    }
    if (out.every((p) => !p.symbol && p.text.trim().isEmpty)) return const [];
    return out;
  }
}

class _Piece {
  _Piece(this.text, this.symbol);
  final String text;

  /// A letter of the gdt font instead of text.
  final bool symbol;

  /// Relative to the text height.
  double get width => symbol ? 1.4 : _width(text);
}

/// About how wide [s] comes out in a plain sans-serif, relative to its
/// height. The text is fitted to this, so it only has to look natural.
double _width(String s) {
  var w = 0.0;
  for (final c in s.split('')) {
    w += switch (c) {
      '.' || ',' || ' ' || ':' || "'" || 'I' || 'i' || 'l' || '|' => 0.4,
      '-' || '(' || ')' || '/' || '°' => 0.5,
      'M' || 'W' || 'm' => 1.15,
      _ when c.toUpperCase() == c && c.toLowerCase() != c => 0.95,
      _ => 0.78,
    };
  }
  return w;
}

/// How a letter of the gdt font is drawn, in text heights from its middle:
/// lines as (x0, y0, x1, y1) and arcs as (x, y, radius, sweep from +X).
class _Strokes {
  const _Strokes({this.lines = const [], this.arcs = const [], this.letter});
  final List<(double, double, double, double)> lines;
  final List<(double, double, double, double)> arcs;
  final String? letter;
}

const _turn = 2 * math.pi;
const _symbols = {
  // Angularity.
  'a': _Strokes(lines: [(-0.5, -0.4, 0.5, -0.4), (-0.5, -0.4, 0.4, 0.4)]),
  // Perpendicularity.
  'b': _Strokes(lines: [(-0.5, -0.45, 0.5, -0.45), (0, -0.45, 0, 0.5)]),
  // Flatness.
  'c': _Strokes(
    lines: [
      (-0.6, -0.3, 0.3, -0.3),
      (0.3, -0.3, 0.6, 0.3),
      (0.6, 0.3, -0.3, 0.3),
      (-0.3, 0.3, -0.6, -0.3),
    ],
  ),
  // Profile of a surface.
  'd': _Strokes(
    lines: [(-0.55, -0.25, 0.55, -0.25)],
    arcs: [(0, -0.25, 0.55, math.pi)],
  ),
  // Circularity.
  'e': _Strokes(arcs: [(0, 0, 0.5, _turn)]),
  // Parallelism.
  'f': _Strokes(lines: [(-0.4, -0.5, 0.1, 0.5), (-0.1, -0.5, 0.4, 0.5)]),
  // Cylindricity.
  'g': _Strokes(
    lines: [(-0.49, -0.31, -0.04, 0.58), (0.04, -0.58, 0.49, 0.31)],
    arcs: [(0, 0, 0.3, _turn)],
  ),
  // Circular runout.
  'h': _Strokes(
    lines: [
      (-0.35, -0.5, 0.35, 0.5),
      (0.35, 0.5, 0.3, 0.15),
      (0.35, 0.5, 0.04, 0.33),
    ],
  ),
  // Symmetry.
  'i': _Strokes(
    lines: [
      (-0.3, 0.3, 0.3, 0.3),
      (-0.55, 0, 0.55, 0),
      (-0.3, -0.3, 0.3, -0.3),
    ],
  ),
  // Position.
  'j': _Strokes(
    lines: [(-0.6, 0, 0.6, 0), (0, -0.6, 0, 0.6)],
    arcs: [(0, 0, 0.36, _turn)],
  ),
  // Profile of a line.
  'k': _Strokes(arcs: [(0, -0.25, 0.55, math.pi)]),
  // Material conditions, and a projected zone.
  'l': _Strokes(arcs: [(0, 0, 0.6, _turn)], letter: 'L'),
  'm': _Strokes(arcs: [(0, 0, 0.6, _turn)], letter: 'M'),
  'p': _Strokes(arcs: [(0, 0, 0.6, _turn)], letter: 'P'),
  's': _Strokes(arcs: [(0, 0, 0.6, _turn)], letter: 'S'),
  // Diameter.
  'n': _Strokes(lines: [(-0.3, -0.55, 0.3, 0.55)], arcs: [(0, 0, 0.4, _turn)]),
  // Concentricity.
  'r': _Strokes(arcs: [(0, 0, 0.52, _turn), (0, 0, 0.28, _turn)]),
  // Total runout.
  't': _Strokes(
    lines: [
      (-0.6, -0.4, 0.05, -0.4),
      (-0.6, -0.4, -0.05, 0.45),
      (-0.05, 0.45, -0.09, 0.13),
      (-0.05, 0.45, -0.33, 0.3),
      (0.05, -0.4, 0.6, 0.45),
      (0.6, 0.45, 0.56, 0.13),
      (0.6, 0.45, 0.32, 0.3),
    ],
  ),
  // Straightness.
  'u': _Strokes(lines: [(-0.55, 0, 0.55, 0)]),
};
