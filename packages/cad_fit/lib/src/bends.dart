import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'plates.dart';
import 'samples.dart';

/// A bend between two plates.
class Bend {
  Bend._(this.a, this.b, this.origin, this.axis, this.intoA, this.intoB);

  final Plate a, b;

  /// On the line where the middles of both would meet.
  final CadVec3 origin, axis;

  /// Square to [axis], from the bend into each.
  final CadVec3 intoA, intoB;

  /// How far the sheet turns.
  double get angle => math.pi - math.acos(intoA.dot(intoB).clamp(-1.0, 1.0));

  /// Of the inside, as measured.
  late double radius;

  /// Where it starts and ends along [axis], from [origin].
  late double from, to;

  late double error;

  late int sideA, sideB;

  Plate other(Plate p) => p == a ? b : a;
  CadVec3 into(Plate p) => p == a ? intoA : intoB;

  /// The direction from [p] towards the inside of the bend.
  CadVec3 inward(Plate p) {
    final d = into(p), e = into(other(p));
    return (e - d * e.dot(d)).normalized();
  }

  double along(CadVec3 p) => (p - origin).dot(axis);
}

/// The bend that joins [a] and [b], if there is one. When it isn't known on
/// which side of what was seen the material is, both are tried; [Bend.sideA]
/// and [Bend.sideB] say which fits.
Bend? findBend(Samples s, Plate a, Plate b, double thickness, double off) {
  if (a.normal.cross(b.normal).length < 0.13) return null;
  Bend? best;
  for (final p in a.side == 0 ? const [1, -1] : [a.side]) {
    for (final q in b.side == 0 ? const [1, -1] : [b.side]) {
      final found = _between(s, a, p, b, q, thickness, off);
      if (found == null) continue;
      if (best != null && found.error >= best.error) continue;
      best = found
        ..sideA = p
        ..sideB = q;
    }
  }
  return best;
}

