import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'entity_ops.dart';
import 'modify.dart';

const _tau = 2 * math.pi;

/// [e] with [m] applied, where [m] may stretch or shear (unlike
/// [transformEntity], which needs a similarity transform). Circles and arcs
/// become ellipses, and a polyline with arc segments breaks into lines and
/// elliptical arcs, so this can return several entities.
///
/// Null for a block reference that [m] shears: no insert can describe that,
/// so its content has to be placed instead.
List<CadEntity>? transformAffine(CadEntity e, CadMatrix m) {
  final p = e.props;
  switch (e) {
    case CadCircle(:final center, :final radius, :final normal):
      return [_circular(p, m, center, radius, 0, _tau, normal)];
    case CadArc(:final center, :final radius, :final normal):
      return [
        _circular(p, m, center, radius, e.startAngle, e.endAngle, normal),
      ];
    case CadEllipse(:final majorAxis):
      final minor = e.normal.normalized().cross(majorAxis) * e.ratio;
      return [
        _ellipse(
          p,
          m.map(e.center),
          m.mapVector(majorAxis),
          m.mapVector(minor),
          e.startParam,
          e.endParam,
        ),
      ];
    case CadPolyline() when !e.is3d:
      return _polyline(e, m);
    case CadSolid(:final corners, :final normal):
      final (mo, n) = _plane(m, normal);
      return [
        CadSolid(p, corners: [for (final c in corners) mo.map(c)], normal: n),
      ];
    case CadText():
      return [_text(e, m)];
    case CadInsert():
      final i = _insert(e, m);
      return i == null ? null : [i];
    case CadHatch():
      return [_hatch(e, m)];
    // The curve through fit points depends on the distances between them, so
    // a stretch has to work on its control points.
    case CadSpline(controlPoints: [], fitPoints: [_, _, ...])
        when _stretches(m):
      final c = splineThroughFitPoints(e) ?? e;
      return [
        transformEntity(
          CadSpline(
            p,
            degree: c.degree,
            knots: c.knots,
            controlPoints: c.controlPoints,
            fitPoints: c.controlPoints.isEmpty ? c.fitPoints : const [],
            closed: c.closed,
          ),
          m,
        ),
      ];
    // Defined by points alone, or (MTEXT, viewports) with no way to hold a
    // stretch: those take the average scale, which is how they are drawn.
    case CadLeader() ||
        CadImage() ||
        CadRay() ||
        CadWipeout() ||
        CadMLine() ||
        CadTolerance() ||
        CadDimension() ||
        CadLine() ||
        CadPoint() ||
        CadPolyline() ||
        CadFace() ||
        CadSpline() ||
        CadMText() ||
        CadViewport():
      return [transformEntity(e, m, textUp: true)];
  }
}

/// Whether [m] changes any proportions, rather than only moving, turning,
/// mirroring and scaling evenly.
bool _stretches(CadMatrix m) {
  final x = m.mapVector(const CadVec3(1, 0));
  final y = m.mapVector(const CadVec3(0, 1));
  final z = m.mapVector(CadVec3.unitZ);
  final s = x.dot(x), eps = 1e-9 * s;
  return (y.dot(y) - s).abs() > eps ||
      (z.dot(z) - s).abs() > eps ||
      x.dot(y).abs() > eps ||
      x.dot(z).abs() > eps ||
      y.dot(z).abs() > eps;
}

/// [m] as a map from the OCS of [normal] to the OCS of the plane it lands
/// in, and that plane's normal. The normal is the one facing up, so plan
/// geometry stays in plan when mirrored.
(CadMatrix, CadVec3) _plane(CadMatrix m, CadVec3 normal) {
  final o = CadMatrix.ocs(normal);
  final mo = m * o;
  // The normal of a stretched plane isn't the stretched normal.
  final n = _up(CadVec3(mo.a, mo.d, mo.g).cross(CadVec3(mo.b, mo.e, mo.h)));
  final r = CadMatrix.ocs(n);
  final inverse = CadMatrix(
    r.a,
    r.d,
    r.g,
    0,
    r.b,
    r.e,
    r.h,
    0,
    r.c,
    r.f,
    r.i,
    0,
  );
  return (inverse * mo, n);
}

