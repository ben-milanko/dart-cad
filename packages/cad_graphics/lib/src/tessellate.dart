import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

const _twoPi = 2 * math.pi;

/// [sweep] as a positive angle, a full turn for zero. Not a loop: an angle
/// from a damaged file can be too large for one to end, or not a number.
double _positive(double sweep) {
  if (sweep <= 0) sweep %= _twoPi;
  return sweep == 0 || sweep.isNaN ? _twoPi : sweep;
}

/// Segments for a sweep of [sweep] radians: about 5 degrees each.
int arcSegments(double sweep) =>
    (sweep.abs() / _twoPi * 72).ceil().clamp(2, 720);

/// Segments that keep chords within [sagitta] of a curve of radius [r]:
/// never coarser than [arcSegments], and at most [max].
int fineArcSegments(double sweep, double r, double sagitta, {int max = 4000}) {
  final n = arcSegments(sweep);
  if (!(sagitta > 0) || !r.isFinite) return n;
  // sagitta = r * (1 - cos(step / 2)), about r * step^2 / 8.
  final fine = sweep.abs() * math.sqrt(r / (8 * sagitta));
  if (fine <= n) return n;
  return fine < max ? fine.ceil() : math.max(n, max);
}

/// Points on an arc in its own plane (z = [z]), from [a0] counter-clockwise
/// to [a1]. A full circle when [a1] - [a0] is 2*pi.
List<CadVec3> arcPoints(CadVec3 c, double r, double a0, double a1) {
  var sweep = _positive(a1 - a0);
  if (sweep > _twoPi) sweep = _twoPi;
  final n = arcSegments(sweep);
  final out = List<CadVec3>.filled(n + 1, c);
  for (var i = 0; i <= n; i++) {
    final a = a0 + sweep * i / n;
    out[i] = CadVec3(c.x + r * math.cos(a), c.y + r * math.sin(a), c.z);
  }
  return out;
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
  var sweep = _positive(t1 - t0);
  if (sweep > _twoPi + 1e-9) sweep = _twoPi;
  final n = arcSegments(sweep);
  // Same arithmetic as c + major * cos + minor * sin, without the
  // intermediate vectors or a growing list.
  final out = List<CadVec3>.filled(n + 1, c);
  final cx = c.x, cy = c.y, cz = c.z;
  final mx = major.x, my = major.y, mz = major.z;
  final nx = minor.x, ny = minor.y, nz = minor.z;
  for (var i = 0; i <= n; i++) {
    final t = t0 + sweep * i / n;
    final cs = math.cos(t), sn = math.sin(t);
    out[i] = CadVec3(
      cx + mx * cs + nx * sn,
      cy + my * cs + ny * sn,
      cz + mz * cs + nz * sn,
    );
  }
  return out;
}

/// The circle a polyline segment with [bulge] follows, its start angle and
/// signed sweep; null when the segment is straight.
({double cx, double cy, double r, double a0, double sweep})? bulgeArc(
  CadVec3 p0,
  CadVec3 p1,
  double bulge,
) {
  if (bulge.abs() < 1e-9) return null;
  final dx = p1.x - p0.x, dy = p1.y - p0.y;
  final chord = math.sqrt(dx * dx + dy * dy);
  if (chord < 1e-12) return null;
  final theta = 4 * math.atan(bulge); // signed included angle
  final radius = chord / (2 * math.sin(theta.abs() / 2));
  // Centre is offset from the chord midpoint perpendicular to it.
  final mx = (p0.x + p1.x) / 2, my = (p0.y + p1.y) / 2;
  final h = radius * math.cos(theta.abs() / 2);
  final sign = bulge > 0 ? 1.0 : -1.0;
  final cx = mx - sign * h * dy / chord;
  final cy = my + sign * h * dx / chord;
  final a0 = math.atan2(p0.y - cy, p0.x - cx);
  return (cx: cx, cy: cy, r: radius, a0: a0, sweep: theta);
}

/// Expands one polyline segment with [bulge] into points (excluding the
/// start point, including the end point). Chords stay within [sagitta] of
/// the curve when it is given.
List<CadVec3> bulgeSegment(
  CadVec3 p0,
  CadVec3 p1,
  double bulge, {
  double sagitta = 0,
}) {
  final arc = bulgeArc(p0, p1, bulge);
  if (arc == null) return [p1];
  final (:cx, :cy, r: radius, :a0, sweep: theta) = arc;
  final n = fineArcSegments(theta, radius, sagitta);
  final out = List<CadVec3>.filled(n, p1);
  for (var i = 1; i <= n; i++) {
    final a = a0 + theta * i / n;
    out[i - 1] = CadVec3(
      cx + radius * math.cos(a),
      cy + radius * math.sin(a),
      p0.z,
    );
  }
  return out;
}
