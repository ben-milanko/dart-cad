import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'pick.dart';

/// AutoCAD's running object snap modes.
enum CadOsnapMode {
  endpoint('Endpoint'),
  midpoint('Midpoint'),
  center('Center'),
  quadrant('Quadrant'),
  node('Node'),
  insertion('Insertion'),
  intersection('Intersection'),
  perpendicular('Perpendicular'),
  tangent('Tangent'),
  nearest('Nearest');

  const CadOsnapMode(this.label);
  final String label;

  /// The modes on by default (AutoCAD's defaults plus quadrant).
  static const defaults = {
    endpoint,
    midpoint,
    center,
    quadrant,
    node,
    insertion,
    intersection,
  };
}

/// A snapped point.
class CadOsnapHit {
  const CadOsnapHit(this.x, this.y, this.mode, [this.entity]);
  final double x, y;
  final CadOsnapMode mode;
  final CadEntity? entity;

  @override
  String toString() => 'CadOsnapHit($x, $y, ${mode.name})';
}

/// The primitive is the one a point inside a block reference came from.
typedef _Cand = (double, double, CadOsnapMode, CadPrimitive?);

/// Object snaps over the top-level entities of a display list.
///
/// Exact points come from entity geometry (line ends, arc centres, ...);
/// block references snap to the ends and midpoints of what they draw;
/// intersections, perpendiculars and nearest points work on what is drawn,
/// with true curves rather than their tessellated points.
class CadOsnap {
  CadOsnap(this.pick);

  final CadPickIndex pick;
  final _cache = Map<CadEntity, List<_Cand>>.identity();

  /// The best snap within [radius] of (x, y) for the enabled [modes].
  /// [from] is the previous point of the command, for perpendicular and
  /// tangent.
  ///
  /// With [anywhere], being near an object is enough to get its nearest
  /// point of the wanted kind, however far that is: for a snap asked for by
  /// name.
  CadOsnapHit? find(
    double x,
    double y,
    double radius, {
    Set<CadOsnapMode> modes = CadOsnapMode.defaults,
    bool Function(String layer)? include,
    (double, double)? from,
    bool anywhere = false,
  }) {
    if (modes.isEmpty) return null;
    final near = [
      for (final e in pick.near(x - radius, y - radius, x + radius, y + radius))
        if (include == null ||
            (e is CadInsert || e is CadDimension
                ? pick.primitivesOf(e).any((p) => _shows(p, include))
                : include(e.props.layer)))
          e,
    ];
    if (near.isEmpty) return null;
    CadOsnapHit? best;
    var bestD = anywhere ? double.infinity : radius;
    void consider(double cx, double cy, CadOsnapMode m, CadEntity? e) {
      if (!modes.contains(m)) return;
      final d = math.sqrt((cx - x) * (cx - x) + (cy - y) * (cy - y));
      if (d <= bestD) {
        bestD = d;
        best = CadOsnapHit(cx, cy, m, e);
      }
    }

    // Pieces of the drawn geometry under the cursor.
    final segs = <_Piece>[];
    void trace() {
      for (final e in near) {
        for (final p in pick.primitivesOf(e)) {
          if (include != null && !p.isShown(include)) continue;
          if (p is CadStroke) {
            _piecesNear(p, x, y, radius, e, segs);
          } else if (p is CadSegments && p.ofPart) {
            _segmentsNear(p, x, y, radius, e, segs);
          }
        }
      }
    }

    if (anywhere) trace();
    final touched = Set<CadEntity>.identity()
      ..addAll(segs.map((s) => s.entity));
    for (final e in near) {
      for (final (cx, cy, m, p) in _cache[e] ??= _candidates(e)) {
        if (anywhere && !touched.contains(e)) {
          // Text and points have nothing to be near but the point itself.
          if ((cx - x).abs() > radius || (cy - y).abs() > radius) continue;
        }
        if (p != null && include != null && !p.isShown(include)) continue;
        consider(cx, cy, m, e);
      }
    }
    if (best != null) return best;

    if (!anywhere) trace();
    if (modes.contains(CadOsnapMode.intersection)) {
      for (var i = 0; i < segs.length; i++) {
        for (var j = i + 1; j < segs.length; j++) {
          final a = segs[i], b = segs[j];
          // Same entity: adjacent pieces of one curve meet at every
          // tessellation vertex.
          if (identical(a.entity, b.entity)) continue;
          for (final hit in _crossings(a, b)) {
            consider(hit.$1, hit.$2, CadOsnapMode.intersection, a.entity);
          }
        }
      }
      if (best != null) return best;
    }
    if (from != null && modes.contains(CadOsnapMode.perpendicular)) {
      for (final s in segs) {
        final arc = s.arc;
        for (final q
            in arc == null
                ? [
                    _foot(
                      from.$1,
                      from.$2,
                      s.ax,
                      s.ay,
                      s.bx,
                      s.by,
                      clamp: false,
                    ),
                  ]
                : arc.feet(from.$1, from.$2).map(arc.at)) {
          consider(q.$1, q.$2, CadOsnapMode.perpendicular, s.entity);
        }
      }
      if (best != null) return best;
    }
    if (from != null && modes.contains(CadOsnapMode.tangent)) {
      for (final s in segs) {
        final arc = s.arc;
        if (arc == null) continue;
        for (final q in arc.tangents(from.$1, from.$2).map(arc.at)) {
          consider(q.$1, q.$2, CadOsnapMode.tangent, s.entity);
        }
      }
      if (best != null) return best;
    }
    if (modes.contains(CadOsnapMode.nearest)) {
      for (final s in segs) {
        final q =
            s.arc?.nearest(x, y) ??
            _foot(x, y, s.ax, s.ay, s.bx, s.by, clamp: true);
        consider(q.$1, q.$2, CadOsnapMode.nearest, s.entity);
      }
    }
    return best;
  }

