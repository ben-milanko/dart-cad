import 'dart:math' as math;

import 'entities.dart';

/// Builds one boundary loop of a hatch from its edges, as DWG and DXF store
/// them.
class CadHatchPath {
  final vertices = <CadPolylineVertex>[];

  /// Adds a corner, with the [bulge] of the segment that leaves it.
  void add(double x, double y, [double bulge = 0]) {
    if (vertices.isNotEmpty) {
      final l = vertices.last;
      if ((l.x - x).abs() < 1e-12 && (l.y - y).abs() < 1e-12) {
        if (bulge == 0) return;
        vertices.removeLast();
      }
    }
    vertices.add(CadPolylineVertex(x, y, bulge: bulge));
  }

  /// Adds the arc of an ellipse around (cx, cy) with semi-axes [rx] and
  /// [ry], turned by [rotation], from [start] to [end] in radians.
  void addArc(
    double cx,
    double cy,
    double rx,
    double ry,
    double rotation,
    double start,
    double end, {
    required bool ccw,
  }) {
    // Clockwise edges store their angles mirrored about the x axis.
    final a0 = ccw ? start : -start;
    var sweep = end - start;
    if (!sweep.isFinite) return;
    // Not a loop: a damaged angle can be too large for one to end.
    if (sweep <= 0) sweep %= 2 * math.pi;
    if (sweep == 0) sweep = 2 * math.pi;
    if (sweep > 2 * math.pi) sweep = 2 * math.pi;
    if (!ccw) sweep = -sweep;
    final cr = math.cos(rotation), sr = math.sin(rotation);
    // A circle's arc stays one, in pieces of a third of a turn at most.
    // Polylines have no elliptical arcs, so those become chords of a degree.
    final round = (rx - ry).abs() <= 1e-9 * rx.abs();
    final step = round ? 2 * math.pi / 3 : math.pi / 180;
    final n = math.max(1, (sweep.abs() / step - 1e-9).ceil());
    final bulge = round ? math.tan(sweep / n / 4) : 0.0;
    for (var i = 0; i <= n; i++) {
      final t = a0 + sweep * i / n;
      final ex = rx * math.cos(t), ey = ry * math.sin(t);
      add(cx + ex * cr - ey * sr, cy + ex * sr + ey * cr, i < n ? bulge : 0);
    }
  }
}
