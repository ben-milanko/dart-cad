import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

/// An area and the length of its boundary, in drawing units.
typedef CadArea = ({double area, double perimeter});

/// The area [e] encloses, measured in its own plane, or null when it
/// isn't a closed shape. A polyline, spline or arc of an ellipse whose ends
/// meet counts as closed, whatever its flag says. Hatches fill by the
/// even-odd rule, so islands are left out of the area, and their edges are
/// part of the perimeter.
CadArea? areaOf(CadEntity e) {
  final a = switch (e) {
    CadCircle(:final radius) => (
      area: math.pi * radius * radius,
      perimeter: 2 * math.pi * radius,
    ),
    CadEllipse() => _ellipse(e),
    CadPolyline() => _polyline(e),
    CadHatch() => _hatch(e),
    // A solid's corners zigzag: the third is opposite the first.
    CadSolid(corners: [final a, final b, final c, final d]) => _ring([
      a,
      b,
      d,
      c,
    ]),
    CadFace(:final corners) => _ring(corners),
    CadSpline() => _spline(e),
    _ => null,
  };
  return a != null && a.area > 0 && a.area.isFinite ? a : null;
}

/// The area and perimeter of the polygon through [points], joined back to
/// the first.
CadArea polygonArea(List<(double, double)> points) =>
    _loop([for (final (x, y) in points) CadPolylineVertex(x, y)]);

/// Signed area of the closed loop through [vs], following its arcs:
/// positive when it runs counter-clockwise.
double signedLoopArea(List<CadPolylineVertex> vs) => _signedLoop(vs).area;

/// Length of the closed loop through [vs], following its arcs.
double loopLength(List<CadPolylineVertex> vs) => _loop(vs).perimeter;

/// Length along the 2D polyline [e], following its arcs.
double polylineLength(CadPolyline e) =>
    _loop(e.vertices, closed: e.closed).perimeter;

CadArea _loop(List<CadPolylineVertex> vs, {bool closed = true}) {
  final m = _signedLoop(vs, closed: closed);
  return (area: m.area.abs(), perimeter: m.perimeter);
}

CadArea _signedLoop(List<CadPolylineVertex> vs, {bool closed = true}) {
  var area = 0.0, length = 0.0;
  final n = vs.length;
  if (n == 0) return (area: 0, perimeter: 0);
  // From the first vertex, so that far-off coordinates keep their digits.
  final ox = vs[0].x, oy = vs[0].y;
  for (var i = 0; i < (closed ? n : n - 1); i++) {
    final a = vs[i], b = vs[(i + 1) % n];
    area += ((a.x - ox) * (b.y - oy) - (b.x - ox) * (a.y - oy)) / 2;
    final chord = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
    if (a.bulge.abs() < 1e-9) {
      length += chord;
      continue;
    }
    // A bulge is the tangent of a quarter of the arc's angle.
    final q = a.bulge, angle = 4 * math.atan(q);
    final r = chord * (1 + q * q) / (4 * q).abs();
    length += r * angle.abs();
    area += r * r / 2 * (angle - math.sin(angle));
  }
  return (area: area, perimeter: length);
}

CadArea? _polyline(CadPolyline e) {
  final vs = e.vertices;
  if (vs.length < 2) return null;
  if (e.is3d) {
    return _closed([for (final v in vs) CadVec3(v.x, v.y, v.z)], e.closed);
  }
  if (!e.closed && !_meet(vs.first.x, vs.first.y, vs.last.x, vs.last.y, vs)) {
    return null;
  }
  // The last vertex of an unflagged loop repeats the first, and its bulge
  // leads nowhere.
  return _loop(e.closed ? vs : vs.sublist(0, vs.length - 1));
}

/// Whether two ends are the same point, for a shape the size of [vs].
bool _meet(
  double x0,
  double y0,
  double x1,
  double y1,
  List<CadPolylineVertex> vs,
) {
  final b = CadBounds();
  for (final v in vs) {
    b.add(v.x, v.y);
  }
  final eps = math.max(b.width, b.height) * 1e-6;
  return (x1 - x0).abs() <= eps && (y1 - y0).abs() <= eps;
}