  /// A clipped block shows when anything in it does.
  static bool _shows(CadPrimitive p, bool Function(String layer) include) =>
      p is CadClipGroup
      ? p.children.any((c) => _shows(c, include))
      : p.isShown(include);

  List<_Cand> _candidates(CadEntity e) {
    const end = CadOsnapMode.endpoint, mid = CadOsnapMode.midpoint;
    const cen = CadOsnapMode.center, quad = CadOsnapMode.quadrant;
    final out = <_Cand>[];
    void add(CadVec3 p, CadOsnapMode m) => out.add((p.x, p.y, m, null));
    CadVec3 w(CadVec3 normal, CadVec3 p) =>
        normal.isUnitZ ? p : CadMatrix.ocs(normal).map(p);
    switch (e) {
      case CadLine(:final start, :final end):
        add(start, CadOsnapMode.endpoint);
        add(end, CadOsnapMode.endpoint);
        add((start + end) * 0.5, mid);
      case CadPoint(:final position):
        add(position, CadOsnapMode.node);
      case CadCircle(:final center, :final radius, :final normal):
        add(w(normal, center), cen);
        for (var q = 0; q < 4; q++) {
          final a = q * math.pi / 2;
          add(
            w(
              normal,
              center + CadVec3(radius * math.cos(a), radius * math.sin(a)),
            ),
            quad,
          );
        }
      case CadArc(
        :final center,
        :final radius,
        :final startAngle,
        :final endAngle,
        :final normal,
      ):
        CadVec3 at(double a) => w(
          normal,
          center + CadVec3(radius * math.cos(a), radius * math.sin(a)),
        );
        var sweep = endAngle - startAngle;
        while (sweep <= 0) {
          sweep += 2 * math.pi;
        }
        add(w(normal, center), cen);
        add(at(startAngle), end);
        add(at(endAngle), end);
        add(at(startAngle + sweep / 2), mid);
        for (var q = 0; q < 4; q++) {
          final a = q * math.pi / 2;
          var rel = (a - startAngle) % (2 * math.pi);
          if (rel < 0) rel += 2 * math.pi;
          if (rel <= sweep) add(at(a), quad);
        }
      case CadEllipse(
        :final center,
        :final majorAxis,
        :final ratio,
        :final normal,
      ):
        add(center, cen);
        final minor =
            normal.cross(majorAxis).normalized() * (majorAxis.length * ratio);
        for (final v in [majorAxis, majorAxis * -1, minor, minor * -1]) {
          add(center + v, quad);
        }
      case CadPolyline(:final vertices, :final elevation, :final normal):
        CadVec3 pt(int i) => e.is3d
            ? CadVec3(vertices[i].x, vertices[i].y, vertices[i].z)
            : w(normal, CadVec3(vertices[i].x, vertices[i].y, elevation));
        for (var i = 0; i < vertices.length; i++) {
          add(pt(i), end);
        }
        final n = e.closed ? vertices.length : vertices.length - 1;
        for (var i = 0; i < n; i++) {
          final j = (i + 1) % vertices.length;
          final a = pt(i), b = pt(j);
          final bulge = e.is3d ? 0.0 : vertices[i].bulge;
          if (bulge == 0) {
            add((a + b) * 0.5, mid);
          } else {
            // Arc midpoint: off the chord midpoint by the sagitta.
            final m = (a + b) * 0.5;
            final d = b - a;
            final sag = -bulge * d.length / 2;
            final perp = CadVec3(-d.y, d.x).normalized();
            add(m + perp * sag, mid);
          }
        }
      case CadSolid(:final corners, :final normal):
        for (final c in corners) {
          add(w(normal, c), end);
        }
      case CadFace(:final corners):
        for (final c in corners) {
          add(c, end);
        }
      case CadSpline():
        final pts = e.fitPoints.isNotEmpty ? e.fitPoints : e.controlPoints;
        if (pts.isNotEmpty && !e.closed) {
          add(pts.first, end);
          add(pts.last, end);
        }
      case CadText(:final position, :final normal):
        add(w(normal, position), CadOsnapMode.insertion);
      case CadMText(:final position):
        add(position, CadOsnapMode.insertion);
      case CadInsert(:final position, :final normal):
        add(w(normal, position), CadOsnapMode.insertion);
        _drawn(e, out);
      case CadDimension(:final points):
        for (final q in points) {
          add(q, end);
        }
        _drawn(e, out);
      case CadLeader(:final vertices):
        for (final v in vertices) {
          add(v, end);
        }
      case CadImage(:final position):
        add(position, CadOsnapMode.insertion);
      case CadRay(:final start):
        add(start, end);
      case CadWipeout(:final boundary):
        if (e.frame) {
          for (final c in boundary) {
            add(c, end);
          }
        }
      case CadMLine():
        for (final part in e.toEntities()) {
          if (part is CadLine) {
            add(part.start, end);
            add(part.end, end);
            add((part.start + part.end) * 0.5, mid);
          }
        }
      case CadTolerance(:final position):
        add(position, CadOsnapMode.insertion);
      case CadViewport(:final boundary):
        if (boundary != null) out.addAll(_candidates(boundary));
      case CadHatch():
        break;
    }
    return out;
  }

