import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

const _twoPi = 2 * math.pi;

/// Segments for a sweep of [sweep] radians: about 5 degrees each.
int arcSegments(double sweep) =>
    (sweep.abs() / _twoPi * 72).ceil().clamp(2, 720);

/// Points on an arc in its own plane (z = [z]), from [a0] counter-clockwise
/// to [a1]. A full circle when [a1] - [a0] is 2*pi.
List<CadVec3> arcPoints(CadVec3 c, double r, double a0, double a1) {
  var sweep = a1 - a0;
  while (sweep <= 0) {
    sweep += _twoPi;
  }
  if (sweep > _twoPi) sweep = _twoPi;
  final n = arcSegments(sweep);
  return [
    for (var i = 0; i <= n; i++)
      CadVec3(
        c.x + r * math.cos(a0 + sweep * i / n),
        c.y + r * math.sin(a0 + sweep * i / n),
        c.z,
      ),
  ];
}

/// Points on an ellipse (WCS center/major axis, [normal] gives the plane).
List<CadVec3> ellipsePoints(
  CadVec3 c,
  CadVec3 major,
  double ratio,
  double t0,
  double t1,
  CadVec3 normal,
) {
  final minor = normal.normalized().cross(major) * ratio;
  var sweep = t1 - t0;
  while (sweep <= 0) {
    sweep += _twoPi;
  }
  if (sweep > _twoPi + 1e-9) sweep = _twoPi;
  final n = arcSegments(sweep);
  return [
    for (var i = 0; i <= n; i++)
      c +
          major * math.cos(t0 + sweep * i / n) +
          minor * math.sin(t0 + sweep * i / n),
  ];
}

/// Expands one polyline segment with [bulge] into points (excluding the
/// start point, including the end point).
List<CadVec3> bulgeSegment(CadVec3 p0, CadVec3 p1, double bulge) {
  if (bulge.abs() < 1e-9) return [p1];
  final dx = p1.x - p0.x, dy = p1.y - p0.y;
  final chord = math.sqrt(dx * dx + dy * dy);
  if (chord < 1e-12) return [p1];
  final theta = 4 * math.atan(bulge); // signed included angle
  final radius = chord / (2 * math.sin(theta.abs() / 2));
  // Centre is offset from the chord midpoint perpendicular to it.
  final mx = (p0.x + p1.x) / 2, my = (p0.y + p1.y) / 2;
  final h = radius * math.cos(theta.abs() / 2);
  final sign = bulge > 0 ? 1.0 : -1.0;
  final cx = mx - sign * h * dy / chord;
  final cy = my + sign * h * dx / chord;
  final a0 = math.atan2(p0.y - cy, p0.x - cx);
  final n = arcSegments(theta);
  return [
    for (var i = 1; i <= n; i++)
      CadVec3(
        cx + radius * math.cos(a0 + theta * i / n),
        cy + radius * math.sin(a0 + theta * i / n),
        p0.z,
      ),
  ];
}

/// Evaluates a (possibly rational) B-spline. Falls back to a smoothed
/// polyline through the fit points when there are no control points.
List<CadVec3> splinePoints(CadSpline s) {
  final ctrl = s.controlPoints;
  final p = s.degree;
  if (ctrl.length < 2 || s.knots.length != ctrl.length + p + 1 || p < 1) {
    if (s.fitPoints.length >= 2) return _catmullRom(s.fitPoints);
    return ctrl;
  }
  final knots = s.knots;
  final w = s.weights.length == ctrl.length ? s.weights : null;
  final t0 = knots[p], t1 = knots[ctrl.length];
  final samples = (ctrl.length * 10).clamp(16, 2000);
  final out = <CadVec3>[];
  for (var i = 0; i <= samples; i++) {
    final t = t0 + (t1 - t0) * i / samples;
    out.add(_deBoor(t, p, knots, ctrl, w));
  }
  return out;
}

CadVec3 _deBoor(
  double t,
  int p,
  List<double> knots,
  List<CadVec3> ctrl,
  List<double>? w,
) {
  final n = ctrl.length;
  // Find span k with knots[k] <= t < knots[k+1], clamped to valid range.
  var k = p;
  while (k < n - 1 && t >= knots[k + 1]) {
    k++;
  }
  final dx = List<double>.filled(p + 1, 0);
  final dy = List<double>.filled(p + 1, 0);
  final dz = List<double>.filled(p + 1, 0);
  final dw = List<double>.filled(p + 1, 1);
  for (var j = 0; j <= p; j++) {
    final idx = (j + k - p).clamp(0, n - 1);
    final weight = w?[idx] ?? 1.0;
    dx[j] = ctrl[idx].x * weight;
    dy[j] = ctrl[idx].y * weight;
    dz[j] = ctrl[idx].z * weight;
    dw[j] = weight;
  }
  for (var r = 1; r <= p; r++) {
    for (var j = p; j >= r; j--) {
      final i = j + k - p;
      final denom = knots[i + p - r + 1] - knots[i];
      final alpha = denom.abs() < 1e-12 ? 0.0 : (t - knots[i]) / denom;
      dx[j] = (1 - alpha) * dx[j - 1] + alpha * dx[j];
      dy[j] = (1 - alpha) * dy[j - 1] + alpha * dy[j];
      dz[j] = (1 - alpha) * dz[j - 1] + alpha * dz[j];
      dw[j] = (1 - alpha) * dw[j - 1] + alpha * dw[j];
    }
  }
  final ww = dw[p] == 0 ? 1.0 : dw[p];
  return CadVec3(dx[p] / ww, dy[p] / ww, dz[p] / ww);
}

List<CadVec3> _catmullRom(List<CadVec3> pts) {
  if (pts.length < 3) return pts;
  double cr(double p0, double p1, double p2, double p3, double t) {
    final t2 = t * t, t3 = t2 * t;
    return 0.5 *
        (2 * p1 +
            (-p0 + p2) * t +
            (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 +
            (-p0 + 3 * p1 - 3 * p2 + p3) * t3);
  }

  const steps = 12;
  final out = <CadVec3>[pts.first];
  for (var i = 0; i < pts.length - 1; i++) {
    final p0 = pts[i == 0 ? 0 : i - 1];
    final p1 = pts[i];
    final p2 = pts[i + 1];
    final p3 = pts[i + 2 < pts.length ? i + 2 : pts.length - 1];
    for (var k = 1; k <= steps; k++) {
      final t = k / steps;
      out.add(
        CadVec3(
          cr(p0.x, p1.x, p2.x, p3.x, t),
          cr(p0.y, p1.y, p2.y, p3.y, t),
          p1.z + (p2.z - p1.z) * t,
        ),
      );
    }
  }
  return out;
}