CadArea? _closed(List<CadVec3> ps, bool closed) {
  if (ps.length < 3) return null;
  if (closed) return _ring(ps);
  var size = 0.0;
  for (final p in ps) {
    size = math.max(size, (p - ps.first).length);
  }
  return (ps.last - ps.first).length <= size * 1e-6 ? _ring(ps) : null;
}

/// A flat ring in space; null when it isn't flat, as it has no one area.
CadArea? _ring(List<CadVec3> ps) {
  if (ps.length < 3) return null;
  final o = ps.first;
  var nx = 0.0, ny = 0.0, nz = 0.0, length = 0.0, size = 0.0;
  for (var i = 0; i < ps.length; i++) {
    final a = ps[i] - o, b = ps[(i + 1) % ps.length] - o;
    nx += a.y * b.z - a.z * b.y;
    ny += a.z * b.x - a.x * b.z;
    nz += a.x * b.y - a.y * b.x;
    length += (b - a).length;
    size = math.max(size, a.length);
  }
  final n = math.sqrt(nx * nx + ny * ny + nz * nz);
  if (n == 0) return null;
  for (final p in ps) {
    final d = p - o;
    if ((d.x * nx + d.y * ny + d.z * nz).abs() / n > size * 1e-6) return null;
  }
  return (area: n / 2, perimeter: length);
}

CadArea? _ellipse(CadEllipse e) {
  final sweep = (e.endParam - e.startParam).abs();
  if (sweep < 2 * math.pi - 1e-6) return null;
  final a = e.majorAxis.length, b = a * e.ratio.abs();
  // Equal steps of a smooth, periodic function converge very fast.
  const steps = 1024;
  var sum = 0.0;
  for (var i = 0; i < steps; i++) {
    final t = 2 * math.pi * i / steps;
    final x = a * math.sin(t), y = b * math.cos(t);
    sum += math.sqrt(x * x + y * y);
  }
  return (area: math.pi * a * b, perimeter: sum * 2 * math.pi / steps);
}

CadArea? _spline(CadSpline e) => _closed(splinePoints(e), e.closed);

CadArea? _hatch(CadHatch e) {
  final loops = [
    for (final l in e.loops)
      if (l.length >= 2) l,
  ];
  if (loops.isEmpty) return null;
  final rings = [for (final l in loops) _outline(l)];
  var area = 0.0, length = 0.0;
  for (var i = 0; i < loops.length; i++) {
    final m = _loop(loops[i]);
    var depth = 0;
    for (var j = 0; j < loops.length; j++) {
      if (j != i && _inside(rings[i], rings[j])) depth++;
    }
    area += depth.isEven ? m.area : -m.area;
    length += m.perimeter;
  }
  return (area: area, perimeter: length);
}

/// A loop as points, with its bulges as short chords.
List<CadVec3> _outline(List<CadPolylineVertex> vs) => [
  for (var i = 0; i < vs.length; i++) ...[
    CadVec3(vs[i].x, vs[i].y),
    if (vs[i].bulge != 0)
      ...bulgeSegment(
        CadVec3(vs[i].x, vs[i].y),
        CadVec3(vs[(i + 1) % vs.length].x, vs[(i + 1) % vs.length].y),
        vs[i].bulge,
      ),
  ],
];

/// Whether ring [a] lies in ring [b]: most of its edges' midpoints do, so
/// a corner that touches doesn't decide it.
bool _inside(List<CadVec3> a, List<CadVec3> b) {
  var hits = 0;
  for (var i = 0; i < a.length; i++) {
    final p = a[i], q = a[(i + 1) % a.length];
    final x = (p.x + q.x) / 2, y = (p.y + q.y) / 2;
    var inside = false;
    for (var k = 0, j = b.length - 1; k < b.length; j = k++) {
      final u = b[k], v = b[j];
      if ((u.y > y) != (v.y > y) &&
          x < (v.x - u.x) * (y - u.y) / (v.y - u.y) + u.x) {
        inside = !inside;
      }
    }
    if (inside) hits++;
  }
  return hits * 2 > a.length;
}