  /// Ends and midpoints of what [e] draws.
  void _drawn(CadEntity e, List<_Cand> out) {
    const end = CadOsnapMode.endpoint, mid = CadOsnapMode.midpoint;
    for (final p in pick.primitivesOf(e)) {
      if (p is CadSegments) {
        if (!p.ofPart) continue;
        final pts = p.points;
        for (var i = 0; i + 3 < pts.length; i += 4) {
          final ax = pts[i], ay = pts[i + 1], bx = pts[i + 2], by = pts[i + 3];
          out
            ..add((ax, ay, end, p))
            ..add((bx, by, end, p))
            ..add(((ax + bx) * 0.5, (ay + by) * 0.5, mid, p));
        }
        continue;
      }
      if (p is! CadStroke) continue;
      final pts = p.points;
      final n = pts.length ~/ 2;
      if (n == 0) continue;
      out.add((pts[0], pts[1], end, p));
      if (n > 1 && !p.closed) {
        out.add((pts[n * 2 - 2], pts[n * 2 - 1], end, p));
      }
      // Straight runs (not tessellated curves) also give corners and
      // midpoints.
      final arcs = p.arcs;
      if (arcs != null) {
        for (final a in arcs) {
          if (a.isFull) continue;
          final (ax, ay) = a.at(a.t0);
          final (bx, by) = a.at(a.t0 + a.sweep);
          final (mx, my) = a.at(a.t0 + a.sweep / 2);
          out
            ..add((ax, ay, end, p))
            ..add((bx, by, end, p))
            ..add((mx, my, mid, p));
        }
      } else if (n <= 8) {
        final segs = p.closed ? n : n - 1;
        for (var i = 0; i < segs; i++) {
          final j = (i + 1) % n;
          out.add((pts[j * 2], pts[j * 2 + 1], end, p));
          out.add((
            (pts[i * 2] + pts[j * 2]) / 2,
            (pts[i * 2 + 1] + pts[j * 2 + 1]) / 2,
            mid,
            p,
          ));
        }
      }
    }
  }
}