Bend? _between(
  Samples s,
  Plate a,
  int sideA,
  Plate b,
  int sideB,
  double t,
  double off,
) {
  final axis = a.normal.cross(b.normal).normalized();
  final pa = a.middle(sideA, t), pb = b.middle(sideB, t);
  // From the middle of a, straight towards b.
  final way = axis.cross(a.normal).normalized();
  final origin = pa + way * ((pb - pa).dot(b.normal) / way.dot(b.normal));
  CadVec3 into(Plate p, CadVec3 middle) {
    final d = axis.cross(p.normal).normalized();
    return (middle - origin).dot(d) < 0 ? d * -1 : d;
  }

  final bend = Bend._(a, b, origin, axis, into(a, pa), into(b, pb));
  final zone = t * 9;
  final pts = s.p;
  final ox = origin.x, oy = origin.y, oz = origin.z;
  final ax = axis.x, ay = axis.y, az = axis.z;
  // How much of the axis each is beside.
  (double, double)? reach(Plate p) {
    final d = bend.into(p);
    final dx0 = d.x, dy0 = d.y, dz0 = d.z;
    final at = <double>[];
    var behind = 0;
    final behindLim = -t * 1.5;
    for (final r in p.regions) {
      final samples = r.samples;
      for (var k = 0; k < samples.length; k++) {
        final o = samples[k] * 3;
        final ex = pts[o] - ox, ey = pts[o + 1] - oy, ez = pts[o + 2] - oz;
        final x = ex * dx0 + ey * dy0 + ez * dz0;
        if (x > zone) continue;
        if (x < behindLim) behind++;
        at.add(ex * ax + ey * ay + ez * az);
      }
    }
    if (at.length < 15 || behind > at.length * 0.2) return null;
    at.sort();
    return (at[at.length ~/ 100], at[at.length - 1 - at.length ~/ 100]);
  }

  final ra = reach(a), rb = reach(b);
  if (ra == null || rb == null) return null;
  final low = math.max(ra.$1, rb.$1), high = math.min(ra.$2, rb.$2);
  if (high - low < math.max(t * 2, s.spacing * 4)) return null;

  final na = bend.inward(a), nb = bend.inward(b);
  final iax = bend.intoA.x, iay = bend.intoA.y, iaz = bend.intoA.z;
  final nax = na.x, nay = na.y, naz = na.z;
  final zone2 = zone * zone;
  final nearX = <double>[], nearY = <double>[], nearZ = <double>[];
  for (var o = 0; o < pts.length; o += 3) {
    final ex = pts[o] - ox, ey = pts[o + 1] - oy, ez = pts[o + 2] - oz;
    final z = ex * ax + ey * ay + ez * az;
    if (z < low || z > high) continue;
    final x = ex * iax + ey * iay + ez * iaz;
    final y = ex * nax + ey * nay + ez * naz;
    if (x * x + y * y > zone2) continue;
    nearX.add(x);
    nearY.add(y);
    nearZ.add(z);
  }
  final nearLen = nearX.length;
  if (nearLen < 30) return null;
  // Both in the plane square to the axis, with X into a and Y inwards.
  final bx = bend.intoB.dot(bend.intoA), by = bend.intoB.dot(na);
  final nx = nb.dot(bend.intoA), ny = nb.dot(na);
  final half = math.tan(bend.angle / 2);
  final halfT = t * 0.5;
  final cap = math.max(off, t * 0.25);
  final invCap = 1.0 / cap;

  final step = math.max(1, nearLen ~/ 3000);
  double cost(double r) {
    final cut = r * half;
    var sum = 0.0, count = 0;
    for (var i = 0; i < nearLen; i += step) {
      final x = nearX[i], y = nearY[i];
      var best = double.infinity;
      if (x >= cut) {
        final d = (y.abs() - halfT).abs();
        if (d < best) best = d;
      }
      final alongB = x * bx + y * by;
      if (alongB >= cut) {
        final d = ((x * nx + y * ny).abs() - halfT).abs();
        if (d < best) best = d;
      }
      final cx = x - cut, cy = y - r;
      if (cx <= 0 && cx * bx + cy * by <= 0) {
        final d = ((math.sqrt(cx * cx + cy * cy) - r).abs() - halfT).abs();
        if (d < best) best = d;
      }
      final d = (best < cap ? best : cap) * invCap;
      sum += d * d;
      count++;
    }
    return sum / count;
  }

  var best = halfT, least = double.infinity;
  final most = math.min(zone * 0.7 / math.max(half, 0.3), t * 25);
  for (var r = halfT; r < most; r += math.max(t * 0.1, r * 0.04)) {
    final c = cost(r);
    if (c < least) (best, least) = (r, c);
  }
  for (var d = math.max(t * 0.1, best * 0.04); d > t * 0.002; d /= 2) {
    for (final r in [best - d, best + d]) {
      if (r < halfT) continue;
      final c = cost(r);
      if (c < least) (best, least) = (r, c);
    }
  }
  bend.radius = best - halfT;
  bend.error = least;

  // Which of its length was seen, well away from where it becomes flat.
  final size = math.max(s.spacing * 1.5, (high - low) / 400);
  final seen = List.filled(((high - low) / size).ceil() + 1, false);
  final edge = math.min(best * bend.angle * 0.2, off);
  final cutBest = best * half;
  for (var i = 0; i < nearLen; i++) {
    final x = nearX[i], y = nearY[i];
    final cx = x - cutBest, cy = y - best;
    if (cx > 0 || cx * bx + cy * by > 0) continue;
    final bendD = ((math.sqrt(cx * cx + cy * cy) - best).abs() - halfT).abs();
    if (bendD > off) continue;
    if (x >= cutBest && (y.abs() - halfT).abs() <= bendD) continue;
    final alongB = x * bx + y * by;
    if (alongB >= cutBest && ((x * nx + y * ny).abs() - halfT).abs() <= bendD) {
      continue;
    }
    // From the lines where it starts and ends.
    if (cutBest - x < edge || cutBest - alongB < edge) continue;
    // On the prolonged faces it would be a corner, not a bend.
    seen[((nearZ[i] - low) / size).floor()] = true;
  }
  final count = seen.where((v) => v).length;
  if (count < seen.length * 0.35) return null;
  // As long as what it joins: where it wasn't seen, that is a gap.
  bend.from = low;
  bend.to = high;
  return bend;
}
