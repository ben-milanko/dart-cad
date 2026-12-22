import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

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
    // Which way the surfaces' normals make the curve run.
    final along = points[1] - points[0];
    final n = a.normal(points[0]).cross(b.normal(points[0]));
    final flip = n.dot(along) < 0 ? -1.0 : 1.0;
    for (final p in points) {
      _tangents.add(a.normal(p).cross(b.normal(p)).normalized() * flip);
    }
  }

  final Surface a, b;

  /// Points in order; the last repeats the first when [closed].
  final List<CadVec3> points;

  final bool closed;

  final _params = <double>[];
  final _tangents = <CadVec3>[];

  double get length => _params.last;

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
    final n = a.normal(p).cross(b.normal(p)).normalized();
    return n.dot(_tangents[_segment(t)]) < 0 ? n * -1 : n;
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
