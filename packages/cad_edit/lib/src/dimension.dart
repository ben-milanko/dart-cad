import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// Geometry of a linear dimension, as AutoCAD draws it into a dimension's
/// anonymous block: extension lines, the dimension line, filled arrowheads
/// and the measured value centred above the line.
///
/// Measures from [p1] to [p2] along [direction] (radians; 0 for a
/// horizontal dimension, π/2 vertical, the angle of p1→p2 for aligned),
/// with the dimension line through [at]. Sizes follow [textHeight] like
/// AutoCAD's ISO-25 style: arrows the text height, extension lines
/// offset by a fifth of it and extended past the line by half.
List<CadEntity> linearDimensionGeometry(
  CadEntityProps props, {
  required CadVec3 p1,
  required CadVec3 p2,
  required CadVec3 at,
  required double direction,
  required double textHeight,
  String Function(double)? format,
}) {
  final u = CadVec3(math.cos(direction), math.sin(direction));
  final n = CadVec3(-u.y, u.x);
  // Position of the dimension line along the normal.
  final off = (at - p1).dot(n);
  final d1 = p1 + n * off;
  final d2 = d1 + u * ((p2 - p1).dot(u));
  final measured = (p2 - p1).dot(u).abs();
  final gap = textHeight * 0.2, over = textHeight * 0.5;
  final out = <CadEntity>[];

  // Extension lines run from near each origin to just past the line.
  void ext(CadVec3 from, CadVec3 to) {
    final v = to - from;
    final len = v.length;
    if (len <= gap) return;
    final dir = v * (1 / len);
    out.add(CadLine(props, start: from + dir * gap, end: to + dir * over));
  }

  ext(p1, d1);
  ext(p2, d2);
  out.add(CadLine(props, start: d1, end: d2));

  // Arrowheads point outward to each extension line.
  final arrow = textHeight;
  final along = d2 - d1;
  final len = along.length;
  if (len > 0) {
    final a = along * (1 / len);
    final w = arrow / 6;
    final perp = CadVec3(-a.y, a.x);
    for (final (tip, back) in [(d1, a), (d2, a * -1)]) {
      final base = tip + back * arrow;
      out.add(
        CadSolid(
          props,
          corners: [tip, base + perp * w, base - perp * w, base - perp * w],
        ),
      );
    }
  }

  // Text centred above the line, reading left to right.
  var rot = direction;
  final r = rot % (2 * math.pi);
  if (r > math.pi / 2 + 1e-9 && r <= 3 * math.pi / 2 + 1e-9) rot += math.pi;
  final up = CadVec3(-math.sin(rot), math.cos(rot));
  final mid = (d1 + d2) * 0.5 + up * (textHeight * 0.6);
  final text = (format ?? _plain)(measured);
  out.add(
    CadText(
      props,
      text: text,
      position: mid,
      alignPoint: mid,
      height: textHeight,
      rotation: rot,
      hAlign: CadTextHAlign.center,
      vAlign: CadTextVAlign.bottom,
    ),
  );
  return out;
}

/// The value with up to [decimals] places and trailing zeros dropped
/// (AutoCAD's DIMZIN 8).
String _plain(double v, [int decimals = 2]) {
  var s = v.toStringAsFixed(decimals);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s;
}

/// A name for a new anonymous dimension block not yet in [d].
String nextDimensionBlockName(CadDrawing d) {
  for (var i = d.blocks.length; ; i++) {
    final name = '*D$i';
    if (d.block(name) == null) return name;
  }
}
