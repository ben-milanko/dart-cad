import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'frame.dart';
import 'surface.dart';

/// An exact, unbounded curve that an edge of a solid lies on.
sealed class Curve3 {
  const Curve3();

  CadVec3 at(double t);

  /// Rate of change of [at], never zero.
  CadVec3 derivative(double t);

  /// Parameter of the point nearest [p].
  double nearest(CadVec3 p);

  /// The parameter length of a closed curve, or null for an open one.
  double? get period => null;

  Curve3 moved(Frame3 m);
}

class LineCurve extends Curve3 {
  const LineCurve(this.origin, this.direction);

  final CadVec3 origin;

  /// Unit vector, so parameters are distances.
  final CadVec3 direction;

  @override
  CadVec3 at(double t) => origin + direction * t;

  @override
  CadVec3 derivative(double t) => direction;

  @override
  double nearest(CadVec3 p) => (p - origin).dot(direction);

  @override
  LineCurve moved(Frame3 m) =>
      LineCurve(m.movePoint(origin), m.moveVector(direction));
}

/// A circle or ellipse, with parameters in radians from [x] towards [y].
class EllipseCurve extends Curve3 {
  const EllipseCurve(this.center, this.x, this.y, this.a, this.b);

  const EllipseCurve.circle(this.center, this.x, this.y, double radius)
    : a = radius,
      b = radius;

  final CadVec3 center;

  /// Perpendicular unit vectors along the half axes [a] and [b].
  final CadVec3 x, y;

  final double a, b;

  bool get isCircle => a == b;

  /// The same line from one parameter to a later one, at most a quarter turn
  /// at a time.
  List<BSpline> arcs(double from, double to) {
    final n = math.max(1, ((to - from) / (math.pi / 2) - 1e-9).ceil());
    final half = (to - from) / n / 2, weight = math.cos(half);
    return [
      for (var i = 0; i < n; i++)
        BSpline.conic(
          at(from + 2 * i * half),
          center + (at(from + (2 * i + 1) * half) - center) * (1 / weight),
          at(from + 2 * (i + 1) * half),
          weight,
        ),
    ];
  }

  @override
  double get period => 2 * math.pi;

  @override
  CadVec3 at(double t) =>
      center + x * (a * math.cos(t)) + y * (b * math.sin(t));

  @override
  CadVec3 derivative(double t) =>
      x * (-a * math.sin(t)) + y * (b * math.cos(t));

  @override
  double nearest(CadVec3 p) {
    final d = p - center, px = d.dot(x), py = d.dot(y);
    final t = math.atan2(py / b, px / a);
    if (isCircle) return t;
    double far(double t) {
      final u = a * math.cos(t) - px, v = b * math.sin(t) - py;
      return u * u + v * v;
    }

    double refine(double t) {
      for (var i = 0; i < 20; i++) {
        final c = math.cos(t), s = math.sin(t);
        final u = a * c - px, v = b * s - py;
        final g = -u * a * s + v * b * c;
        // Leaving out the curvature term when it would point uphill.
        final speed = a * a * s * s + b * b * c * c;
        final h = speed - u * a * c - v * b * s;
        final step = g / (h > speed / 4 ? h : speed);
        t -= step;
        if (step.abs() < 1e-15) break;
      }
      return t;
    }

    var best = refine(t);
    // Close to the curve the first guess is right; elsewhere a point can
    // have several nearest candidates.
    if (far(best) > 1e-4 * b * b) {
      for (var i = 0; i < 4; i++) {
        final other = refine(i * math.pi / 2 + 0.1);
        if (far(other) < far(best)) best = other;
      }
    }
    return best;
  }

  @override
  EllipseCurve moved(Frame3 m) =>
      EllipseCurve(m.movePoint(center), m.moveVector(x), m.moveVector(y), a, b);
}

/// A free curve.
class SplineCurve extends Curve3 {
  const SplineCurve(this.spline);

  final BSpline spline;

  @override
  CadVec3 at(double t) => spline.at(t).$1;

  @override
  CadVec3 derivative(double t) => spline.at(t).$2;

  @override
  double nearest(CadVec3 p) => spline.nearest(p);

  @override
  SplineCurve moved(Frame3 m) => SplineCurve(spline.map(m.movePoint));
}

/// A line that winds about the [axis]' Z axis, as a free curve that is as
/// close to it as makes no difference. Its parameter is the angle in radians.
class HelixCurve extends SplineCurve {
  const HelixCurve(super.spline, this.axis);

  /// Winds round from X towards Y [turns] times while it goes up by [height],
  /// at a distance from the axis that goes from [radius] to [topRadius]
  /// (evenly; the same unless given). The other way round when [leftHand].
  factory HelixCurve.of({
    required double radius,
    double? topRadius,
    required double height,
    required double turns,
    bool leftHand = false,
    Frame3 frame = Frame3.world,
  }) {
    final all = 2 * math.pi * turns, n = (all / 0.15).ceil();
    final up = height / all, out = ((topRadius ?? radius) - radius) / all;
    final side = leftHand ? -1.0 : 1.0;
    final times = [for (var i = 0; i <= n; i++) all * i / n];
    return HelixCurve(
      BSpline.through(
        [times],
        [
          [
            for (final t in times)
              () {
                final c = math.cos(t),
                    s = math.sin(t) * side,
                    r = radius + out * t;
                final e = frame.x * c + frame.y * s;
                final f = frame.y * (c * side) - frame.x * (s * side);
                return (
                  frame.origin + e * r + frame.z * (up * t),
                  e * out + f * r + frame.z * up,
                  f * (2 * out) - e * r,
                );
              }(),
          ],
        ],
      ),
      frame,
    );
  }

