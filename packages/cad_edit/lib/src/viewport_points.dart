import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

/// Where in the model the sheet points [a] and [b] are, on lines that [v]
/// shows there. [scene] is model space, and [shows] says which of it the
/// viewport shows.
///
/// Many points of the model are behind one of the sheet. One line with both
/// on it is what was meant; failing that, those nearest the viewer. Null
/// when either is on no line.
(CadVec3, CadVec3)? modelPointsBehind(
  CadScene scene,
  CadViewport v,
  CadVec3 a,
  CadVec3 b, {
  bool Function(CadSceneItem item)? shows,
}) {
  final (_, _, toViewer) = v.axes;
  final near = 1e-5 * math.max(v.width, v.height);
  final l = scene.lines, o = scene.origin;
  CadVec3 at(int k) => CadVec3(l[k], l[k + 1], l[k + 2]) + o;

  (CadVec3, CadVec3)? edge;
  CadVec3? first, second;
  var edgeDepth = double.negativeInfinity;
  var firstDepth = edgeDepth, secondDepth = edgeDepth;
  for (final item in scene.items) {
    final (from, to) = item.lines;
    if (from >= to || shows != null && !shows(item)) continue;
    for (var k = from; k < to; k++) {
      final p = at(k * 6), q = at(k * 6 + 3);
      final s = v.toSheet(p), t = v.toSheet(q);
      final p1 = _on(a, s, t, p, q, near, toViewer);
      final p2 = _on(b, s, t, p, q, near, toViewer);
      if (p1 != null) {
        final d = p1.dot(toViewer);
        if (d > firstDepth) (first, firstDepth) = (p1, d);
      }
      if (p2 != null) {
        final d = p2.dot(toViewer);
        if (d > secondDepth) (second, secondDepth) = (p2, d);
      }
      if (p1 != null && p2 != null) {
        final d = (p1 + p2).dot(toViewer) / 2;
        if (d > edgeDepth) (edge, edgeDepth) = ((p1, p2), d);
      }
    }
  }
  return edge ?? (first == null || second == null ? null : (first, second));
}

/// The point from [p] to [q], shown on the sheet from [s] to [t], that is
/// seen at [at]. Where they are seen end on, the end [toViewer].
CadVec3? _on(
  CadVec3 at,
  CadVec3 s,
  CadVec3 t,
  CadVec3 p,
  CadVec3 q,
  double near,
  CadVec3 toViewer,
) {
  if (at.x < math.min(s.x, t.x) - near ||
      at.x > math.max(s.x, t.x) + near ||
      at.y < math.min(s.y, t.y) - near ||
      at.y > math.max(s.y, t.y) + near) {
    return null;
  }
  final dx = t.x - s.x, dy = t.y - s.y, long = dx * dx + dy * dy;
  if (long <= near * near) return (q - p).dot(toViewer) > 0 ? q : p;
  var f = ((at.x - s.x) * dx + (at.y - s.y) * dy) / long;
  f = f.clamp(0.0, 1.0);
  final off = CadVec3(s.x + dx * f - at.x, s.y + dy * f - at.y).length;
  if (off > near) return null;
  // Its ends exactly.
  final slack = near / math.sqrt(long);
  if (f < slack) return p;
  if (f > 1 - slack) return q;
  return p + (q - p) * f;
}
