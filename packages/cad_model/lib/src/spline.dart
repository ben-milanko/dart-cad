import 'dart:typed_data';

import 'entities.dart';
import 'geometry.dart';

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
  final out = List<CadVec3>.filled(samples + 1, CadVec3.zero);
  final scratch = _DeBoorScratch(p);
  for (var i = 0; i <= samples; i++) {
    final t = t0 + (t1 - t0) * i / samples;
    out[i] = _deBoor(t, p, knots, ctrl, w, scratch);
  }
  return out;
}

/// Working arrays for [_deBoor], reused across the samples of a spline.
class _DeBoorScratch {
  _DeBoorScratch(int p)
    : dx = Float64List(p + 1),
      dy = Float64List(p + 1),
      dz = Float64List(p + 1),
      dw = Float64List(p + 1);
  final Float64List dx, dy, dz, dw;
}

CadVec3 _deBoor(
  double t,
  int p,
  List<double> knots,
  List<CadVec3> ctrl,
  List<double>? w,
  _DeBoorScratch s,
) {
  final n = ctrl.length;
  // Find span k with knots[k] <= t < knots[k+1], clamped to valid range.
  var k = p;
  while (k < n - 1 && t >= knots[k + 1]) {
    k++;
  }
  final dx = s.dx, dy = s.dy, dz = s.dz, dw = s.dw;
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
