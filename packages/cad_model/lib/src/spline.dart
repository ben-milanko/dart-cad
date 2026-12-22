import 'dart:math' as math;
import 'dart:typed_data';

import 'entities.dart';
import 'geometry.dart';

/// Evaluates a (possibly rational) B-spline. Without usable control points
/// it is the curve [splineThroughFitPoints] describes.
List<CadVec3> splinePoints(CadSpline s) {
  final ctrl = s.controlPoints;
  final p = s.degree;
  if (ctrl.length < 2 || s.knots.length != ctrl.length + p + 1 || p < 1) {
    if (s.fitPoints.length >= 2) return _fitCurve(s)?.sample() ?? s.fitPoints;
    return ctrl;
  }
  final knots = s.knots;
  final w = s.weights.length == ctrl.length ? s.weights : null;
  final t0 = knots[p], t1 = knots[ctrl.length];
  final samples = (ctrl.length * 10).clamp(
    16,
    math.max<int>(2000, ctrl.length * 4),
  );
  final out = List<CadVec3>.filled(samples + 1, CadVec3.zero);
  final scratch = _DeBoorScratch(p);
  var k = p;
  for (var i = 0; i <= samples; i++) {
    final t = t0 + (t1 - t0) * i / samples;
    // The span holding t: knots[k] <= t < knots[k+1], clamped to the valid
    // range.
    while (k < ctrl.length - 1 && t >= knots[k + 1]) {
      k++;
    }
    out[i] = _deBoor(t, k, p, knots, ctrl, w, scratch);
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
  int k,
  int p,
  List<double> knots,
  List<CadVec3> ctrl,
  List<double>? w,
  _DeBoorScratch s,
) {
  final n = ctrl.length;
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

/// [s], which has only fit points, with the control points and knots of the
/// curve through them, or null when it has fewer than two different ones.
///
/// CAD programs draw the cubic with continuous curvature. An end without a
/// tangent has no curvature, and a closed curve without tangents runs
/// smoothly through its start. The degree is 3 whatever the entity says.
CadSpline? splineThroughFitPoints(CadSpline s) => _fitCurve(s)?.toSpline(s);

/// [pts] without those that repeat the one before.
List<CadVec3> _distinct(List<CadVec3> pts) => [
  for (var i = 0; i < pts.length; i++)
    if (i == 0 || pts[i] != pts[i - 1]) pts[i],
];

_HermiteCurve? _fitCurve(CadSpline s) {
  final q = _distinct(s.fitPoints);
  if (q.length < 2) return null;
  CadVec3? direction(CadVec3? v) =>
      v == null || v.length < 1e-12 ? null : v.normalized();
  final start = direction(s.startTangent), end = direction(s.endTangent);
  if (s.closed && q.length > 2 && q.first != q.last) q.add(q.first);
  final periodic = s.closed && q.length > 3 && start == null && end == null;

  final n = q.length - 1;
  final chord = [for (var i = 0; i < n; i++) (q[i + 1] - q[i]).length];
  final h = switch (s.spacing) {
    CadSplineSpacing.chord => chord,
    CadSplineSpacing.squareRoot => [for (final c in chord) math.sqrt(c)],
    CadSplineSpacing.uniform => List<double>.filled(n, 1),
  };
  final u = [0.0];
  for (final step in h) {
    u.add(u.last + step);
  }
  final slope = [for (var i = 0; i < n; i++) (q[i + 1] - q[i]) * (1 / h[i])];

  // Equal second derivatives either side of each point give one equation
  // per point for the first derivatives:
  // lower * t[i-1] + diag * t[i] + upper * t[i+1] = rhs.
  final size = periodic ? n : n + 1;
  final lower = Float64List(size), diag = Float64List(size);
  final upper = Float64List(size);
  final rhs = List<CadVec3>.filled(size, CadVec3.zero);
  for (var i = periodic ? 0 : 1; i < n; i++) {
    final before = i == 0 ? n - 1 : i - 1;
    final a = h[before], b = h[i];
    // Divided by a + b to keep the numbers near one.
    lower[i] = b / (a + b);
    diag[i] = 2;
    upper[i] = a / (a + b);
    rhs[i] = (slope[before] * lower[i] + slope[i] * upper[i]) * 3;
  }
  if (periodic) {
    final t = _solveCyclic(lower, diag, upper, rhs);
    return _HermiteCurve(q, u, [...t, t.first]);
  }
  if (start != null) {
    diag[0] = 1;
    rhs[0] = start * (chord[0] / h[0]);
  } else {
    diag[0] = 2;
    upper[0] = 1;
    rhs[0] = slope[0] * 3;
  }
  if (end != null) {
    diag[n] = 1;
    rhs[n] = end * (chord[n - 1] / h[n - 1]);
  } else {
    diag[n] = 2;
    lower[n] = 1;
    rhs[n] = slope[n - 1] * 3;
  }
  return _HermiteCurve(q, u, _solve(lower, diag, upper, rhs));
}

/// Solves a tridiagonal system. Every row here is dominated by its
/// diagonal, so no pivoting is needed.
List<CadVec3> _solve(
  List<double> lower,
  List<double> diag,
  List<double> upper,
  List<CadVec3> rhs,
) {
  final n = diag.length;
  final c = Float64List(n);
  final x = [...rhs];
  c[0] = upper[0] / diag[0];
  x[0] = x[0] * (1 / diag[0]);
  for (var i = 1; i < n; i++) {
    final pivot = diag[i] - lower[i] * c[i - 1];
    c[i] = upper[i] / pivot;
    x[i] = (x[i] - x[i - 1] * lower[i]) * (1 / pivot);
  }
  for (var i = n - 2; i >= 0; i--) {
    x[i] = x[i] - x[i + 1] * c[i];
  }
  return x;
}

/// [_solve] where the first row also has the last unknown (times
/// `lower.first`) and the last row the first one (times `upper.last`), by
/// the Sherman-Morrison formula.
List<CadVec3> _solveCyclic(
  List<double> lower,
  List<double> diag,
  List<double> upper,
  List<CadVec3> rhs,
) {
  final n = diag.length;
  final gamma = -diag[0];
  final d = [...diag];
  d[0] -= gamma;
  d[n - 1] -= upper[n - 1] * lower[0] / gamma;
  final y = _solve(lower, d, upper, rhs);
  final z = _solve(lower, d, upper, [
    CadVec3(gamma, 0),
    for (var i = 1; i < n - 1; i++) CadVec3.zero,
    CadVec3(upper[n - 1], 0),
  ]);
  final ratio = lower[0] / gamma;
  final f =
      (y.first + y.last * ratio) * (1 / (1 + z.first.x + z.last.x * ratio));
  return [for (var i = 0; i < n; i++) y[i] - f * z[i].x];
}

/// A cubic between each two of [points], which it passes at the parameters
/// [u] with the derivatives [tangents], and with a continuous second
/// derivative.
class _HermiteCurve {
  _HermiteCurve(this.points, this.u, this.tangents);

  final List<CadVec3> points, tangents;
  final List<double> u;

  List<CadVec3> sample() {
    // Two points without tangents make a line.
    if (points.length == 2 &&
        (tangents[0] - tangents[1]).length < 1e-9 * tangents[0].length) {
      return points;
    }
    const steps = 16;
    final out = [points.first];
    for (var i = 0; i < points.length - 1; i++) {
      final h = u[i + 1] - u[i];
      for (var k = 1; k < steps; k++) {
        final t = k / steps, s = 1 - t;
        out.add(
          points[i] * (s * s * (1 + 2 * t)) +
              tangents[i] * (h * t * s * s) +
              points[i + 1] * (t * t * (3 - 2 * t)) -
              tangents[i + 1] * (h * t * t * s),
        );
      }
      out.add(points[i + 1]);
    }
    return out;
  }

  /// This curve as a B-spline, otherwise like [s].
  CadSpline toSpline(CadSpline s) {
    final n = points.length - 1;
    // The inner Bezier points of stretch i.
    CadVec3 near(int i) => points[i] + tangents[i] * ((u[i + 1] - u[i]) / 3);
    CadVec3 far(int i) =>
        points[i + 1] - tangents[i + 1] * ((u[i + 1] - u[i]) / 3);
    // Where the two stretches meeting at point i share one control point:
    // on the line through the inner points of either. The longer one gives
    // the smaller rounding error.
    CadVec3 shared(int i) {
      final a = u[i] - u[i - 1], b = u[i + 1] - u[i];
      return a > b
          ? far(i - 1) + (far(i - 1) - near(i - 1)) * (b / a)
          : near(i) + (near(i) - far(i)) * (a / b);
    }

    return CadSpline(
      s.props,
      degree: 3,
      knots: [
        for (var k = 0; k < 4; k++) u.first,
        for (var i = 1; i < n; i++) u[i],
        for (var k = 0; k < 4; k++) u.last,
      ],
      controlPoints: [
        points.first,
        near(0),
        for (var i = 1; i < n; i++)
          shared(i),
        far(n - 1),
        points.last,
      ],
      fitPoints: s.fitPoints,
      startTangent: s.startTangent,
      endTangent: s.endTangent,
      spacing: s.spacing,
      closed: s.closed,
    );
  }
}