/// [n] as a unit normal facing up (+Z when it has no length).
CadVec3 _up(CadVec3 n) {
  final l = n.length;
  if (l == 0) return CadVec3.unitZ;
  final u = n * ((n.z < 0 ? -1 : 1) / l);
  return u.x.abs() < 1e-12 && u.y.abs() < 1e-12 ? CadVec3.unitZ : u;
}

CadEllipse _circular(
  CadEntityProps p,
  CadMatrix m,
  CadVec3 center,
  double radius,
  double a0,
  double a1,
  CadVec3 normal,
) {
  final mo = m * CadMatrix.ocs(normal);
  return _ellipse(
    p,
    mo.map(center),
    mo.mapVector(CadVec3(radius, 0)),
    mo.mapVector(CadVec3(0, radius)),
    a0,
    a1,
  );
}

/// The ellipse `c + u cos t + v sin t` for t from [t0] to [t1], where [u]
/// and [v] need not be perpendicular.
CadEllipse _ellipse(
  CadEntityProps p,
  CadVec3 c,
  CadVec3 u,
  CadVec3 v,
  double t0,
  double t1,
) {
  // The parameter at which the curve is furthest from its centre.
  final t = math.atan2(2 * u.dot(v), u.dot(u) - v.dot(v)) / 2;
  final cos = math.cos(t), sin = math.sin(t);
  final major = u * cos + v * sin, minor = v * cos - u * sin;
  final cross = major.cross(minor);
  var sweep = t1 - t0;
  while (sweep <= 1e-12) {
    sweep += _tau;
  }
  final full = sweep >= _tau - 1e-9;
  // Facing the other way, the parameter runs backwards.
  final start = full
      ? 0.0
      : cross.z < 0
      ? (t - t0 - sweep) % _tau
      : (t0 - t) % _tau;
  final length = major.length;
  return CadEllipse(
    p,
    center: c,
    majorAxis: major,
    ratio: length == 0 ? 1 : math.min(1, minor.length / length),
    startParam: start,
    endParam: start + (full ? _tau : sweep),
    normal: _up(cross),
  );
}

List<CadEntity> _polyline(CadPolyline e, CadMatrix m) {
  final v = e.vertices;
  final (mo, n) = _plane(m, e.normal);
  final z = e.elevation;
  CadPolyline of(List<CadPolylineVertex> vertices) => CadPolyline(
    e.props,
    vertices: vertices,
    closed: e.closed,
    elevation: mo.map(CadVec3(0, 0, z)).z,
    normal: n,
  );
  CadPolylineVertex at(CadVec3 q, [double w0 = 0, double w1 = 0]) =>
      CadPolylineVertex(
        mo.mapX(q.x, q.y, z),
        mo.mapY(q.x, q.y, z),
        startWidth: w0,
        endWidth: w1,
      );

  final wide =
      e.constantWidth > 0 || v.any((v) => v.startWidth > 0 || v.endWidth > 0);
  if (!wide) {
    // The last vertex of an open polyline has no segment of its own.
    final segments = e.closed ? v : v.take(math.max(0, v.length - 1));
    if (segments.every((v) => v.bulge == 0)) {
      return [
        of([for (final q in v) at(CadVec3(q.x, q.y))]),
      ];
    }
    final o = m * CadMatrix.ocs(e.normal);
    return [
      for (final c in curvesOf(
        CadPolyline(e.props, vertices: v, closed: e.closed),
      ))
        switch (c) {
          CadSegment() => CadLine(
            e.props,
            start: o.map(CadVec3(c.x0, c.y0, z)),
            end: o.map(CadVec3(c.x1, c.y1, z)),
          ),
          CadArcCurve() => _circular(
            e.props,
            m,
            CadVec3(c.cx, c.cy, z),
            c.r,
            c.start,
            c.start + c.sweep,
            e.normal,
          ),
        },
    ];
  }

  // Only a polyline has a width, so arcs turn into short straight segments.
  // Each segment gets its own width: a stretch widens the ones across it.
  final det = (mo.a * mo.e - mo.b * mo.d).abs();
  final out = <CadPolylineVertex>[];
  for (var i = 0; i < (e.closed ? v.length : v.length - 1); i++) {
    final a = v[i], b = v[(i + 1) % v.length];
    final w0 = a.startWidth > 0 ? a.startWidth : e.constantWidth;
    final w1 = a.endWidth > 0 ? a.endWidth : e.constantWidth;
    final from = CadVec3(a.x, a.y);
    final pts = [from, ...bulgeSegment(from, CadVec3(b.x, b.y), a.bulge)];
    for (var k = 0; k + 1 < pts.length; k++) {
      final d = pts[k + 1] - pts[k];
      final mapped = mo.mapVector(d).length;
      final s = mapped == 0 ? 0.0 : det * d.length / mapped;
      double width(int j) => (w0 + (w1 - w0) * j / (pts.length - 1)) * s;
      out.add(at(pts[k], width(k), width(k + 1)));
    }
  }
  if (!e.closed && v.isNotEmpty) out.add(at(CadVec3(v.last.x, v.last.y)));
  return [of(out)];
}