  final Frame3 axis;

  @override
  HelixCurve moved(Frame3 m) =>
      HelixCurve(spline.map(m.movePoint), m.moveFrame(axis));
}

/// Where two surfaces cross, when that is no line, circle or ellipse.
///
/// Holds points along the curve; the ones between are found on demand by
/// going from a smooth guess to both surfaces, so they are exact as well.
class CrossingCurve extends Curve3 {
  CrossingCurve(this.a, this.b, this.points, {required this.closed}) {
    var t = 0.0;
    _params.add(0);
    for (var i = 1; i < points.length; i++) {
      t += (points[i] - points[i - 1]).length;
      _params.add(t);
    }
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final n = a.normal(p).cross(b.normal(p));
      final along =
          points[math.min(i + 1, points.length - 1)] -
          points[math.max(i - 1, 0)];
      _tangents.add(
        n.length < _flat || _atTip(a, p) || _atTip(b, p)
            ? CadVec3.zero
            : n.normalized() * n.dot(along).sign,
      );
    }
    // Where the surfaces touch, or at the tip of a cone, go on as from the point before.
    for (final (i, j) in [(0, 1), (points.length - 1, points.length - 2)]) {
      if (_tangents[i] != CadVec3.zero) continue;
      final chord = (points[i] - points[j]).normalized(), t = _tangents[j];
      _tangents[i] = (chord * (2 * chord.dot(t)) - t).normalized();
    }
  }

  /// Normals closer to parallel than this say nothing about the direction.
  static const _flat = 1e-6;

  final Surface a, b;

  /// Points in order; the last repeats the first when [closed]. The
  /// surfaces may touch at the ends of an open curve, and it may end at the
  /// tip of a cone, but not in between.
  final List<CadVec3> points;

  final bool closed;

  final _params = <double>[];
  final _tangents = <CadVec3>[];

  double get length => _params.last;

  /// A cone has no normal at its tip.
  static bool _atTip(Surface s, CadVec3 p) => switch (s.tip) {
    null => false,
    final tip =>
      (p - tip).length <
          1e-9 * ((s is ConeSurface ? s.radius : 0) + p.length + tip.length),
  };

  @override
  double? get period => closed ? length : null;

  /// Parameters of [points].
  List<double> get parameters => _params;

  int _segment(double t) {
    var lo = 0, hi = _params.length - 2;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_params[mid] <= t) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  double _wrap(double t) =>
      closed ? t - length * (t / length).floorToDouble() : t;

  @override
  CadVec3 at(double t) {
    t = _wrap(t);
    final i = _segment(t);
    final h = _params[i + 1] - _params[i], u = (t - _params[i]) / h;
    final p = points[i], q = points[i + 1];
    final CadVec3 guess;
    if (u <= 0 || u >= 1) {
      guess = u <= 0
          ? p + _tangents[i] * (u * h)
          : q + _tangents[i + 1] * ((u - 1) * h);
    } else {
      final u2 = u * u, u3 = u2 * u;
      guess =
          p * (2 * u3 - 3 * u2 + 1) +
          _tangents[i] * ((u3 - 2 * u2 + u) * h) +
          q * (3 * u2 - 2 * u3) +
          _tangents[i + 1] * ((u3 - u2) * h);
    }
    return ontoBoth(a, b, guess) ?? guess;
  }

  @override
  CadVec3 derivative(double t) {
    t = _wrap(t);
    final p = at(t);
    final n = a.normal(p).cross(b.normal(p)), i = _segment(t);
    if (n.length < _flat || _atTip(a, p) || _atTip(b, p)) {
      final end = t - _params[i] < _params[i + 1] - t ? i : i + 1;
      return _tangents[end];
    }
    return n.normalized() * (n.dot(_tangents[i]) < 0 ? -1.0 : 1.0);
  }

  @override
  double nearest(CadVec3 p) {
    var best = 0.0, far = double.infinity;
    for (var i = 0; i + 1 < points.length; i++) {
      final d = points[i + 1] - points[i];
      final u = ((p - points[i]).dot(d) / d.dot(d)).clamp(0.0, 1.0);
      final e = (points[i] + d * u - p).length;
      if (e < far) {
        far = e;
        best = _params[i] + u * (_params[i + 1] - _params[i]);
      }
    }
    for (var k = 0; k < 12; k++) {
      final d = derivative(best);
      final step = (p - at(best)).dot(d);
      best += step;
      if (!closed) best = best.clamp(0.0, length);
      if (step.abs() < 1e-14 * length) break;
    }
    return best;
  }

  @override
  CrossingCurve moved(Frame3 m) => CrossingCurve(a.moved(m), b.moved(m), [
    for (final p in points) m.movePoint(p),
  ], closed: closed);
}

/// The point near [p] that lies on both surfaces, or null when they are
/// parallel there or the search runs away.
CadVec3? ontoBoth(Surface a, Surface b, CadVec3 p) {
  final start = p;
  var reach = 0.0;
  for (var i = 0; i < 20; i++) {
    final da = a.distance(p), db = b.distance(p);
    final na = a.normal(p), nb = b.normal(p);
    final c = na.dot(nb), det = na.cross(nb).dot(na.cross(nb));
    if (det < 1e-14) return null;
    final u = (-da + c * db) / det, v = (-db + c * da) / det;
    final step = na * u + nb * v;
    if (i == 0) reach = 4 * step.length + 1e-9;
    p = p + step;
    if (step.length <= 1e-12 * (p.length + 1)) return p;
    if ((p - start).length > reach) return null;
  }
  return a.distance(p).abs() + b.distance(p).abs() < 1e-9 * (p.length + 1)
      ? p
      : null;
}
