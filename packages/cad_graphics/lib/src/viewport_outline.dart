import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'tessellate.dart';
import 'transform.dart';

/// The edge of the window of [v] on its sheet, as a polygon: its boundary,
/// or its four sides when it has none that encloses anything. Interleaved
/// x, y.
Float64List viewportOutline(CadViewport v) {
  if (v.boundary case final e?) {
    if (_outlines[e] ??= _ring(e) case final ring when ring.isNotEmpty) {
      return ring;
    }
  }
  final hw = v.width / 2, hh = v.height / 2;
  final cx = v.center.x, cy = v.center.y;
  return Float64List.fromList([
    cx - hw, cy - hh, //
    cx + hw, cy - hh,
    cx + hw, cy + hh,
    cx - hw, cy + hh,
  ]);
}

/// Asked for on every frame and every move of the mouse while a viewport is
/// worked in.
final _outlines = Expando<Float64List>();

/// The points of [e], seen from above; empty when they enclose nothing.
Float64List _ring(CadEntity e) {
  final points = switch (e) {
    CadCircle(:final center, :final radius) => _turn(
      center,
      CadVec3(radius, 0),
      CadVec3(0, radius),
      CadMatrix.ocs(e.normal),
    ),
    // Cut straight across when it isn't a whole one.
    CadEllipse(:final center, :final majorAxis) => _turn(
      center,
      majorAxis,
      e.normal.normalized().cross(majorAxis) * e.ratio,
      CadMatrix.identity,
      from: e.startParam,
      to: e.endParam,
    ),
    CadPolyline() => _path(e),
    CadSpline() => splinePoints(e),
    _ => const <CadVec3>[],
  };
  final bounds = CadBounds();
  var twice = 0.0;
  final ring = Float64List(points.length * 2);
  for (final (i, p) in points.indexed) {
    if (!p.x.isFinite || !p.y.isFinite) return Float64List(0);
    ring[i * 2] = p.x;
    ring[i * 2 + 1] = p.y;
    bounds.add(p.x, p.y);
    // About the first point, so that far-off coordinates keep their digits.
    final o = points.first, q = points[(i + 1) % points.length];
    twice += (p.x - o.x) * (q.y - o.y) - (q.x - o.x) * (p.y - o.y);
  }
  final size = bounds.isEmpty ? 0.0 : math.max(bounds.width, bounds.height);
  return twice.abs() > 1e-9 * size * size ? ring : Float64List(0);
}

/// The most a side strays from a curve, as a fraction of its radius: the
/// curve itself is drawn along it, at any zoom.
const _stray = 4e-5;

List<CadVec3> _turn(
  CadVec3 center,
  CadVec3 u,
  CadVec3 v,
  CadMatrix m, {
  double from = 0,
  double to = 2 * math.pi,
}) {
  var sweep = (to - from) % (2 * math.pi);
  if (!(sweep > 1e-9)) sweep = 2 * math.pi;
  final n = fineArcSegments(sweep, 1, _stray);
  return [
    for (var i = 0; i <= n; i++)
      m.map(
        center +
            u * math.cos(from + sweep * i / n) +
            v * math.sin(from + sweep * i / n),
      ),
  ];
}

List<CadVec3> _path(CadPolyline e) {
  final vs = e.vertices;
  if (vs.length < 2) return const [];
  final m = e.is3d ? CadMatrix.identity : CadMatrix.ocs(e.normal);
  CadVec3 at(CadPolylineVertex v) => CadVec3(v.x, v.y, v.z);
  return [
    m.map(at(vs.first)),
    for (var i = 0; i < vs.length; i++)
      if (e.closed || i < vs.length - 1)
        for (final p in bulgeSegment(
          at(vs[i]),
          at(vs[(i + 1) % vs.length]),
          vs[i].bulge,
          sagitta: _stray * (at(vs[i]) - at(vs[(i + 1) % vs.length])).length,
        ))
          m.map(p),
  ];
}
