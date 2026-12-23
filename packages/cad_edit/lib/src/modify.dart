import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'affine.dart';
import 'construct.dart';
import 'entity_ops.dart';
import 'grips.dart';
import 'hatch_link.dart';

const _tau = 2 * math.pi;

double _normAngle(double a) {
  final t = a % _tau;
  return t < 0 ? t + _tau : t;
}

/// Counter-clockwise sweep from [a0] to [a1], in (0, 2π].
double _sweep(double a0, double a1) {
  final s = _normAngle(a1 - a0);
  return s == 0 ? _tau : s;
}

/// A straight or circular piece of geometry in the XY plane, used for
/// intersections (trim, extend, fillet).
sealed class CadCurve {
  const CadCurve();
}

class CadSegment extends CadCurve {
  const CadSegment(this.x0, this.y0, this.x1, this.y1);
  final double x0, y0, x1, y1;
}

/// An arc counter-clockwise from [start] through [sweep] radians, or a
/// full circle when [sweep] is 2π.
class CadArcCurve extends CadCurve {
  const CadArcCurve(this.cx, this.cy, this.r, this.start, this.sweep);
  final double cx, cy, r, start, sweep;

  bool get full => sweep >= _tau - 1e-12;

  /// Whether angle [a] lies on the arc.
  bool contains(double a, [double eps = 1e-9]) {
    // The start itself can come out a rounding error short of a full turn.
    final t = _normAngle(a - start);
    return full || t <= sweep + eps || t >= _tau - eps;
  }
}