/// A straight segment, or the whole of a curve when [arc] is set.
class _Piece {
  const _Piece(this.entity, this.ax, this.ay, this.bx, this.by) : arc = null;
  const _Piece.curve(this.entity, CadArcSpan this.arc)
    : ax = 0,
      ay = 0,
      bx = 0,
      by = 0;
  final CadEntity entity;
  final double ax, ay, bx, by;
  final CadArcSpan? arc;
}

void _segmentsNear(
  CadSegments p,
  double x,
  double y,
  double r,
  CadEntity e,
  List<_Piece> out,
) {
  final pts = p.points;
  final r2 = r * r;
  final x0 = x - r, x1 = x + r, y0 = y - r, y1 = y + r;
  for (var i = 0; i + 3 < pts.length; i += 4) {
    final ax = pts[i], ay = pts[i + 1], bx = pts[i + 2], by = pts[i + 3];
    if ((ax < bx ? ax : bx) > x1 ||
        (ax > bx ? ax : bx) < x0 ||
        (ay < by ? ay : by) > y1 ||
        (ay > by ? ay : by) < y0) {
      continue;
    }
    final f = _foot(x, y, ax, ay, bx, by, clamp: true);
    if ((f.$1 - x) * (f.$1 - x) + (f.$2 - y) * (f.$2 - y) <= r2) {
      out.add(_Piece(e, ax, ay, bx, by));
    }
  }
}

void _piecesNear(
  CadStroke p,
  double x,
  double y,
  double r,
  CadEntity e,
  List<_Piece> out,
) {
  visitCadPieces(
    p.points,
    p.closed,
    p.arcs,
    line: (ax, ay, bx, by) {
      if (math.min(ax, bx) > x + r ||
          math.max(ax, bx) < x - r ||
          math.min(ay, by) > y + r ||
          math.max(ay, by) < y - r) {
        return;
      }
      final f = _foot(x, y, ax, ay, bx, by, clamp: true);
      if ((f.$1 - x) * (f.$1 - x) + (f.$2 - y) * (f.$2 - y) <= r * r) {
        out.add(_Piece(e, ax, ay, bx, by));
      }
    },
    arc: (a) {
      if (a.distanceTo(x, y) <= r) out.add(_Piece.curve(e, a));
    },
  );
}

List<(double, double)> _crossings(_Piece a, _Piece b) {
  final p = a.arc, q = b.arc;
  if (p != null) {
    return q != null
        ? p.intersectArc(q)
        : p.intersectSegment(b.ax, b.ay, b.bx, b.by);
  }
  if (q != null) return q.intersectSegment(a.ax, a.ay, a.bx, a.by);
  final hit = _intersect(a.ax, a.ay, a.bx, a.by, b.ax, b.ay, b.bx, b.by);
  return hit == null ? const [] : [hit];
}

(double, double) _foot(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by, {
  required bool clamp,
}) {
  final dx = bx - ax, dy = by - ay;
  final l2 = dx * dx + dy * dy;
  if (l2 == 0) return (ax, ay);
  var t = ((px - ax) * dx + (py - ay) * dy) / l2;
  if (clamp) t = t.clamp(0.0, 1.0);
  return (ax + t * dx, ay + t * dy);
}

(double, double)? _intersect(
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
  double dx,
  double dy,
) {
  final rX = bx - ax, rY = by - ay, sX = dx - cx, sY = dy - cy;
  final den = rX * sY - rY * sX;
  if (den.abs() < 1e-18) return null;
  final t = ((cx - ax) * sY - (cy - ay) * sX) / den;
  final u = ((cx - ax) * rY - (cy - ay) * rX) / den;
  const eps = 1e-9;
  if (t < -eps || t > 1 + eps || u < -eps || u > 1 + eps) return null;
  return (ax + t * rX, ay + t * rY);
}
