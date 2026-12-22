import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'transform.dart';

const _twoPi = 2 * math.pi;

/// The true curve behind a run of tessellated points: an elliptical arc
/// `p(t) = centre + u cos t + v sin t` for t from [t0] over [sweep].
///
/// Circles, arcs, ellipses and polyline bulges all stay in this form under
/// any affine map, so blocks scaled unevenly and tilted circles are exact
/// too. The points are for rough work; what is drawn, picked and snapped to
/// comes from here, whatever the radius.
class CadArcSpan {
  CadArcSpan({
    required this.first,
    required this.count,
    required this.cx,
    required this.cy,
    required this.ux,
    required this.uy,
    required this.vx,
    required this.vy,
    required this.t0,
    required this.sweep,
  });

  /// The curve `c + u cos t + v sin t` of a plane mapped by [m] and
  /// projected to XY. Null when it comes out edge-on (a line).
  static CadArcSpan? project(
    CadMatrix m, {
    required int first,
    required int count,
    required CadVec3 c,
    required CadVec3 u,
    required CadVec3 v,
    required double t0,
    required double sweep,
  }) {
    final p = m.map(c), a = m.mapVector(u), b = m.mapVector(v);
    final size = a.x * a.x + a.y * a.y + b.x * b.x + b.y * b.y;
    if (!size.isFinite ||
        !p.x.isFinite ||
        !p.y.isFinite ||
        !sweep.isFinite ||
        (a.x * b.y - a.y * b.x).abs() <= 1e-9 * size) {
      return null;
    }
    return CadArcSpan(
      first: first,
      count: count,
      cx: p.x,
      cy: p.y,
      ux: a.x,
      uy: a.y,
      vx: b.x,
      vy: b.y,
      t0: t0,
      sweep: sweep,
    );
  }

  /// Index of the first of the points on this curve, and the number of
  /// segments (so the last point is [first] + [count]).
  final int first, count;
  final double cx, cy, ux, uy, vx, vy;

  /// Start parameter and signed sweep, radians.
  final double t0, sweep;

  late final double _det = ux * vy - uy * vx;

  /// Whether this is part of a circle (parameters are then angles).
  late final bool isCircle = () {
    final u2 = ux * ux + uy * uy, v2 = vx * vx + vy * vy;
    return (u2 - v2).abs() <= 1e-12 * u2 &&
        (ux * vx + uy * vy).abs() <= 1e-12 * u2;
  }();

  bool get isFull => sweep.abs() >= _twoPi - 1e-9;

  double xAt(double t) => cx + ux * math.cos(t) + vx * math.sin(t);
  double yAt(double t) => cy + uy * math.cos(t) + vy * math.sin(t);
  (double, double) at(double t) => (xAt(t), yAt(t));

  /// This curve mapped by the XY part of [m].
  CadArcSpan mapped(CadMatrix m) => CadArcSpan(
    first: first,
    count: count,
    cx: m.a * cx + m.b * cy + m.tx,
    cy: m.d * cx + m.e * cy + m.ty,
    ux: m.a * ux + m.b * uy,
    uy: m.d * ux + m.e * uy,
    vx: m.a * vx + m.b * vy,
    vy: m.d * vx + m.e * vy,
    t0: t0,
    sweep: sweep,
  );

  /// Whether parameter [t] (any turn) is on the arc.
  bool contains(double t) {
    if (isFull) return true;
    const eps = 1e-9;
    final d = (sweep < 0 ? t0 - t : t - t0) % _twoPi;
    return d <= sweep.abs() + eps || d >= _twoPi - eps;
  }

  /// (x, y) in the frame where the curve is the unit circle.
  (double, double) _unit(double x, double y) {
    final dx = x - cx, dy = y - cy;
    return ((dx * vy - dy * vx) / _det, (dy * ux - dx * uy) / _det);
  }

  void addTo(CadBounds b) {
    if (!isFull) {
      b
        ..add(xAt(t0), yAt(t0))
        ..add(xAt(t0 + sweep), yAt(t0 + sweep));
    }
    final tx = math.atan2(vx, ux), ty = math.atan2(vy, uy);
    for (final t in [tx, tx + math.pi, ty, ty + math.pi]) {
      if (contains(t)) b.add(xAt(t), yAt(t));
    }
  }

  /// Half the derivative of the squared distance from (x, y) at [t].
  double _slope(double t, double x, double y) {
    final c = math.cos(t), s = math.sin(t);
    return (cx + ux * c + vx * s - x) * (vx * c - ux * s) +
        (cy + uy * c + vy * s - y) * (vy * c - uy * s);
  }

  /// Parameters of the points where the line to (x, y) meets the curve
  /// square on.
  List<double> feet(double x, double y) {
    if (isCircle) {
      final (qx, qy) = _unit(x, y);
      if (qx == 0 && qy == 0) return const [];
      final t = math.atan2(qy, qx);
      return [
        for (final a in [t, t + math.pi])
          if (contains(a)) a,
      ];
    }
    return _roots((t) => _slope(t, x, y));
  }