CadText _text(CadText t, CadMatrix m) {
  // Takes care of the position, direction and staying readable.
  final placed = transformEntity(t, m, textUp: true) as CadText;
  final o = m * CadMatrix.ocs(t.normal);
  final c = math.cos(t.rotation), s = math.sin(t.rotation);
  final along = o.mapVector(CadVec3(c, s)), up = o.mapVector(CadVec3(-s, c));
  final width = along.length;
  final height = width == 0 ? 0.0 : along.cross(up).length / width;
  if (height == 0) return placed;
  // Mirrored text is drawn unmirrored, so it leans the other way.
  final lean = along.dot(up) / width * (m.mirrors ? -1 : 1);
  return copyText(
    placed,
    height: t.height * height,
    widthFactor: t.widthFactor * width / height,
    oblique: math.atan((lean + math.tan(t.oblique) * width) / height),
  );
}

CadInsert? _insert(CadInsert e, CadMatrix m) {
  final (mo, n) = _plane(m, e.normal);
  final r = mo * CadMatrix.rotationZ(e.rotation);
  final kx = math.sqrt(r.a * r.a + r.d * r.d);
  var ky = math.sqrt(r.b * r.b + r.e * r.e);
  // An insert's axes are perpendicular.
  if ((r.a * r.b + r.d * r.e).abs() > 1e-9 * kx * ky) return null;
  if (r.mirrors) ky = -ky;
  return CadInsert(
    e.props,
    block: e.block,
    position: mo.map(e.position),
    scale: CadVec3(e.scale.x * kx, e.scale.y * ky, e.scale.z * mo.i),
    rotation: math.atan2(r.d, r.a) % _tau,
    columns: e.columns,
    rows: e.rows,
    columnSpacing: e.columnSpacing * kx,
    rowSpacing: e.rowSpacing * ky,
    attributes: [for (final a in e.attributes) _text(a, m)],
    normal: n,
    clip: [for (final c in e.clip) mo.map(c)],
  );
}

CadHatch _hatch(CadHatch e, CadMatrix m) {
  final (mo, n) = _plane(m, e.normal);
  final z = e.elevation;
  // Loops only hold circular arcs, so curved edges turn into short straight
  // ones.
  List<CadPolylineVertex> loop(List<CadPolylineVertex> v) {
    CadVec3 at(int i) => CadVec3(v[i % v.length].x, v[i % v.length].y);
    return [
      for (var i = 0; i < v.length; i++)
        for (final q in bulgeSegment(at(i), at(i + 1), v[i].bulge))
          CadPolylineVertex(mo.mapX(q.x, q.y, z), mo.mapY(q.x, q.y, z)),
    ];
  }

  CadHatchLine line(CadHatchLine l) {
    final d = mo.mapVector(CadVec3(math.cos(l.angle), math.sin(l.angle)));
    final s = d.length;
    return CadHatchLine(
      angle: math.atan2(d.y, d.x) % _tau,
      base: mo.map(CadVec3(l.base.x, l.base.y, z)),
      offset: mo.mapVector(l.offset),
      dashes: [for (final x in l.dashes) x * s],
    );
  }

  return CadHatch(
    e.props,
    loops: [for (final l in e.loops) loop(l)],
    solid: e.solid,
    pattern: e.pattern,
    patternLines: [for (final l in e.patternLines) line(l)],
    elevation: mo.map(CadVec3(0, 0, z)).z,
    normal: n,
  );
}