/// The curves of [e] usable as cutting or boundary edges: lines, arcs,
/// circles and plan-view polyline segments.
List<CadCurve> curvesOf(CadEntity e) {
  switch (e) {
    case CadLine(:final start, :final end):
      return [CadSegment(start.x, start.y, end.x, end.y)];
    case CadCircle(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      return [CadArcCurve(center.x, center.y, radius, 0, _tau)];
    case CadArc(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      return [
        CadArcCurve(
          center.x,
          center.y,
          radius,
          _normAngle(e.startAngle),
          _sweep(e.startAngle, e.endAngle),
        ),
      ];
    case CadPolyline(:final vertices, :final normal)
        when normal.isUnitZ || e.is3d:
      final out = <CadCurve>[];
      final n = vertices.length;
      for (var i = 0; i < (e.closed ? n : n - 1); i++) {
        final a = vertices[i], b = vertices[(i + 1) % n];
        final bulge = e.is3d ? 0.0 : a.bulge;
        if (bulge == 0 || (a.x == b.x && a.y == b.y)) {
          out.add(CadSegment(a.x, a.y, b.x, b.y));
        } else {
          out.add(bulgeArc(a.x, a.y, b.x, b.y, bulge));
        }
      }
      return out;
    default:
      return const [];
  }
}

/// The one of [curvesOf] that [p] is nearest to; null when [e] has none.
CadCurve? curveAt(CadEntity e, (double, double) p) {
  final curves = curvesOf(e);
  if (curves.isEmpty) return null;
  if (e is! CadPolyline) return curves.single;
  final at = _nearestOnPolyline(e, curves, p).floor();
  return curves[math.min(at, curves.length - 1)];
}

/// The arc a polyline bulge describes, counter-clockwise.
CadArcCurve bulgeArc(double x0, double y0, double x1, double y1, double b) {
  final dx = x1 - x0, dy = y1 - y0;
  final chord = math.sqrt(dx * dx + dy * dy);
  // The centre sits off the chord midpoint along its left normal by
  // (c/2)(1 - b²)/(2b): left for a shallow counter-clockwise arc, right
  // once it passes a semicircle.
  final h = chord / 2 * (1 - b * b) / (2 * b);
  final r = (chord / 2 * (1 + b * b) / (2 * b)).abs();
  final mx = (x0 + x1) / 2, my = (y0 + y1) / 2;
  final cx = mx - dy / chord * h, cy = my + dx / chord * h;
  final a0 = math.atan2(y0 - cy, x0 - cx), a1 = math.atan2(y1 - cy, x1 - cx);
  return b > 0
      ? CadArcCurve(cx, cy, r, _normAngle(a0), _sweep(a0, a1))
      : CadArcCurve(cx, cy, r, _normAngle(a1), _sweep(a1, a0));
}

/// Intersections of two curves' underlying lines and circles. With
/// [bounded] only points on both pieces are returned.
List<(double, double)> intersect(
  CadCurve a,
  CadCurve b, {
  bool boundedA = true,
  bool boundedB = true,
}) {
  final out = <(double, double)>[];
  switch ((a, b)) {
    case (CadSegment(), CadSegment()):
      final p = _lineLine(a as CadSegment, b as CadSegment);
      if (p != null) out.add(p);
    case (CadSegment(), CadArcCurve()):
      out.addAll(_lineCircle(a as CadSegment, b as CadArcCurve));
    case (CadArcCurve(), CadSegment()):
      out.addAll(_lineCircle(b as CadSegment, a as CadArcCurve));
    case (CadArcCurve(), CadArcCurve()):
      out.addAll(_circleCircle(a as CadArcCurve, b as CadArcCurve));
  }
  return [
    for (final p in out)
      if ((!boundedA || _on(a, p)) && (!boundedB || _on(b, p))) p,
  ];
}

const _eps = 1e-9;

bool _on(CadCurve c, (double, double) p) => switch (c) {
  CadSegment() => () {
    final t = _param(c, p);
    return t >= -_eps && t <= 1 + _eps;
  }(),
  CadArcCurve() => c.contains(math.atan2(p.$2 - c.cy, p.$1 - c.cx)),
};

/// Position of [p] along segment [s] (0 at the start, 1 at the end).
double _param(CadSegment s, (double, double) p) {
  final dx = s.x1 - s.x0, dy = s.y1 - s.y0;
  final l2 = dx * dx + dy * dy;
  return l2 == 0 ? 0 : ((p.$1 - s.x0) * dx + (p.$2 - s.y0) * dy) / l2;
}

(double, double)? _lineLine(CadSegment a, CadSegment b) {
  final rx = a.x1 - a.x0, ry = a.y1 - a.y0;
  final sx = b.x1 - b.x0, sy = b.y1 - b.y0;
  final den = rx * sy - ry * sx;
  if (den.abs() < 1e-15) return null;
  final t = ((b.x0 - a.x0) * sy - (b.y0 - a.y0) * sx) / den;
  return (a.x0 + t * rx, a.y0 + t * ry);
}

List<(double, double)> _lineCircle(CadSegment s, CadArcCurve c) {
  final dx = s.x1 - s.x0, dy = s.y1 - s.y0;
  final fx = s.x0 - c.cx, fy = s.y0 - c.cy;
  final a = dx * dx + dy * dy;
  if (a == 0) return const [];
  final b = 2 * (fx * dx + fy * dy);
  final cc = fx * fx + fy * fy - c.r * c.r;
  var disc = b * b - 4 * a * cc;
  if (disc < -1e-12 * a) return const [];
  disc = math.max(0, disc);
  final sq = math.sqrt(disc);
  final t1 = (-b - sq) / (2 * a), t2 = (-b + sq) / (2 * a);
  return [
    (s.x0 + t1 * dx, s.y0 + t1 * dy),
    if (sq > 0) (s.x0 + t2 * dx, s.y0 + t2 * dy),
  ];
}

List<(double, double)> _circleCircle(CadArcCurve a, CadArcCurve b) {
  final dx = b.cx - a.cx, dy = b.cy - a.cy;
  final d = math.sqrt(dx * dx + dy * dy);
  if (d == 0 || d > a.r + b.r + 1e-12 || d < (a.r - b.r).abs() - 1e-12) {
    return const [];
  }
  final l = (a.r * a.r - b.r * b.r + d * d) / (2 * d);
  final h = math.sqrt(math.max(0, a.r * a.r - l * l));
  final mx = a.cx + l * dx / d, my = a.cy + l * dy / d;
  return [
    (mx + h * dy / d, my - h * dx / d),
    if (h > 0) (mx - h * dy / d, my + h * dx / d),
  ];
}

// --- explode ---

/// [e] broken into simpler entities: block references into their block's
/// entities (placed, with layer 0 and ByBlock taking the reference's), and
/// polylines, multilines and tolerances into lines and arcs. Null when [e]
/// doesn't explode, as with a referenced drawing (its contents belong to
/// another file).
///
/// An unevenly scaled reference turns its circles and arcs into ellipses.
List<CadEntity>? explodeEntity(CadEntity e, CadDrawing drawing) {
  switch (e) {
    case CadInsert():
      final sx = e.scale.x.abs(), sy = e.scale.y.abs();
      final content = _placeBlock(
        e,
        drawing,
        CadMatrix.identity,
        // Only similarity transforms keep circles as circles.
        stretched: (sx - sy).abs() > 1e-9 * math.max(sx, 1),
        open: {},
      );
      return content == null ? null : [...content, ...e.shownAttributes];
    case CadDimension():
      return e.picture.isEmpty
          ? null
          : [for (final part in e.picture) _inherit(part, e.props)];
    case CadMLine():
      final parts = e.toEntities();
      return parts.isEmpty ? null : parts;
    case CadTolerance():
      final parts = e.toEntities();
      return parts.isEmpty ? null : parts;
    case CadPolyline(:final vertices, is3d: true) when vertices.length >= 2:
      final n = vertices.length;
      CadVec3 at(int i) {
        final v = vertices[i % n];
        return CadVec3(v.x, v.y, v.z);
      }

      return [
        for (var i = 0; i < (e.closed ? n : n - 1); i++)
          CadLine(e.props, start: at(i), end: at(i + 1)),
      ];
    case CadPolyline(:final vertices, :final normal) when vertices.length >= 2:
      final ocs = CadMatrix.ocs(normal);
      return [
        // The curves in the polyline's own plane.
        for (final c in curvesOf(
          CadPolyline(e.props, vertices: vertices, closed: e.closed),
        ))
          switch (c) {
            CadSegment() => CadLine(
              e.props,
              start: ocs.map(CadVec3(c.x0, c.y0, e.elevation)),
              end: ocs.map(CadVec3(c.x1, c.y1, e.elevation)),
            ),
            CadArcCurve() => CadArc(
              e.props,
              center: CadVec3(c.cx, c.cy, e.elevation),
              radius: c.r,
              startAngle: c.start,
              endAngle: _normAngle(c.start + c.sweep),
              normal: normal,
            ),
          },
      ];
    default:
      return null;
  }
}

/// [child] of a block with what it takes from a reference with the
/// properties [from]: the layer in place of 0, and whatever is ByBlock.
CadEntity _inherit(CadEntity child, CadEntityProps from) {
  final p = child.props;
  return withProps(
    child,
    p.copyWith(
      layer: p.layer == '0' ? from.layer : p.layer,
      color: p.color is CadByBlock ? from.color : p.color,
      lineweight: p.lineweight == CadLineweight.byBlock
          ? from.lineweight
          : p.lineweight,
      opacity: p.opacity == CadOpacity.byBlock ? from.opacity : p.opacity,
      linetype: p.linetype.isByBlock ? from.linetype : p.linetype,
    ),
  );
}

/// The content of [e]'s block where [e] shows it, with [outer] applied on
/// top. Null when there is no block, it is a referenced drawing, or it is in
/// [open] (the blocks being placed) and so contains itself.
List<CadEntity>? _placeBlock(
  CadInsert e,
  CadDrawing drawing,
  CadMatrix outer, {
  required bool stretched,
  required Set<CadBlock> open,
}) {
  final block = drawing.block(e.block);
  if (block == null || block.isXref || !open.add(block)) return null;
  CadEntity inherit(CadEntity child) => _inherit(child, e.props);

  final out = <CadEntity>[];
  for (var row = 0; row < math.max(1, e.rows); row++) {
    for (var col = 0; col < math.max(1, e.columns); col++) {
      final m =
          outer *
          CadMatrix.ocs(e.normal) *
          CadMatrix.translation(e.position.x, e.position.y, e.position.z) *
          CadMatrix.rotationZ(e.rotation) *
          CadMatrix.translation(col * e.columnSpacing, row * e.rowSpacing) *
          CadMatrix.scale(e.scale.x, e.scale.y, e.scale.z) *
          CadMatrix.translation(
            -block.basePoint.x,
            -block.basePoint.y,
            -block.basePoint.z,
          );
      for (final original in block.entities) {
        if (original is CadViewport) continue;
        final CadEntity shown;
        if (original is CadAttributeDefinition) {
          // The reference has a value for the others.
          if (!original.constant || original.hidden) continue;
          shown = original.value();
        } else {
          shown = original;
        }
        final child = inherit(shown);
        if (!stretched) {
          out.add(transformEntity(child, m, textUp: true));
          continue;
        }
        final parts = transformAffine(child, m);
        if (parts != null) {
          out.addAll(parts);
          continue;
        }
        // A nested reference that ends up sheared: place its content.
        final nested = child as CadInsert;
        final content = _placeBlock(
          nested,
          drawing,
          m,
          stretched: true,
          open: open,
        );
        if (content == null) {
          // Nothing to place, so keep the reference, unsheared.
          out.add(transformEntity(nested, m, textUp: true));
          continue;
        }
        out.addAll(content);
        for (final a in nested.shownAttributes) {
          out.addAll(transformAffine(inherit(a), m)!);
        }
      }
    }
  }
  open.remove(block);
  return out;
}

// --- trim and extend ---

/// [e] with the piece between its intersections with [edges] that is
/// nearest (px, py) removed (AutoCAD's TRIM). Returns the remaining
/// pieces (empty when nothing is left), or null when [e] can't be trimmed
/// or doesn't cross any edge.
List<CadEntity>? trimEntity(
  CadEntity e,
  Iterable<CadCurve> edges,
  double px,
  double py,
) {
  switch (e) {
    case CadLine(:final start, :final end):
      final s = CadSegment(start.x, start.y, end.x, end.y);
      final ts = <double>[];
      for (final edge in edges) {
        for (final p in intersect(s, edge)) {
          final t = _param(s, p);
          if (t > 1e-9 && t < 1 - 1e-9) ts.add(t);
        }
      }
      if (ts.isEmpty) return null;
      final t = _param(s, (px, py)).clamp(0.0, 1.0);
      var lo = 0.0, hi = 1.0;
      for (final x in ts) {
        if (x < t && x > lo) lo = x;
        if (x > t && x < hi) hi = x;
      }
      CadVec3 at(double u) => start + (end - start) * u;
      return [
        if (lo > 0) CadLine(e.props, start: start, end: at(lo)),
        if (hi < 1) CadLine(e.props, start: at(hi), end: end),
      ];
    case CadCircle(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      final c = CadArcCurve(center.x, center.y, radius, 0, _tau);
      final angles = _cutAngles(c, edges);
      if (angles.length < 2) return null;
      final a = _normAngle(math.atan2(py - center.y, px - center.x));
      // The gap is between the cut angles either side of the pick.
      var before = angles.last - _tau, after = angles.first + _tau;
      for (final x in angles) {
        if (x <= a) before = x;
        if (x > a) {
          after = x;
          break;
        }
      }
      return [
        CadArc(
          e.props,
          center: center,
          radius: radius,
          startAngle: _normAngle(after),
          endAngle: _normAngle(before),
        ),
      ];
    case CadArc(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      final c = curvesOf(e).single as CadArcCurve;
      final rel = [
        for (final x in _cutAngles(c, edges))
          if (_normAngle(x - c.start) > 1e-9 &&
              _normAngle(x - c.start) < c.sweep - 1e-9)
            _normAngle(x - c.start),
      ]..sort();
      if (rel.isEmpty) return null;
      final t = _normAngle(math.atan2(py - center.y, px - center.x) - c.start);
      var lo = 0.0, hi = c.sweep;
      for (final x in rel) {
        if (x < t && x > lo) lo = x;
        if (x > t && x < hi) hi = x;
      }
      CadArc piece(double from, double to) => CadArc(
        e.props,
        center: center,
        radius: radius,
        startAngle: _normAngle(c.start + from),
        endAngle: _normAngle(c.start + to),
      );
      return [if (lo > 0) piece(0, lo), if (hi < c.sweep) piece(hi, c.sweep)];
    case CadPolyline(:final vertices, :final normal)
        when vertices.length >= 2 && (normal.isUnitZ || e.is3d):
      return _trimPolyline(e, edges, (px, py));
    default:
      return null;
  }
}

/// [trimEntity] for a polyline. Positions along it count segments: 2.5 is
/// halfway along the third.
List<CadEntity>? _trimPolyline(
  CadPolyline e,
  Iterable<CadCurve> edges,
  (double, double) pick,
) {
  final curves = curvesOf(e);
  final n = curves.length;
  bool backwards(int i) => !e.is3d && e.vertices[i].bulge < 0;

  final cuts = <double>{};
  for (var i = 0; i < n; i++) {
    final c = curves[i];
    final a = e.vertices[i], b = e.vertices[(i + 1) % e.vertices.length];
    for (final edge in edges) {
      for (final p in intersect(c, edge, boundedA: false)) {
        // A cut at a vertex may miss both its segments by a rounding
        // error, so points that close count as the vertex.
        final near = 1e-9 + 1e-12 * (p.$1.abs() + p.$2.abs());
        if (_distance(p, (a.x, a.y)) <= near) {
          cuts.add(i.toDouble());
        } else if (_distance(p, (b.x, b.y)) <= near) {
          cuts.add(i + 1.0);
        } else {
          final t = _along(c, p, backwards(i));
          if (t > 0 && t < 1) cuts.add(i + t);
        }
      }
    }
  }
  final picked = _nearestOnPolyline(e, curves, pick);

  // The start of a closed polyline is also its end; the ends of an open
  // one cut nothing off.
  if (e.closed) {
    if (cuts.remove(n.toDouble())) cuts.add(0);
    if (cuts.length < 2) return null;
  } else {
    cuts.removeAll([0.0, n.toDouble()]);
    if (cuts.isEmpty) return null;
  }
  double? before, after;
  for (final x in cuts.toList()..sort()) {
    if (x <= picked) before = x;
    if (x > picked) after ??= x;
  }

  CadPolyline piece(double from, double to) =>
      _polylinePiece(e, curves, from, to);
  if (!e.closed) {
    return [
      if (before != null) piece(0, before),
      if (after != null) piece(after, n.toDouble()),
    ];
  }
  final first = cuts.reduce(math.min), last = cuts.reduce(math.max);
  // What is left runs from after the gap, past the start, to before it.
  return [
    if (after == null)
      piece(first, before!)
    else if (before == null)
      piece(after, last)
    else
      piece(after, before + n),
  ];
}

double _distance((double, double) a, (double, double) b) =>
    math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));

/// The position along [e] (whose [curves] these are) nearest [p].
double _nearestOnPolyline(
  CadPolyline e,
  List<CadCurve> curves,
  (double, double) p,
) {
  var at = 0.0, nearest = double.infinity;
  for (var i = 0; i < curves.length; i++) {
    final backwards = !e.is3d && e.vertices[i].bulge < 0;
    final t = _along(curves[i], p, backwards);
    for (final u in [if (t > 0 && t < 1) t, 0.0, 1.0]) {
      final d = _distance(p, _pointAlong(curves[i], u, backwards));
      if (d < nearest) {
        nearest = d;
        at = i + u;
      }
    }
  }
  return at;
}

/// The open polyline from position [from] to [to] of [e].
CadPolyline _polylinePiece(
  CadPolyline e,
  List<CadCurve> curves,
  double from,
  double to,
) => CadPolyline(
  e.props,
  vertices: _polylineBetween(e, curves, from, to),
  is3d: e.is3d,
  elevation: e.elevation,
  constantWidth: e.constantWidth,
  normal: e.normal,
);

/// How far along [c] the point [p] is (0 at the start, 1 at the end), and
/// outside 0..1 when it is off the curve. [backwards] arcs run clockwise.
double _along(CadCurve c, (double, double) p, bool backwards) {
  switch (c) {
    case CadSegment():
      return _param(c, p);
    case CadArcCurve():
      final a = _normAngle(math.atan2(p.$2 - c.cy, p.$1 - c.cx) - c.start);
      final t = a / c.sweep;
      return backwards ? 1 - t : t;
  }
}

/// The point [t] of the way along [c].
(double, double) _pointAlong(CadCurve c, double t, bool backwards) {
  switch (c) {
    case CadSegment():
      return (c.x0 + (c.x1 - c.x0) * t, c.y0 + (c.y1 - c.y0) * t);
    case CadArcCurve():
      final a = c.start + c.sweep * (backwards ? 1 - t : t);
      return (c.cx + c.r * math.cos(a), c.cy + c.r * math.sin(a));
  }
}

/// The vertices of [e] from position [from] to [to], which passes the
/// segment count when it runs on through the start of a closed polyline.
List<CadPolylineVertex> _polylineBetween(
  CadPolyline e,
  List<CadCurve> curves,
  double from,
  double to,
) {
  final n = curves.length;
  final out = <CadPolylineVertex>[];
  for (var i = from.floor(); i < to; i++) {
    final s = i % n;
    final t0 = math.max(0.0, from - i), t1 = math.min(1.0, to - i);
    out.add(_segmentVertex(e, curves, s, t0, to: t1));
    if (i + 1 >= to) out.add(_segmentVertex(e, curves, s, t1));
  }
  return out;
}

/// The vertex [t] of the way along segment [s] of [e], or past its ends.
/// With [to] it starts what the segment becomes from there to [to];
/// without, it only ends one.
CadPolylineVertex _segmentVertex(
  CadPolyline e,
  List<CadCurve> curves,
  int s,
  double t, {
  double? to,
}) {
  final v = e.vertices;
  final a = v[s], b = v[(s + 1) % v.length];
  if (t == 0 && to == 1) return a;
  final (x, y) = t == 0
      ? (a.x, a.y)
      : t == 1
      ? (b.x, b.y)
      : _pointAlong(curves[s], t, a.bulge < 0);
  // A width of 0 stands for the constant width.
  final w0 = a.startWidth > 0 ? a.startWidth : e.constantWidth;
  final w1 = a.endWidth > 0 ? a.endWidth : e.constantWidth;
  double width(double at) => math.max(0, w0 + (w1 - w0) * at);
  return CadPolylineVertex(
    x,
    y,
    z: a.z + (b.z - a.z) * t,
    bulge: to == null ? 0 : math.tan(math.atan(a.bulge) * (to - t)),
    startWidth: to == null ? 0 : width(t),
    endWidth: to == null ? 0 : width(to),
  );
}

/// Sorted angles (0..2π) where [c]'s circle meets [edges].
List<double> _cutAngles(CadArcCurve c, Iterable<CadCurve> edges) {
  final out = <double>[];
  for (final edge in edges) {
    for (final p in intersect(c, edge, boundedA: false)) {
      out.add(_normAngle(math.atan2(p.$2 - c.cy, p.$1 - c.cx)));
    }
  }
  out.sort();
  return out;
}

/// [e] (a line, arc or open polyline) lengthened at the end nearest
/// (px, py) to the first boundary in [edges] it reaches (AutoCAD's
/// EXTEND), or null when nothing is hit. Arcs, and polylines ending in
/// one, carry on round their circle.
CadEntity? extendEntity(
  CadEntity e,
  Iterable<CadCurve> edges,
  double px,
  double py,
) {
  switch (e) {
    case CadLine(:final start, :final end):
      final s = CadSegment(start.x, start.y, end.x, end.y);
      final atEnd = _param(s, (px, py)) >= 0.5;
      final t = _reach(s, edges, atEnd: atEnd);
      if (t == null) return null;
      final q = start + (end - start) * t;
      return atEnd
          ? CadLine(e.props, start: start, end: q)
          : CadLine(e.props, start: q, end: end);
    case CadArc(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      final c = curvesOf(e).single as CadArcCurve;
      final picked = _onSweep(
        math.atan2(py - center.y, px - center.x) - c.start,
        c.sweep,
      );
      final atEnd = picked >= c.sweep / 2;
      final t = _reach(c, edges, atEnd: atEnd);
      if (t == null) return null;
      final angle = _normAngle(c.start + c.sweep * t);
      return CadArc(
        e.props,
        center: center,
        radius: radius,
        startAngle: atEnd ? e.startAngle : angle,
        endAngle: atEnd ? angle : e.endAngle,
      );
    case CadPolyline(:final vertices, :final normal, closed: false)
        when vertices.length >= 2 && (normal.isUnitZ || e.is3d):
      final curves = curvesOf(e);
      final n = curves.length;
      final picked = _nearestOnPolyline(e, curves, (px, py));
      final atEnd =
          _lengthBetween(curves, 0, picked) >=
          _lengthBetween(curves, picked, n.toDouble());
      final s = atEnd ? n - 1 : 0;
      final t = _reach(
        curves[s],
        edges,
        atEnd: atEnd,
        backwards: !e.is3d && vertices[s].bulge < 0,
      );
      if (t == null) return null;
      return CadPolyline(
        e.props,
        vertices: [
          if (atEnd) ...[
            ...vertices.take(n - 1),
            _segmentVertex(e, curves, s, 0, to: t),
            _segmentVertex(e, curves, s, t),
          ] else ...[
            _segmentVertex(e, curves, s, t, to: 1),
            ...vertices.skip(1),
          ],
        ],
        is3d: e.is3d,
        elevation: e.elevation,
        constantWidth: e.constantWidth,
        normal: normal,
      );
    default:
      return null;
  }
}

/// Where [c], carried on past its end (or its start), first meets one of
/// [edges]: more than 1 (or less than 0). Null when nothing is in the way.
double? _reach(
  CadCurve c,
  Iterable<CadCurve> edges, {
  required bool atEnd,
  bool backwards = false,
}) {
  double? best;
  for (final edge in edges) {
    for (final p in intersect(c, edge, boundedA: false)) {
      final t = _alongPast(c, p, backwards, atEnd: atEnd);
      final past = atEnd ? t - 1 : -t;
      // An arc that gets back to its own other end has gone all the way.
      if (past <= 1e-9 || past >= _room(c) - 1e-9) continue;
      if (best == null || past < (atEnd ? best - 1 : -best)) best = t;
    }
  }
  return best;
}

/// How far [c] can go on past an end before it runs into its other one,
/// as a multiple of its length.
double _room(CadCurve c) => switch (c) {
  CadSegment() => double.infinity,
  CadArcCurve(:final sweep) => _tau / sweep - 1,
};

/// [_along], with a point off an arc counted as past its end, or as before
/// its start, as [atEnd] says.
double _alongPast(
  CadCurve c,
  (double, double) p,
  bool backwards, {
  required bool atEnd,
}) {
  final t = _along(c, p, backwards);
  if (c is CadSegment) return t;
  if (atEnd) return t < 0 ? t + 1 + _room(c) : t;
  return t > 1 ? t - 1 - _room(c) : t;
}

// --- lengthen, divide and measure ---

/// A way along an entity: its [length], whether it ends where it starts,
/// and the point a distance from the start.
typedef CadPath = ({double length, bool closed, CadVec3 Function(double) at});

/// Distances along a curve given by a parameter, from chords short enough
/// to be off by less than a millionth.
class _ChordTable {
  _ChordTable(this._eval, this._from, double to, [int steps = 2880])
    : _step = (to - _from) / steps {
    var last = _eval(_from);
    for (var i = 1; i <= steps; i++) {
      final p = _eval(_from + _step * i);
      _sums.add(_sums.last + (p - last).length);
      last = p;
    }
  }

  final CadVec3 Function(double) _eval;
  final double _from, _step;
  final _sums = [0.0];

  double get length => _sums.last;

  /// The parameter [distance] from the start.
  double at(double distance) {
    var lo = 0, hi = _sums.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) ~/ 2;
      _sums[mid] <= distance ? lo = mid : hi = mid;
    }
    final part = _sums[hi] - _sums[lo];
    final t = part == 0 ? 0.0 : (distance - _sums[lo]) / part;
    return _from + _step * (lo + t.clamp(0.0, 1.0));
  }
}

CadVec3 Function(double) _ellipseEval(CadEllipse e) {
  final minor = e.normal.cross(e.majorAxis) * e.ratio;
  return (t) => e.center + e.majorAxis * math.cos(t) + minor * math.sin(t);
}

CadPath? _pathThrough(List<CadVec3> points, {bool closed = false}) {
  final pts = [...points, if (closed && points.first != points.last) points[0]];
  if (pts.length < 2) return null;
  final table = _ChordTable(
    (t) {
      final i = t.floor().clamp(0, pts.length - 2);
      return pts[i] + (pts[i + 1] - pts[i]) * (t - i);
    },
    0,
    pts.length - 1.0,
    pts.length - 1,
  );
  return (
    length: table.length,
    closed: pts.first == pts.last,
    at: (d) => table._eval(table.at(d)),
  );
}

/// The way along [e], or null for an entity that has none.
CadPath? pathOf(CadEntity e) {
  final path = switch (e) {
    CadLine(:final start, :final end) => (
      length: (end - start).length,
      closed: false,
      at: (double d) => start + (end - start) * (d / (end - start).length),
    ),
    CadCircle() || CadArc() when curvesOf(e).isNotEmpty => () {
      final c = curvesOf(e).single as CadArcCurve;
      final z = e is CadArc ? e.center.z : (e as CadCircle).center.z;
      return (
        length: c.r * c.sweep,
        closed: e is CadCircle,
        at: (double d) {
          final (x, y) = _pointAlong(c, d / (c.r * c.sweep), false);
          return CadVec3(x, y, z);
        },
      );
    }(),
    CadEllipse() when e.ratio > 0 => () {
      final sweep = _sweep(e.startParam, e.endParam);
      final eval = _ellipseEval(e);
      final table = _ChordTable(eval, e.startParam, e.startParam + sweep);
      return (
        length: table.length,
        closed: sweep > _tau - 1e-9,
        at: (double d) => eval(table.at(d)),
      );
    }(),
    CadPolyline(:final vertices) when vertices.length < 2 => null,
    CadPolyline(is3d: true, :final vertices) => _pathThrough([
      for (final v in vertices) CadVec3(v.x, v.y, v.z),
    ], closed: e.closed),
    CadPolyline(:final vertices) when e.normal.isUnitZ => () {
      final curves = curvesOf(e);
      final sums = [0.0];
      for (var i = 0; i < curves.length; i++) {
        sums.add(sums.last + _lengthBetween([curves[i]], 0, 1));
      }
      return (
        length: sums.last,
        closed: e.closed,
        at: (double d) {
          final (i, t) = _segmentAtDistance(sums, d);
          final (x, y) = _pointAlong(curves[i], t, vertices[i].bulge < 0);
          return CadVec3(x, y, e.elevation);
        },
      );
    }(),
    CadSpline() => _pathThrough(splinePoints(e), closed: e.closed),
    _ => null,
  };
  return path == null || path.length <= 0 ? null : path;
}

/// The segment [d] along falls in and how far along that it is, given the
/// distances [sums] at which segments start and end.
(int, double) _segmentAtDistance(List<double> sums, double d) {
  var i = 0;
  while (i < sums.length - 2 && d >= sums[i + 1]) {
    i++;
  }
  final part = sums[i + 1] - sums[i];
  return (i, part == 0 ? 0 : ((d - sums[i]) / part).clamp(0.0, 1.0));
}

/// A place along an entity, and the direction the entity runs in there in
/// plan, in radians.
typedef CadMark = ({CadVec3 at, double angle});

CadMark _markAt(CadPath path, double d, {bool backwards = false}) {
  final h = path.length * 1e-5;
  double within(double x) =>
      path.closed ? x % path.length : x.clamp(0.0, path.length);
  final run = path.at(within(d + h)) - path.at(within(d - h));
  final way = backwards ? run * -1 : run;
  return (at: path.at(d), angle: math.atan2(way.y, way.x));
}

/// The places that divide [e] into [parts] of equal length (AutoCAD's
/// DIVIDE), or null when it has no length. The start of a closed entity
/// is one of them; the ends of an open one are not.
List<CadMark>? divideEntity(CadEntity e, int parts) {
  final path = pathOf(e);
  if (path == null || parts < 2) return null;
  return [
    for (var i = path.closed ? 0 : 1; i < parts; i++)
      _markAt(path, path.length * i / parts),
  ];
}

/// Places every [step] along [e] from the end nearest [pick] (AutoCAD's
/// MEASURE), or from the start when it is closed, with the direction away
/// from there. Null when it has no length.
List<CadMark>? measureEntity(CadEntity e, double step, (double, double) pick) {
  final path = pathOf(e);
  if (path == null || step <= 0) return null;
  final fromEnd = !path.closed && _nearerEnd(path, pick);
  // One that lands on the end marks nothing there; on a closed entity it
  // marks the start.
  final slack = path.length * 1e-9 * (path.closed ? 1 : -1);
  return [
    for (var i = 1; i * step <= path.length + slack; i++)
      _markAt(
        path,
        fromEnd ? path.length - i * step : i * step,
        backwards: fromEnd,
      ),
  ];
}

/// Whether [pick] is nearer the end of [path] than its start, going along
/// it.
bool _nearerEnd(CadPath path, (double, double) pick) {
  var best = double.infinity, at = 0.0;
  const steps = 512;
  for (var i = 0; i <= steps; i++) {
    final d = path.length * i / steps, p = path.at(d);
    final away = _distance((p.x, p.y), pick);
    if (away < best) (best, at) = (away, d);
  }
  return at >= path.length / 2;
}

/// The length [lengthenEntity] works from: null for a closed entity and
/// one it doesn't work on.
double? lengthToChange(CadEntity e) => switch (e) {
  CadLine() || CadArc() || CadEllipse() || CadPolyline(is3d: false) => () {
    final path = pathOf(e);
    return path == null || path.closed ? null : path.length;
  }(),
  _ => null,
};

/// [e] (a line, arc, elliptical arc or open polyline) made [length] long
/// by moving the end nearest [pick] along it (AutoCAD's LENGTHEN). Arcs
/// carry on round their circle, and polylines as their last segment does.
/// Null when [e] can't be that long.
CadEntity? lengthenEntity(CadEntity e, (double, double) pick, double length) {
  final now = lengthToChange(e);
  if (now == null || length <= now * 1e-9) return null;
  final atEnd = _nearerEnd(pathOf(e)!, pick);
  switch (e) {
    case CadLine(:final start, :final end):
      final along = (end - start) * (length / now);
      return CadLine(
        e.props,
        start: atEnd ? start : end - along,
        end: atEnd ? start + along : end,
      );
    case CadArc(:final center, :final radius):
      final sweep = length / radius;
      if (sweep >= _tau - 1e-9) return null;
      return CadArc(
        e.props,
        center: center,
        radius: radius,
        startAngle: atEnd ? e.startAngle : _normAngle(e.endAngle - sweep),
        endAngle: atEnd ? _normAngle(e.startAngle + sweep) : e.endAngle,
      );
    case CadEllipse():
      final from = e.startParam;
      final to = from + _sweep(from, e.endParam);
      final eval = _ellipseEval(e);
      final table = atEnd
          ? _ChordTable(eval, from, from + _tau)
          : _ChordTable(eval, to, to - _tau);
      if (length >= table.length * (1 - 1e-9)) return null;
      final moved = table.at(length);
      return CadEllipse(
        e.props,
        center: e.center,
        majorAxis: e.majorAxis,
        ratio: e.ratio,
        startParam: atEnd ? from : moved,
        endParam: atEnd ? moved : to,
        normal: e.normal,
      );
    case CadPolyline(:final vertices):
      final curves = curvesOf(e);
      final n = curves.length;
      final sums = [0.0];
      for (var i = 0; i < n; i++) {
        sums.add(sums.last + _lengthBetween([curves[i]], 0, 1));
      }
      if (length <= now) {
        final (i, t) = _segmentAtDistance(sums, atEnd ? length : now - length);
        return atEnd
            ? _polylinePiece(e, curves, 0, i + t)
            : _polylinePiece(e, curves, i + t, n.toDouble());
      }
      final s = atEnd ? n - 1 : 0;
      final part = sums[s + 1] - sums[s];
      final more = (length - now) / part;
      if (part == 0 || more >= _room(curves[s]) - 1e-9) return null;
      return CadPolyline(
        e.props,
        vertices: [
          if (atEnd) ...[
            ...vertices.take(n - 1),
            _segmentVertex(e, curves, s, 0, to: 1 + more),
            _segmentVertex(e, curves, s, 1 + more),
          ] else ...[
            _segmentVertex(e, curves, s, -more, to: 1),
            ...vertices.skip(1),
          ],
        ],
        elevation: e.elevation,
        constantWidth: e.constantWidth,
        normal: e.normal,
      );
    default:
      return null;
  }
}

/// The length that brings the end of [e] nearest [pick] beside [to], for
/// [lengthenEntity]. Null when that leaves nothing of it.
double? lengthReaching(
  CadEntity e,
  (double, double) pick,
  (double, double) to,
) {
  final now = lengthToChange(e);
  if (now == null) return null;
  final atEnd = _nearerEnd(pathOf(e)!, pick);
  if (e is CadEllipse) {
    // Where the line from the centre meets the ellipse.
    final axis = e.majorAxis;
    final minor = e.normal.cross(axis) * e.ratio;
    final d = CadVec3(to.$1 - e.center.x, to.$2 - e.center.y);
    final t = math.atan2(
      d.dot(minor) / minor.dot(minor),
      d.dot(axis) / axis.dot(axis),
    );
    final sweep = atEnd
        ? _normAngle(t - e.startParam)
        : _normAngle(e.endParam - t);
    final from = atEnd ? e.startParam : e.endParam;
    final table = _ChordTable(
      _ellipseEval(e),
      from,
      from + (atEnd ? sweep : -sweep),
    );
    return table.length > 0 ? table.length : null;
  }
  final curves = curvesOf(e);
  final i = atEnd ? curves.length - 1 : 0;
  final c = curves[i];
  final part = e is CadLine ? now : _lengthBetween([c], 0, 1);
  final backwards = e is CadPolyline && e.vertices[i].bulge < 0;
  var t = _along(c, to, backwards);
  if (!atEnd) t = 1 - t;
  // Going back past the start of an arc is going on past its end.
  if (c is CadArcCurve && t < 0) t += _tau / c.sweep;
  final length = now + (t - 1) * part;
  return t > 1e-9 ? length : null;
}

/// The move that takes the points [from] to the points [to], one, two or
/// three pairs (AutoCAD's ALIGN, seen from above): the first pair moves,
/// the second turns, and with [scale] also scales. A third that would have
/// to turn things over mirrors them. Null when a pair gives no direction.
CadMatrix? alignment(
  List<(double, double)> from,
  List<(double, double)> to, {
  bool scale = false,
}) {
  final (fx, fy) = from.first;
  final (tx, ty) = to.first;
  final move = CadTransforms.move(tx - fx, ty - fy);
  if (from.length < 2) return move;
  final a = (from[1].$1 - fx, from[1].$2 - fy);
  final b = (to[1].$1 - tx, to[1].$2 - ty);
  final la = _distance(a, (0, 0)), lb = _distance(b, (0, 0));
  if (la == 0 || lb == 0) return null;
  var m =
      CadTransforms.rotate(
        tx,
        ty,
        math.atan2(b.$2, b.$1) - math.atan2(a.$2, a.$1),
      ) *
      move;
  if (scale) m = CadTransforms.scale(tx, ty, lb / la) * m;
  if (from.length > 2) {
    double side((double, double) u, (double, double) p, (double, double) o) =>
        u.$1 * (p.$2 - o.$2) - u.$2 * (p.$1 - o.$1);
    if (side(a, from[2], from[0]) * side(b, to[2], to[0]) < 0) {
      m = CadTransforms.mirror(tx, ty, to[1].$1, to[1].$2) * m;
    }
  }
  return m;
}

/// [alignment] of points in space. Pairs that are level on both sides stay
/// level; otherwise two pairs turn the shortest way, and three put the
/// plane of the first three points onto that of the others.
CadMatrix? alignmentInSpace(
  List<CadVec3> from,
  List<CadVec3> to, {
  bool scale = false,
}) {
  final f = from.first, t = to.first;
  CadMatrix at(CadVec3 p) => CadMatrix.translation(p.x, p.y, p.z);
  if (from.every((p) => p.z == f.z) && to.every((p) => p.z == t.z)) {
    final m = alignment(
      [for (final p in from) (p.x, p.y)],
      [for (final p in to) (p.x, p.y)],
      scale: scale,
    );
    return m == null
        ? null
        : at(CadVec3(0, 0, t.z)) * m * at(CadVec3(0, 0, -f.z));
  }
  final move = at(t - f);
  if (from.length < 2) return move;
  final a = from[1] - f, b = to[1] - t;
  if (a.length == 0 || b.length == 0) return null;
  final u = a.normalized(), v = b.normalized();
  final cross = u.cross(v);
  CadMatrix turn(CadVec3 axis, double angle) =>
      CadTransforms.turn(t, axis, angle);
  final angle = math.atan2(cross.length, u.dot(v));
  var m = cross.length > 1e-12
      ? turn(cross, angle)
      : u.dot(v) > 0
      ? CadMatrix.identity
      // Back to front: any axis across it does, the upright one first.
      : turn(
          u
              .cross(u.z.abs() < 0.9 ? CadVec3.unitZ : const CadVec3(1, 0))
              .cross(u),
          math.pi,
        );
  if (from.length > 2) {
    CadVec3 square(CadVec3 p) => p - v * p.dot(v);
    final p = square(m.mapVector(from[2] - f)), q = square(to[2] - t);
    if (p.length > 0 && q.length > 0) {
      m = turn(v, math.atan2(p.cross(q).dot(v), p.dot(q))) * m;
    }
  }
  m = m * move;
  return scale ? CadTransforms.resize(t, b.length / a.length) * m : m;
}

// --- break ---

/// Whether [breakEntity] works on [e].
bool canBreak(CadEntity e) =>
    curvesOf(e).isNotEmpty ||
    e is CadEllipse &&
        e.normal.isUnitZ &&
        e.ratio > 0 &&
        e.majorAxis.length > 0;

/// [e] with the part between the points of it nearest [p1] and [p2]
/// removed (AutoCAD's BREAK). The same point twice splits it without a
/// gap. Returns the remaining pieces, or null when [e] can't be broken
/// there.
///
/// Circles and ellipses lose the part counter-clockwise from [p1] to
/// [p2]. A closed polyline loses the shorter way round, since the
/// direction it was drawn in doesn't show; broken at one point it opens
/// there.
List<CadEntity>? breakEntity(
  CadEntity e,
  (double, double) p1,
  (double, double) p2,
) {
  const eps = 1e-9;
  switch (e) {
    case CadLine(:final start, :final end):
      final s = CadSegment(start.x, start.y, end.x, end.y);
      CadVec3 at(double t) => start + (end - start) * t;
      return _breakOpen(
        1,
        _param(s, p1).clamp(0.0, 1.0),
        _param(s, p2).clamp(0.0, 1.0),
        (from, to) => CadLine(
          e.props,
          start: from == 0 ? start : at(from),
          end: to == 1 ? end : at(to),
        ),
      );
    case CadCircle(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      double angle((double, double) p) =>
          _normAngle(math.atan2(p.$2 - center.y, p.$1 - center.x));
      final a1 = angle(p1), a2 = angle(p2);
      final gap = _normAngle(a2 - a1);
      if (gap < eps || gap > _tau - eps) return null;
      return [
        CadArc(
          e.props,
          center: center,
          radius: radius,
          startAngle: a2,
          endAngle: a1,
        ),
      ];
    case CadArc(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      final sweep = _sweep(e.startAngle, e.endAngle);
      double along((double, double) p) => _onSweep(
        math.atan2(p.$2 - center.y, p.$1 - center.x) - e.startAngle,
        sweep,
      );
      return _breakOpen(
        sweep,
        along(p1),
        along(p2),
        (from, to) => CadArc(
          e.props,
          center: center,
          radius: radius,
          startAngle: from == 0
              ? e.startAngle
              : _normAngle(e.startAngle + from),
          endAngle: to == sweep ? e.endAngle : _normAngle(e.startAngle + to),
        ),
      );
    case CadEllipse(:final center, :final majorAxis, :final ratio)
        when canBreak(e):
      final major = majorAxis.length;
      final ux = majorAxis.x / major, uy = majorAxis.y / major;
      double param((double, double) p) {
        final dx = p.$1 - center.x, dy = p.$2 - center.y;
        return math.atan2((dy * ux - dx * uy) / ratio, dx * ux + dy * uy);
      }

      CadEllipse piece(double from, double to) => CadEllipse(
        e.props,
        center: center,
        majorAxis: majorAxis,
        ratio: ratio,
        startParam: from,
        endParam: to,
      );
      final sweep = _sweep(e.startParam, e.endParam);
      if (sweep > _tau - eps) {
        final a1 = _normAngle(param(p1)), a2 = _normAngle(param(p2));
        final gap = _normAngle(a2 - a1);
        if (gap < eps || gap > _tau - eps) return null;
        return [piece(a2, a1 > a2 ? a1 : a1 + _tau)];
      }
      return _breakOpen(
        sweep,
        _onSweep(param(p1) - e.startParam, sweep),
        _onSweep(param(p2) - e.startParam, sweep),
        (from, to) => piece(e.startParam + from, e.startParam + to),
      );
    case CadPolyline(:final vertices, :final normal)
        when vertices.length >= 2 && (normal.isUnitZ || e.is3d):
      final curves = curvesOf(e);
      final n = curves.length.toDouble();
      final a = _nearestOnPolyline(e, curves, p1);
      final b = _nearestOnPolyline(e, curves, p2);
      CadPolyline piece(double from, double to) =>
          _polylinePiece(e, curves, from, to);
      if (!e.closed) return _breakOpen(n, a, b, piece);
      // The start of a closed polyline is also its end.
      final lo = math.min(a % n, b % n), hi = math.max(a % n, b % n);
      if (hi - lo < eps || hi - lo > n - eps) return [piece(lo, lo + n)];
      final inside = _lengthBetween(curves, lo, hi);
      return inside <= _lengthBetween(curves, 0, n) - inside
          ? [piece(hi, lo + n)]
          : [piece(lo, hi)];
    default:
      return null;
  }
}

/// What is left of an open curve [length] long, in whatever unit its
/// positions use, without the part between [a] and [b]. Null when that is
/// all of it or none.
List<CadEntity>? _breakOpen(
  double length,
  double a,
  double b,
  CadEntity Function(double from, double to) piece,
) {
  final eps = 1e-9 * length;
  final lo = math.min(a, b), hi = math.max(a, b);
  final before = lo > eps, after = hi < length - eps;
  if (!before && !after) return null;
  // Both points on the same end.
  if (hi - lo <= eps && !(before && after)) return null;
  return [if (before) piece(0, lo), if (after) piece(hi, length)];
}

/// [a] as a position on an arc of [sweep] radians, moved to the nearer
/// end when it is off the arc.
double _onSweep(double a, double sweep) {
  final t = _normAngle(a);
  if (t <= sweep) return t;
  return t - sweep < _tau - t ? sweep : 0;
}

/// Length of [curves] between two positions along them.
double _lengthBetween(List<CadCurve> curves, double from, double to) {
  var sum = 0.0;
  for (var i = 0; i < curves.length; i++) {
    final part = math.min(to, i + 1.0) - math.max(from, i.toDouble());
    if (part <= 0) continue;
    sum +=
        part *
        switch (curves[i]) {
          final CadSegment s => _distance((s.x0, s.y0), (s.x1, s.y1)),
          final CadArcCurve c => c.r * c.sweep,
        };
  }
  return sum;
}

// --- fillet and chamfer ---

/// Where two lines cross, with the direction from there along the side
/// of each that its pick point is on, and the end of each on that side.
/// Null when the lines are parallel.
({
  (double, double) at,
  (double, double) alongA,
  (double, double) alongB,
  CadVec3 farA,
  CadVec3 farB,
})?
_cornerOf(
  CadLine a,
  (double, double) pickA,
  CadLine b,
  (double, double) pickB,
) {
  final sa = CadSegment(a.start.x, a.start.y, a.end.x, a.end.y);
  final sb = CadSegment(b.start.x, b.start.y, b.end.x, b.end.y);
  final x = _lineLine(sa, sb);
  if (x == null) return null;
  // Direction from the corner along each kept side.
  (double, double) away(CadSegment s, (double, double) pick) {
    final tPick = _param(s, pick), tX = _param(s, x);
    final dx = s.x1 - s.x0, dy = s.y1 - s.y0;
    final l = math.sqrt(dx * dx + dy * dy);
    final sign = tPick >= tX ? 1.0 : -1.0;
    return (dx / l * sign, dy / l * sign);
  }

  final ua = away(sa, pickA), ub = away(sb, pickB);
  // The far end of each line stays.
  CadVec3 far(CadLine l, (double, double) u) {
    final ds = (l.start.x - x.$1) * u.$1 + (l.start.y - x.$2) * u.$2;
    final de = (l.end.x - x.$1) * u.$1 + (l.end.y - x.$2) * u.$2;
    return ds >= de ? l.start : l.end;
  }

  return (at: x, alongA: ua, alongB: ub, farA: far(a, ua), farB: far(b, ub));
}

/// Joins two lines with a straight edge that starts [distanceA] from
/// their corner along [a] and ends [distanceB] along [b] (or a sharp
/// corner when both are 0), keeping the side of each line its pick point
/// is on (AutoCAD's CHAMFER). Returns the new first line, second line and
/// edge (null for a corner), or null when the lines are parallel or too
/// short.
(CadLine, CadLine, CadLine?)? chamferLines(
  CadLine a,
  (double, double) pickA,
  CadLine b,
  (double, double) pickB,
  double distanceA,
  double distanceB,
) {
  final corner = _cornerOf(a, pickA, b, pickB);
  if (corner == null) return null;
  final (:at, :alongA, :alongB, :farA, :farB) = corner;
  final sharp = distanceA <= 0 && distanceB <= 0;
  // The point [d] from the corner, or null when none of the line is left.
  CadVec3? cut(CadVec3 far, (double, double) u, double d) {
    final length = (far.x - at.$1) * u.$1 + (far.y - at.$2) * u.$2;
    if (length - d <= 1e-9) return null;
    return CadVec3(at.$1 + u.$1 * d, at.$2 + u.$2 * d, far.z);
  }

  final ca = cut(farA, alongA, math.max(0, distanceA));
  final cb = cut(farB, alongB, math.max(0, distanceB));
  if (ca == null || cb == null) return null;
  return (
    CadLine(a.props, start: farA, end: ca),
    CadLine(b.props, start: cb, end: farB),
    sharp ? null : CadLine(a.props, start: ca, end: cb),
  );
}

/// Joins two lines with an arc of [radius] (or a sharp corner when 0),
/// keeping the side of each line its pick point is on (AutoCAD's
/// FILLET). Returns the new first line, second line and arc (null for a
/// corner), or null when the lines are parallel or too short.
(CadLine, CadLine, CadArc?)? filletLines(
  CadLine a,
  (double, double) pickA,
  CadLine b,
  (double, double) pickB,
  double radius,
) {
  final found = _cornerOf(a, pickA, b, pickB);
  if (found == null) return null;
  final (at: x, alongA: ua, alongB: ub, farA: fa, farB: fb) = found;
  if (radius <= 0) {
    final corner = CadVec3(x.$1, x.$2, fa.z);
    return (
      CadLine(a.props, start: fa, end: corner),
      CadLine(b.props, start: corner, end: fb),
      null,
    );
  }
  final cosT = (ua.$1 * ub.$1 + ua.$2 * ub.$2).clamp(-1.0, 1.0);
  final theta = math.acos(cosT); // angle between the kept sides
  if (theta < 1e-9 || theta > math.pi - 1e-9) return null;
  final t = radius / math.tan(theta / 2); // corner to tangent points
  final lenA = (fa.x - x.$1) * ua.$1 + (fa.y - x.$2) * ua.$2;
  final lenB = (fb.x - x.$1) * ub.$1 + (fb.y - x.$2) * ub.$2;
  if (t > lenA + 1e-9 || t > lenB + 1e-9) return null;
  final ta = (x.$1 + ua.$1 * t, x.$2 + ua.$2 * t);
  final tb = (x.$1 + ub.$1 * t, x.$2 + ub.$2 * t);
  // Centre along the bisector.
  final bx = ua.$1 + ub.$1, by = ua.$2 + ub.$2;
  final bl = math.sqrt(bx * bx + by * by);
  final d = radius / math.sin(theta / 2);
  final cx = x.$1 + bx / bl * d, cy = x.$2 + by / bl * d;
  final a0 = math.atan2(ta.$2 - cy, ta.$1 - cx);
  final a1 = math.atan2(tb.$2 - cy, tb.$1 - cx);
  // The fillet is the short way round.
  final ccw = _sweep(a0, a1) <= math.pi;
  return (
    CadLine(a.props, start: fa, end: CadVec3(ta.$1, ta.$2, fa.z)),
    CadLine(b.props, start: CadVec3(tb.$1, tb.$2, fb.z), end: fb),
    CadArc(
      a.props,
      center: CadVec3(cx, cy, fa.z),
      radius: radius,
      startAngle: _normAngle(ccw ? a0 : a1),
      endAngle: _normAngle(ccw ? a1 : a0),
    ),
  );
}

/// A polyline with corners cut off: how many were, and how many were left
/// because the segments at them are too short (or the cut is nothing).
typedef CadCutCorners = ({CadPolyline polyline, int cut, int left});

/// Rounds every corner between straight segments of [e] with [radius]
/// (the Polyline option of AutoCAD's FILLET). Null when it has none.
CadCutCorners? filletPolyline(CadPolyline e, double radius) =>
    _cutCorners(e, (i, turn) {
      final d = radius * math.tan(turn.abs() / 2);
      return (d, d, math.tan(turn / 4));
    });

/// Cuts every corner between straight segments of [e] with an edge from
/// [before] ahead of the corner to [after] past it (the Polyline option of
/// AutoCAD's CHAMFER). Null when it has none.
CadCutCorners? chamferPolyline(CadPolyline e, double before, double after) =>
    _cutCorners(e, (i, turn) => (before, after, 0));

/// Cuts the corner between the straight segments of [e] nearest [pickA]
/// and [pickB], [distanceA] from it on the first and [distanceB] on the
/// second. Null when they don't meet or are too short.
CadPolyline? chamferPolylineCorner(
  CadPolyline e,
  (double, double) pickA,
  (double, double) pickB,
  double distanceA,
  double distanceB,
) {
  final curves = curvesOf(e);
  final n = curves.length;
  if (n < 2) return null;
  final i = _segmentAt(e, curves, pickA), j = _segmentAt(e, curves, pickB);
  final bool aFirst;
  if (j == i + 1 || (e.closed && i == n - 1 && j == 0)) {
    aFirst = true;
  } else if (i == j + 1 || (e.closed && j == n - 1 && i == 0)) {
    aFirst = false;
  } else {
    return null;
  }
  final made = _cutCorners(
    e,
    (corner, _) => corner != (aFirst ? j : i)
        ? null
        : aFirst
        ? (distanceA, distanceB, 0)
        : (distanceB, distanceA, 0),
  );
  return made == null || made.cut == 0 ? null : made.polyline;
}

/// Cuts the corners of [e] between straight segments. [shape] gives, for
/// the vertex and the angle the polyline turns there, how far before and
/// after it the cut goes and the bulge between; null leaves the corner.
CadCutCorners? _cutCorners(
  CadPolyline e,
  (double, double, double)? Function(int vertex, double turn) shape,
) {
  if (e.is3d) return null;
  final v = e.vertices, curves = curvesOf(e);
  final n = curves.length;
  final lengths = [
    for (final c in curves)
      c is CadSegment ? _distance((c.x0, c.y0), (c.x1, c.y1)) : 0.0,
  ];
  // How much of each segment is left, and what is cut off its ends.
  final room = [...lengths];
  final cuts = <int, (double, double, double)>{};
  var left = 0;
  for (var i = e.closed ? 0 : 1; i < n; i++) {
    final before = (i - 1 + n) % n;
    final a = curves[before], b = curves[i];
    if (a is! CadSegment || b is! CadSegment || before == i) continue;
    if (lengths[before] == 0 || lengths[i] == 0) continue;
    final ax = a.x1 - a.x0, ay = a.y1 - a.y0;
    final bx = b.x1 - b.x0, by = b.y1 - b.y0;
    final turn = math.atan2(ax * by - ay * bx, ax * bx + ay * by);
    if (turn.abs() < 1e-9) continue;
    final cut = shape(i, turn);
    if (cut == null) continue;
    // One that doubles back has no corner to cut.
    if (cut.$1 + cut.$2 <= 0 ||
        math.pi - turn.abs() < 1e-9 ||
        cut.$1 > room[before] + 1e-9 ||
        cut.$2 > room[i] + 1e-9) {
      left++;
      continue;
    }
    room[before] -= cut.$1;
    room[i] -= cut.$2;
    cuts[i] = cut;
  }
  if (cuts.isEmpty && left == 0) return null;

  final vertices = <CadPolylineVertex>[];
  for (var i = 0; i < n; i++) {
    final cut = cuts[i], next = cuts[(i + 1) % n];
    var from = 0.0;
    if (cut != null) {
      final before = (i - 1 + n) % n;
      from = cut.$2 / lengths[i];
      final a = _segmentVertex(
        e,
        curves,
        before,
        1 - cut.$1 / lengths[before],
        to: 1,
      );
      final b = _segmentVertex(e, curves, i, from, to: 1);
      vertices.add(
        CadPolylineVertex(
          a.x,
          a.y,
          bulge: cut.$3,
          startWidth: a.startWidth,
          endWidth: b.startWidth,
        ),
      );
    }
    final to = next == null || lengths[i] == 0 ? 1.0 : 1 - next.$1 / lengths[i];
    if (lengths[i] == 0) {
      vertices.add(v[i]);
    } else {
      vertices.addAll(_part(e, curves, i, from, to));
    }
  }
  if (!e.closed) vertices.add(v.last);
  return (
    polyline: CadPolyline(
      e.props,
      vertices: vertices,
      closed: e.closed,
      elevation: e.elevation,
      constantWidth: e.constantWidth,
    ),
    cut: cuts.length,
    left: left,
  );
}

/// Whether [filletEntities] works on [e].
bool canFillet(CadEntity e) =>
    curvesOf(e).isNotEmpty && !(e is CadPolyline && e.is3d);

/// What a fillet changes: entities to replace, to remove and to add.
typedef CadFillet = ({
  Map<CadEntity, CadEntity> replace,
  List<CadEntity> remove,
  List<CadEntity> add,
});

/// Joins [a] and [b] with an arc of [radius] that is tangent to both (or a
/// sharp corner when 0), choosing among the places it fits by the pick
/// points (AutoCAD's FILLET). Null when it fits nowhere.
///
/// Lines and arcs are trimmed or extended to the arc; circles stay whole.
/// An open polyline picked on its first or last segment is joined with the
/// other object into one polyline. The same polyline twice rounds the
/// corner between the two segments picked, in place of a segment between
/// them if there is one; the first and last segments of an open one close
/// it.
CadFillet? filletEntities(
  CadEntity a,
  (double, double) pickA,
  CadEntity b,
  (double, double) pickB,
  double radius,
) {
  if (!canFillet(a) || !canFillet(b)) return null;
  if (a is CadLine && b is CadLine && !identical(a, b)) {
    final r = filletLines(a, pickA, b, pickB, radius);
    if (r == null) return null;
    return (replace: {a: r.$1, b: r.$2}, remove: const [], add: [?r.$3]);
  }
  if (identical(a, b)) {
    if (a is! CadPolyline) return null;
    final made = _filletWithin(a, pickA, pickB, radius);
    return made == null
        ? null
        : (replace: {a: made}, remove: const [], add: const []);
  }

  final sideA = _FilletSide(a, pickA), sideB = _FilletSide(b, pickB);
  final merges = sideA.polyline != null || sideB.polyline != null;
  final round = a is CadCircle || b is CadCircle;
  for (final f in _fillets(
    sideA.curve,
    pickA,
    sideB.curve,
    pickB,
    radius,
    orNothing: merges && !round,
  )) {
    if (!sideA.canCut(f.a) || !sideB.canCut(f.b)) continue;
    final arc = f.arc;
    if (!merges || round) {
      return (
        replace: {
          if (a is! CadCircle) a: sideA.trimmed(f.a),
          if (b is! CadCircle) b: sideB.trimmed(f.b),
        },
        remove: const [],
        add: [
          if (arc != null)
            CadArc(
              a.props,
              center: CadVec3(arc.cx, arc.cy, sideA.elevation),
              radius: arc.r,
              startAngle: arc.start,
              endAngle: _normAngle(arc.start + arc.sweep),
            ),
        ],
      );
    }
    // A polyline has a single elevation.
    if ((sideA.elevation - sideB.elevation).abs() > 1e-9) return null;
    final (host, guest) = a is CadPolyline ? (a, b) : (b as CadPolyline, a);
    final runA = sideA.run(f.a), runB = _reversedVertices(sideB.run(f.b));
    return (
      replace: {
        host: CadPolyline(
          host.props,
          vertices: [
            ...runA.take(runA.length - 1),
            if (f.turn != 0) _filletVertex(runA.last, f.turn),
            ...runB,
          ],
          elevation: host.elevation,
          constantWidth: host.constantWidth,
        ),
      },
      remove: [guest],
      add: const [],
    );
  }
  return null;
}

/// Where a fillet cuts a curve, and whether the part from the curve's
/// start (counter-clockwise for arcs) to there stays or the rest does.
typedef _Cut = ({(double, double) at, bool keepsStart});

/// A way to fillet two curves: where it cuts each, the arc between (null
/// for a sharp corner), and the angle that turns from the first to the
/// second, negative when clockwise.
typedef _Fit = ({_Cut a, _Cut b, CadArcCurve? arc, double turn});

/// One of the two objects of a fillet that joins different objects.
class _FilletSide {
  _FilletSide(this.entity, (double, double) pick) {
    final curves = curvesOf(entity);
    index = curves.length == 1
        ? 0
        : _segmentAt(entity as CadPolyline, curves, pick);
    curve = curves[index];
  }

  final CadEntity entity;

  /// The segment picked, and its curve.
  late final int index;
  late final CadCurve curve;

  CadPolyline? get polyline =>
      entity is CadPolyline ? entity as CadPolyline : null;

  double get elevation => switch (entity) {
    CadLine(:final start) => start.z,
    CadArc(:final center) => center.z,
    CadCircle(:final center) => center.z,
    CadPolyline(:final elevation) => elevation,
    _ => 0,
  };

  /// Whether [cut] takes nothing off but the end of the segment picked.
  bool canCut(_Cut cut) {
    final p = polyline;
    if (p == null) return true;
    if (p.closed) return false;
    return _forwards(p, index, cut)
        ? index == p.vertices.length - 2
        : index == 0;
  }

  /// What is left of the entity (not a circle).
  CadEntity trimmed(_Cut cut) {
    final (x, y) = cut.at;
    switch (entity) {
      case final CadLine e:
        return cut.keepsStart
            ? CadLine(e.props, start: e.start, end: CadVec3(x, y, e.start.z))
            : CadLine(e.props, start: CadVec3(x, y, e.end.z), end: e.end);
      case final CadArc e:
        final angle = _normAngle(math.atan2(y - e.center.y, x - e.center.x));
        return CadArc(
          e.props,
          center: e.center,
          radius: e.radius,
          startAngle: cut.keepsStart ? e.startAngle : angle,
          endAngle: cut.keepsStart ? angle : e.endAngle,
        );
      default:
        final p = polyline!;
        final vertices = run(cut);
        return CadPolyline(
          p.props,
          vertices: _forwards(p, index, cut)
              ? vertices
              : _reversedVertices(vertices),
          elevation: p.elevation,
          constantWidth: p.constantWidth,
        );
    }
  }

  /// What is left as polyline vertices, ending at the cut.
  List<CadPolylineVertex> run(_Cut cut) {
    final p =
        polyline ??
        CadPolyline(
          entity.props,
          vertices: [
            for (final (x, y, b) in _chainOf(entity)!)
              CadPolylineVertex(x, y, bulge: b),
          ],
        );
    final curves = curvesOf(p);
    final t = _cutPosition(p, curves, index, cut);
    if (_forwards(p, index, cut)) {
      return [
        ...p.vertices.take(index),
        ..._part(p, curves, index, 0, t),
        _segmentVertex(p, curves, index, t),
      ];
    }
    return _reversedVertices([
      ..._part(p, curves, index, t, 1),
      ...p.vertices.skip(index + 1),
    ]);
  }
}

/// The segment of [e] nearest [p].
int _segmentAt(CadPolyline e, List<CadCurve> curves, (double, double) p) =>
    _nearestOnPolyline(e, curves, p).floor().clamp(0, curves.length - 1);

/// Whether what [cut] keeps of segment [i] of [e] is its beginning, in the
/// polyline's own direction.
bool _forwards(CadPolyline e, int i, _Cut cut) =>
    cut.keepsStart == (e.vertices[i].bulge >= 0);

/// The position of [cut] along segment [i] of [e], past the end it is on
/// when the segment is extended.
double _cutPosition(CadPolyline e, List<CadCurve> curves, int i, _Cut cut) {
  final atEnd = _forwards(e, i, cut);
  final t = _alongPast(
    curves[i],
    cut.at,
    e.vertices[i].bulge < 0,
    atEnd: atEnd,
  );
  // The very end of an arc can come out as a full turn away.
  return (atEnd ? t : 1 - t) > _room(curves[i]) + 1 - 1e-9
      ? (atEnd ? 0 : 1)
      : t;
}

/// Segment [i] of [e] from [t0] to [t1], unless that is nothing.
List<CadPolylineVertex> _part(
  CadPolyline e,
  List<CadCurve> curves,
  int i,
  double t0,
  double t1,
) => [if (t1 - t0 > 1e-9) _segmentVertex(e, curves, i, t0, to: t1)];

/// [at] as the start of a fillet arc turning through [turn] radians.
CadPolylineVertex _filletVertex(CadPolylineVertex at, double turn) =>
    CadPolylineVertex(
      at.x,
      at.y,
      bulge: math.tan(turn / 4),
      startWidth: at.startWidth,
      endWidth: at.startWidth,
    );

List<CadPolylineVertex> _reversedVertices(List<CadPolylineVertex> v) => [
  for (var i = v.length - 1; i >= 0; i--)
    CadPolylineVertex(
      v[i].x,
      v[i].y,
      bulge: i > 0 ? -v[i - 1].bulge : 0,
      startWidth: i > 0 ? v[i - 1].endWidth : 0,
      endWidth: i > 0 ? v[i - 1].startWidth : 0,
    ),
];

/// [e] with the corner between the segments nearest [pickA] and [pickB]
/// filleted.
CadPolyline? _filletWithin(
  CadPolyline e,
  (double, double) pickA,
  (double, double) pickB,
  double radius,
) {
  final curves = curvesOf(e);
  final n = curves.length;
  var i = _segmentAt(e, curves, pickA), j = _segmentAt(e, curves, pickB);
  if (i == j) return null;
  if (i > j) {
    (i, j) = (j, i);
    (pickA, pickB) = (pickB, pickA);
  }
  for (final f in _fillets(
    curves[i],
    pickA,
    curves[j],
    pickB,
    radius,
    orNothing: true,
  )) {
    final keepsI = _forwards(e, i, f.a), keepsJ = _forwards(e, j, f.b);
    if (keepsI == keepsJ) continue;
    final ti = _cutPosition(e, curves, i, f.a);
    final tj = _cutPosition(e, curves, j, f.b);
    final v = e.vertices;
    final List<CadPolylineVertex> vertices;
    if (keepsI) {
      // The corner is between them.
      if (j - i > 2) continue;
      vertices = [
        ...v.take(i),
        ..._part(e, curves, i, 0, ti),
        if (f.turn != 0)
          _filletVertex(_segmentVertex(e, curves, i, ti, to: 1), f.turn),
        ..._part(e, curves, j, tj, 1),
        ...v.skip(j + 1),
      ];
    } else {
      // It is where the polyline starts and ends.
      final between = n - 1 - j + i;
      if (e.closed ? between > 1 : between > 0 || n < 3) continue;
      vertices = [
        ..._part(e, curves, i, ti, 1),
        ...v.getRange(i + 1, j),
        ..._part(e, curves, j, 0, tj),
        if (f.turn != 0)
          _filletVertex(_segmentVertex(e, curves, j, tj, to: 1), -f.turn),
      ];
    }
    return CadPolyline(
      e.props,
      vertices: vertices,
      closed: e.closed || !keepsI,
      elevation: e.elevation,
      constantWidth: e.constantWidth,
    );
  }
  return null;
}

/// The ways to fillet [a] and [b] with [radius] that leave something of
/// each, best first: those that keep what was picked, then those nearest
/// the picks. With [orNothing] a fillet may use a curve up exactly.
List<_Fit> _fillets(
  CadCurve a,
  (double, double) pickA,
  CadCurve b,
  (double, double) pickB,
  double radius, {
  required bool orNothing,
}) {
  final found = <(int, double, _Fit)>[];
  void add(_Fit f) {
    if (!_leaves(a, f.a, orNothing) || !_leaves(b, f.b, orNothing)) return;
    final lost =
        (_keepsPick(a, f.a, pickA) ? 0 : 1) +
        (_keepsPick(b, f.b, pickB) ? 0 : 1);
    final far = _distance(f.a.at, pickA) + _distance(f.b.at, pickB);
    found.add((lost, far, f));
  }

  if (radius <= 0) {
    // A circle has no end to bring to the corner.
    if (_isCircle(a) || _isCircle(b)) return const [];
    for (final p in intersect(a, b, boundedA: false, boundedB: false)) {
      for (final keepsA in [true, false]) {
        for (final keepsB in [true, false]) {
          final cutA = (at: p, keepsStart: keepsA);
          final cutB = (at: p, keepsStart: keepsB);
          add((a: cutA, b: cutB, arc: null, turn: 0));
        }
      }
    }
  } else {
    for (final pa in _parallels(a, radius)) {
      for (final pb in _parallels(b, radius)) {
        for (final c in intersect(pa, pb, boundedA: false, boundedB: false)) {
          final ta = _touch(a, c), tb = _touch(b, c);
          final a0 = math.atan2(ta.$2 - c.$2, ta.$1 - c.$1);
          final a1 = math.atan2(tb.$2 - c.$2, tb.$1 - c.$1);
          var turn = _normAngle(a1 - a0);
          if (turn > math.pi) turn -= _tau;
          if (turn.abs() < 1e-9) continue;
          // What stays of each runs smoothly into the arc.
          bool keepsStart(CadCurve curve, double angle, double way) {
            final (x, y) = _headingAt(curve, _touch(curve, c));
            return (y * math.cos(angle) - x * math.sin(angle)) * way > 0;
          }

          add((
            a: (at: ta, keepsStart: keepsStart(a, a0, turn)),
            b: (at: tb, keepsStart: keepsStart(b, a1, -turn)),
            arc: CadArcCurve(
              c.$1,
              c.$2,
              radius,
              _normAngle(turn > 0 ? a0 : a1),
              turn.abs(),
            ),
            turn: turn,
          ));
        }
      }
    }
  }
  found.sort((x, y) {
    final lost = x.$1.compareTo(y.$1);
    return lost != 0 ? lost : x.$2.compareTo(y.$2);
  });
  return [for (final (_, _, f) in found) f];
}

bool _isCircle(CadCurve c) => c is CadArcCurve && c.full;

/// Where the centre of an arc of radius [r] touching [c] can be.
List<CadCurve> _parallels(CadCurve c, double r) {
  switch (c) {
    case CadSegment(:final x0, :final y0, :final x1, :final y1):
      final l = _distance((x0, y0), (x1, y1));
      if (l == 0) return const [];
      final nx = -(y1 - y0) / l * r, ny = (x1 - x0) / l * r;
      return [
        CadSegment(x0 + nx, y0 + ny, x1 + nx, y1 + ny),
        CadSegment(x0 - nx, y0 - ny, x1 - nx, y1 - ny),
      ];
    case CadArcCurve(:final cx, :final cy, r: final rc):
      return [
        CadArcCurve(cx, cy, rc + r, 0, _tau),
        if (rc - r > 1e-9 * rc) CadArcCurve(cx, cy, rc - r, 0, _tau),
      ];
  }
}

/// The point of [c]'s line or circle nearest [p].
(double, double) _touch(CadCurve c, (double, double) p) {
  switch (c) {
    case CadSegment():
      return _pointAlong(c, _param(c, p), false);
    case CadArcCurve(:final cx, :final cy, :final r):
      final d = _distance(p, (cx, cy));
      return (cx + (p.$1 - cx) / d * r, cy + (p.$2 - cy) / d * r);
  }
}

/// The direction [c] runs in at [p], from its start to its end.
(double, double) _headingAt(CadCurve c, (double, double) p) => switch (c) {
  CadSegment() => (c.x1 - c.x0, c.y1 - c.y0),
  CadArcCurve() => (c.cy - p.$2, p.$1 - c.cx),
};

/// The position of [cut] along [c], past whichever end is nearer when it
/// is off an arc.
double _cutAlong(CadCurve c, _Cut cut) {
  final t = _along(c, cut.at, false);
  return t > 1 + _room(c) / 2 && c is CadArcCurve ? t - 1 - _room(c) : t;
}

/// Whether [cut] leaves some of [c] (or, with [orNothing], just none).
bool _leaves(CadCurve c, _Cut cut, bool orNothing) {
  if (_isCircle(c)) return true;
  final t = _cutAlong(c, cut);
  return (cut.keepsStart ? t : 1 - t) > (orNothing ? -1e-9 : 1e-9);
}

/// Whether the point [pick] is on what [cut] leaves of [c].
bool _keepsPick(CadCurve c, _Cut cut, (double, double) pick) {
  if (_isCircle(c)) return true;
  final t = _cutAlong(c, cut);
  final p = _cutAlong(c, (at: pick, keepsStart: cut.keepsStart));
  return cut.keepsStart ? p <= t : p >= t;
}

// --- array ---

/// Copies of [es] in a grid of [rows] × [columns] (the originals are the
/// first cell), spaced by [dx] and [dy].
List<CadEntity> rectangularArray(
  Iterable<CadEntity> es,
  int rows,
  int columns,
  double dx,
  double dy,
) => [
  for (var r = 0; r < rows; r++)
    for (var c = 0; c < columns; c++)
      if (r != 0 || c != 0)
        ...transformEntities(es, CadMatrix.translation(c * dx, r * dy)),
];

/// [count] copies of [es] spaced evenly round (cx, cy) over [fill]
/// radians, rotated to follow (the originals are the first).
List<CadEntity> polarArray(
  Iterable<CadEntity> es,
  double cx,
  double cy,
  int count,
  double fill,
) {
  final full = (fill.abs() - _tau).abs() < 1e-9;
  final step = count <= 1 ? 0.0 : fill / (full ? count : count - 1);
  return [
    for (var i = 1; i < count; i++)
      ...transformEntities(
        es,
        CadMatrix.translation(cx, cy) *
            CadMatrix.rotationZ(step * i) *
            CadMatrix.translation(-cx, -cy),
      ),
  ];
}

// --- hatch ---

/// Hatch patterns HATCH offers.
enum CadHatchPattern { solid, lines, cross }

/// The boundary loop of a closed object, as hatch vertices: closed plan
/// polylines and circles. Null for anything else.
List<CadPolylineVertex>? hatchLoopOf(CadEntity e) => switch (e) {
  CadPolyline(:final vertices, :final normal)
      when e.closed && !e.is3d && normal.isUnitZ && vertices.length >= 3 =>
    [for (final v in vertices) CadPolylineVertex(v.x, v.y, bulge: v.bulge)],
  CadCircle(:final center, :final radius, :final normal)
      when normal.isUnitZ && radius > 0 =>
    [
      CadPolylineVertex(center.x - radius, center.y, bulge: 1),
      CadPolylineVertex(center.x + radius, center.y, bulge: 1),
    ],
  _ => null,
};

/// A hatch filling [loop], less [holes], with [pattern]; [spacing] is the
/// distance between pattern lines. It follows [boundary] (see
/// [CadRegionFinder.linkOf]), with [seed] a point inside.
CadHatch hatchFor(
  CadEntityProps props,
  List<CadPolylineVertex> loop,
  CadHatchPattern pattern,
  double spacing, {
  List<List<CadPolylineVertex>> holes = const [],
  List<CadEntity> boundary = const [],
  List<List<int>> loopSources = const [],
  CadVec3? seed,
}) {
  CadHatchLine family(double angle) => CadHatchLine(
    angle: angle,
    base: CadVec3.zero,
    offset: CadVec3(-math.sin(angle) * spacing, math.cos(angle) * spacing),
  );
  return CadHatch(
    props,
    loops: [loop, ...holes],
    solid: pattern == CadHatchPattern.solid,
    pattern: switch (pattern) {
      CadHatchPattern.solid => 'SOLID',
      CadHatchPattern.lines => 'ANSI31',
      CadHatchPattern.cross => 'ANSI37',
    },
    patternLines: switch (pattern) {
      CadHatchPattern.solid => const [],
      CadHatchPattern.lines => [family(math.pi / 4)],
      CadHatchPattern.cross => [family(math.pi / 4), family(3 * math.pi / 4)],
    },
    boundary: boundary,
    loopSources: loopSources,
    seed: seed,
  );
}

// --- stretch ---

/// STRETCH: [e] with the points inside the window (x0, y0)-(x1, y1) moved
/// by (dx, dy). Objects wholly inside move; others move only their
/// defining points (line ends, polyline vertices, arc ends) that are
/// inside. Null when nothing of [e] is inside.
CadEntity? stretchEntity(
  CadEntity e,
  double x0,
  double y0,
  double x1,
  double y1,
  double dx,
  double dy,
) {
  bool inside(double x, double y) =>
      x >= math.min(x0, x1) &&
      x <= math.max(x0, x1) &&
      y >= math.min(y0, y1) &&
      y <= math.max(y0, y1);
  final grips = gripsOf(e);
  if (grips.isEmpty) return null;
  final stretch = [
    for (final g in grips)
      if (g.kind == CadGripKind.stretch) g,
  ];
  final all = stretch.isNotEmpty && stretch.every((g) => inside(g.x, g.y));
  final moves = grips.where((g) => g.kind == CadGripKind.move).toList();
  if (all || (stretch.isEmpty && moves.any((g) => inside(g.x, g.y)))) {
    return transformEntity(e, CadMatrix.translation(dx, dy));
  }
  var out = e;
  var changed = false;
  for (final g in stretch) {
    if (!inside(g.x, g.y)) continue;
    // Grips are recomputed on the updated entity so indices stay valid.
    final current = gripsOf(out)
        .firstWhere((x) => x.index == g.index && x.kind == g.kind);
    out = moveGrip(out, current, g.x + dx, g.y + dy);
    changed = true;
  }
  if (out is CadDimension && e is CadDimension && changed && e.textMoved) {
    // Text someone placed goes along when it is in the window too.
    final at = e.textPosition;
    if (at != null && inside(at.x, at.y)) {
      out = out.copyWith(textPosition: at + CadVec3(dx, dy));
      return out.redrawn() ?? out;
    }
  }
  return changed ? out : null;
}

// --- join ---

typedef _Chain = List<(double, double, double)>; // x, y, bulge to next

_Chain? _chainOf(CadEntity e) => switch (e) {
  CadLine(:final start, :final end) => [
    (start.x, start.y, 0.0),
    (end.x, end.y, 0.0),
  ],
  CadArc(:final center, :final radius, :final normal) when normal.isUnitZ =>
    () {
      final sweep = _sweep(e.startAngle, e.endAngle);
      return <(double, double, double)>[
        (
          center.x + radius * math.cos(e.startAngle),
          center.y + radius * math.sin(e.startAngle),
          math.tan(sweep / 4),
        ),
        (
          center.x + radius * math.cos(e.endAngle),
          center.y + radius * math.sin(e.endAngle),
          0.0,
        ),
      ];
    }(),
  CadPolyline(:final vertices, :final normal)
      when !e.closed && !e.is3d && normal.isUnitZ && vertices.length >= 2 =>
    [for (final v in vertices) (v.x, v.y, v.bulge)],
  _ => null,
};

_Chain _reversed(_Chain c) {
  final n = c.length;
  return [
    for (var i = n - 1; i >= 0; i--)
      (c[i].$1, c[i].$2, i > 0 ? -c[i - 1].$3 : 0.0),
  ];
}

/// JOIN: lines, arcs and open polylines of [es] that meet end to end
/// (within [tolerance]) chained into one polyline, closed when the chain
/// comes back to its start. Returns the polyline and the entities it
/// replaces, or null when fewer than two connect.
(CadPolyline, List<CadEntity>)? joinEntities(
  List<CadEntity> es, {
  double tolerance = 1e-6,
}) {
  final pool = <(CadEntity, _Chain)>[
    for (final e in es)
      if (_chainOf(e) case final c?) (e, c),
  ];
  if (pool.length < 2) return null;
  final first = pool.removeAt(0);
  var chain = [...first.$2];
  final used = [first.$1];
  bool same((double, double, double) a, (double, double, double) b) =>
      (a.$1 - b.$1).abs() <= tolerance && (a.$2 - b.$2).abs() <= tolerance;
  var grew = true;
  while (grew && pool.isNotEmpty) {
    grew = false;
    for (var i = 0; i < pool.length; i++) {
      final (e, c) = pool[i];
      _Chain? next;
      var atEnd = true;
      if (same(chain.last, c.first)) {
        next = c;
      } else if (same(chain.last, c.last)) {
        next = _reversed(c);
      } else if (same(chain.first, c.last)) {
        next = c;
        atEnd = false;
      } else if (same(chain.first, c.first)) {
        next = _reversed(c);
        atEnd = false;
      }
      if (next == null) continue;
      if (atEnd) {
        // The joint takes the next piece's first bulge.
        chain = [...chain.sublist(0, chain.length - 1), ...next];
      } else {
        chain = [...next.sublist(0, next.length - 1), ...chain];
      }
      used.add(e);
      pool.removeAt(i);
      grew = true;
      break;
    }
  }
  if (used.length < 2) return null;
  final closed = chain.length > 2 && same(chain.first, chain.last);
  if (closed) chain.removeLast();
  return (
    CadPolyline(
      first.$1.props,
      vertices: [
        for (final (x, y, b) in chain) CadPolylineVertex(x, y, bulge: b),
      ],
      closed: closed,
    ),
    used,
  );
}

// --- polyline editing ---

/// [e] as a polyline: itself, or a line or arc turned into one. Null for
/// anything else, and for a polyline that isn't seen in plan.
CadPolyline? asPolyline(CadEntity e) {
  if (e is CadPolyline) return e.is3d || e.normal.isUnitZ ? e : null;
  final chain = e is CadLine || e is CadArc ? _chainOf(e) : null;
  if (chain == null) return null;
  final (z0, z1) = switch (e) {
    CadLine(:final start, :final end) => (start.z, end.z),
    CadArc(:final center) => (center.z, center.z),
    _ => (0.0, 0.0),
  };
  final flat = z0 == z1;
  return CadPolyline(
    e.props,
    vertices: [
      for (final (i, (x, y, b)) in chain.indexed)
        CadPolylineVertex(x, y, z: flat ? 0 : [z0, z1][i], bulge: b),
    ],
    is3d: !flat,
    elevation: flat ? z0 : 0,
  );
}

CadPolyline _withVertices(
  CadPolyline e,
  List<CadPolylineVertex> vertices, {
  bool? closed,
  double? width,
}) => CadPolyline(
  e.props,
  vertices: vertices,
  closed: closed ?? e.closed,
  is3d: e.is3d,
  elevation: e.elevation,
  constantWidth: width ?? e.constantWidth,
  normal: e.normal,
);

/// [e] with its last point joined to its first, or not.
CadPolyline polylineClosed(CadPolyline e, bool closed) =>
    _withVertices(e, e.vertices, closed: closed);

/// [e] with the same [width] all along.
CadPolyline polylineWidened(CadPolyline e, double width) => _withVertices(e, [
  for (final v in e.vertices)
    CadPolylineVertex(v.x, v.y, z: v.z, bulge: v.bulge),
], width: width);

/// [e] drawn the other way round, from the same start when it is closed.
CadPolyline polylineReversed(CadPolyline e) {
  final v = e.vertices, n = v.length;
  if (n < 2) return e;
  return _withVertices(e, [
    for (var i = 0; i < n; i++)
      () {
        // An open one starts at its end.
        final at = v[e.closed ? (n - i) % n : n - 1 - i];
        // The segment that arrived at this vertex now leaves it.
        final s = v[(e.closed ? 2 * n - i - 1 : 2 * n - i - 2) % n];
        final last = !e.closed && i == n - 1;
        return CadPolylineVertex(
          at.x,
          at.y,
          z: at.z,
          bulge: last || s.bulge == 0 ? 0 : -s.bulge,
          startWidth: last ? 0 : s.endWidth,
          endWidth: last ? 0 : s.startWidth,
        );
      }(),
  ]);
}

/// [e] with straight segments between its vertices.
CadPolyline polylineStraightened(CadPolyline e) => _withVertices(e, [
  for (final v in e.vertices)
    CadPolylineVertex(
      v.x,
      v.y,
      z: v.z,
      startWidth: v.startWidth,
      endWidth: v.endWidth,
    ),
]);

/// [e] with a new vertex where it passes nearest to [p], which leaves its
/// shape as it is, and the index of that vertex. Null at an end or at a
/// vertex there already.
(CadPolyline, int)? polylineWithVertex(CadPolyline e, (double, double) p) {
  if (e.vertices.length < 2) return null;
  final curves = curvesOf(e);
  final at = _nearestOnPolyline(e, curves, p);
  final s = at.floor(), t = at - s;
  if (s >= curves.length || t < 1e-6 || t > 1 - 1e-6) return null;
  return (
    _withVertices(e, [
      ...e.vertices.take(s),
      _segmentVertex(e, curves, s, 0, to: t),
      _segmentVertex(e, curves, s, t, to: 1),
      ...e.vertices.skip(s + 1),
    ]),
    s + 1,
  );
}

/// [e] with vertex [i] at ([x], [y]).
CadPolyline polylineWithVertexAt(CadPolyline e, int i, double x, double y) {
  final v = e.vertices[i];
  return _withVertices(
    e,
    [...e.vertices]
      ..[i] = CadPolylineVertex(
        x,
        y,
        z: v.z,
        bulge: v.bulge,
        startWidth: v.startWidth,
        endWidth: v.endWidth,
      ),
  );
}

/// [e] without its vertex nearest to [p], straight between the ones beside
/// it. Null when that would leave fewer than two, or three when closed.
CadPolyline? polylineWithoutVertex(CadPolyline e, (double, double) p) {
  final v = e.vertices, n = v.length;
  if (n <= (e.closed ? 3 : 2)) return null;
  var i = 0;
  for (var k = 1; k < n; k++) {
    if (_distance((v[k].x, v[k].y), p) < _distance((v[i].x, v[i].y), p)) i = k;
  }
  final gone = v[i], before = (i - 1) % n;
  return _withVertices(e, [
    for (var k = 0; k < n; k++)
      if (k == before && (i > 0 || e.closed))
        CadPolylineVertex(
          v[k].x,
          v[k].y,
          z: v[k].z,
          startWidth: v[k].startWidth,
          endWidth: gone.endWidth,
        )
      else if (k != i)
        v[k],
  ]);
}

/// The smooth curve of arcs through the vertices of [e] (AutoCAD's PEDIT
/// Fit): two between each pair, meeting the next ones without a corner.
/// Null for a 3D polyline or one of fewer than three points.
CadPolyline? polylineFitted(CadPolyline e) {
  if (e.is3d) return null;
  final v = <CadPolylineVertex>[];
  for (final p in e.vertices) {
    if (v.isEmpty || p.x != v.last.x || p.y != v.last.y) v.add(p);
  }
  if (e.closed &&
      v.length > 1 &&
      v.first.x == v.last.x &&
      v.first.y == v.last.y) {
    v.removeLast();
  }
  final n = v.length;
  if (n < 3) return null;
  (double, double) chord(int i) {
    final a = v[i % n], b = v[(i + 1) % n];
    return (b.x - a.x, b.y - a.y);
  }

  // Leaves the start and reaches the end of an open curve on the circle
  // through there that the neighbour's direction gives.
  double mirrored(double tangent, (double, double) c) =>
      2 * math.atan2(c.$2, c.$1) - tangent;
  final tangents = List.filled(n, 0.0);
  for (var i = 0; i < n; i++) {
    if (!e.closed && (i == 0 || i == n - 1)) continue;
    // The tangent of the circle through this vertex and the two beside it.
    final (ax, ay) = chord(i - 1 + n);
    final (bx, by) = chord(i);
    final la = ax * ax + ay * ay, lb = bx * bx + by * by;
    final x = ax / la + bx / lb, y = ay / la + by / lb;
    tangents[i] = x.abs() + y.abs() < 1e-12 * (1 / la + 1 / lb)
        ? math.atan2(ax, -ay) // straight back: turn round
        : math.atan2(y, x);
  }
  if (!e.closed) {
    tangents[0] = mirrored(tangents[1], chord(0));
    tangents[n - 1] = mirrored(tangents[n - 2], chord(n - 2));
  }
  final out = <CadPolylineVertex>[];
  for (var i = 0; i < (e.closed ? n : n - 1); i++) {
    final a = v[i], b = v[(i + 1) % n];
    final ta = tangents[i], tb = tangents[(i + 1) % n];
    final (dx, dy) = chord(i);
    final ux = math.cos(ta) + math.cos(tb), uy = math.sin(ta) + math.sin(tb);
    final along = dx * ux + dy * uy, square = dx * dx + dy * dy;
    // How far the corners of the two arcs are from the ends: the positive
    // root of 2(1 - cos)·d² + 2·along·d - square, in the form that also
    // works for parallel tangents.
    final k = 2 * (1 - math.cos(ta - tb));
    final root = along + math.sqrt(math.max(0, along * along + k * square));
    final d = root.abs() < 1e-12 * math.sqrt(square) ? 0.0 : square / root;
    final mx = (a.x + b.x + d * (math.cos(ta) - math.cos(tb))) / 2;
    final my = (a.y + b.y + d * (math.sin(ta) - math.sin(tb))) / 2;
    double bulge(double turn) {
      final t = _normAngle(turn + math.pi) - math.pi;
      return t.abs() < 1e-9 ? 0 : math.tan(t / 2);
    }

    final first = bulge(math.atan2(my - a.y, mx - a.x) - ta);
    final second = bulge(tb - math.atan2(b.y - my, b.x - mx));
    out.add(CadPolylineVertex(a.x, a.y, bulge: first));
    // One straight segment needs no vertex in the middle.
    if (first != 0 || second != 0) {
      out.add(CadPolylineVertex(mx, my, bulge: second));
    }
  }
  if (!e.closed) out.add(CadPolylineVertex(v.last.x, v.last.y));
  return _withVertices(e, out);
}

/// The smooth curve drawn towards the vertices of [e] (AutoCAD's PEDIT
/// Spline, a cubic B-spline), as a polyline of short segments. Null with
/// fewer than three points.
CadPolyline? polylineSplined(CadPolyline e) {
  if (e.vertices.length < 3) return null;
  final points = splinePoints(
    splineByControlPoints(e.props, [
      for (final v in e.vertices) CadVec3(v.x, v.y, v.z),
    ], closed: e.closed)!,
  );
  return _withVertices(e, [
    // A closed one ends where it starts.
    for (final p in points.take(points.length - (e.closed ? 1 : 0)))
      CadPolylineVertex(p.x, p.y, z: p.z),
  ]);
}