  /// Parameters of the points where a line from (x, y) touches the curve.
  List<double> tangents(double x, double y) {
    // Touching survives the way to the frame where this is the unit circle.
    final (qx, qy) = _unit(x, y);
    final d = math.sqrt(qx * qx + qy * qy);
    if (d <= 1) return const [];
    final t = math.atan2(qy, qx), a = math.acos(1 / d);
    return [
      for (final p in [t - a, t + a])
        if (contains(p)) p,
    ];
  }

  /// Zeros of [f] along the arc, found by sign changes.
  List<double> _roots(double Function(double t) f) {
    final n = math.max(8, (sweep.abs() / _twoPi * 64).ceil());
    final out = <double>[];
    var a = t0, fa = f(a);
    if (fa == 0) out.add(a);
    for (var i = 1; i <= n; i++) {
      final b = t0 + sweep * i / n;
      final fb = f(b);
      if (fb == 0) {
        out.add(b);
      } else if (fa != 0 && (fa < 0) != (fb < 0)) {
        var lo = a, hi = b;
        for (var k = 0; k < 60; k++) {
          final mid = (lo + hi) / 2;
          if (mid == lo || mid == hi) break;
          final fm = f(mid);
          if ((fm < 0) == (fa < 0)) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        out.add((lo + hi) / 2);
      }
      a = b;
      fa = fb;
    }
    return out;
  }

  /// The point of the arc nearest (x, y).
  (double, double) nearest(double x, double y) {
    var best = at(t0);
    var bestD = double.infinity;
    for (final t in [t0, t0 + sweep, ...feet(x, y)]) {
      final p = at(t);
      final dx = p.$1 - x, dy = p.$2 - y;
      final d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }

  double distanceTo(double x, double y) {
    final (px, py) = nearest(x, y);
    return math.sqrt((px - x) * (px - x) + (py - y) * (py - y));
  }

  /// Where the segment a-b crosses (or touches) the arc.
  List<(double, double)> intersectSegment(
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final (px, py) = _unit(ax, ay);
    final (qx, qy) = _unit(bx, by);
    final dx = qx - px, dy = qy - py;
    final l2 = dx * dx + dy * dy;
    if (l2 == 0) return const [];
    final cross = px * dy - py * dx;
    // Half the chord, squared; a hair under zero is a tangent.
    final h2 = 1 - cross * cross / l2;
    if (h2 < -1e-9) return const [];
    final mid = -(px * dx + py * dy) / l2;
    final h = h2 <= 0 ? 0.0 : math.sqrt(h2 / l2);
    const eps = 1e-9;
    final out = <(double, double)>[];
    for (final s in h == 0 ? [mid] : [mid - h, mid + h]) {
      if (s < -eps || s > 1 + eps) continue;
      final t = math.atan2(py + s * dy, px + s * dx);
      if (contains(t)) out.add(at(t));
    }
    return out;
  }

  /// Where this arc crosses [o]. Overlapping circles give nothing.
  List<(double, double)> intersectArc(CadArcSpan o) {
    if (isCircle && o.isCircle) {
      final r = math.sqrt(ux * ux + uy * uy);
      final q = math.sqrt(o.ux * o.ux + o.uy * o.uy);
      final dx = o.cx - cx, dy = o.cy - cy;
      final d2 = dx * dx + dy * dy;
      if (d2 <= 1e-24 * r * r) return const [];
      // From this centre towards the other, in units of the distance.
      final a = (1 + (r - q) * (r + q) / d2) / 2;
      final h2 = r * r / d2 - a * a;
      if (h2 < -1e-9 * r * r / d2) return const [];
      final h = h2 <= 0 ? 0.0 : math.sqrt(h2);
      final out = <(double, double)>[];
      for (final k in h == 0 ? [0.0] : [h, -h]) {
        final x = cx + a * dx - k * dy, y = cy + a * dy + k * dx;
        final (sx, sy) = _unit(x, y);
        final (tx, ty) = o._unit(x, y);
        if (contains(math.atan2(sy, sx)) && o.contains(math.atan2(ty, tx))) {
          out.add((x, y));
        }
      }
      return out;
    }
    // Along this arc, the sign of "outside the other".
    final ts = _roots((t) {
      final (x, y) = o._unit(xAt(t), yAt(t));
      return x * x + y * y - 1;
    });
    final out = <(double, double)>[];
    for (final t in ts) {
      final p = at(t);
      final (x, y) = o._unit(p.$1, p.$2);
      if (o.contains(math.atan2(y, x))) out.add(p);
    }
    return out;
  }
}

/// Walks a polyline of tessellated [points]: true curves where [arcs] says
/// so, straight segments elsewhere.
void visitCadPieces(
  Float64List points,
  bool closed,
  List<CadArcSpan>? arcs, {
  required void Function(double ax, double ay, double bx, double by) line,
  required void Function(CadArcSpan arc) arc,
}) {
  final n = points.length ~/ 2;
  final segs = closed ? n : n - 1;
  var next = 0;
  for (var i = 0; i < segs; i++) {
    if (arcs != null && next < arcs.length && arcs[next].first == i) {
      final a = arcs[next++];
      arc(a);
      i += a.count - 1;
      continue;
    }
    final j = i + 1 == n ? 0 : i + 1;
    line(points[i * 2], points[i * 2 + 1], points[j * 2], points[j * 2 + 1]);
  }
}
