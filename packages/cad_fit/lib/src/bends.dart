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
  // How much of the axis each is beside.
  (double, double)? reach(Plate p) {
    final d = bend.into(p);
    final at = <double>[];
    var behind = 0;
    for (final r in p.regions) {
      for (final i in r.samples) {
        final e = s.at(i) - origin;
        final x = e.dot(d);
        if (x > zone) continue;
        if (x < -t * 1.5) behind++;
        at.add(e.dot(axis));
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
  final near = <(double, double, double)>[];
  for (var i = 0; i < s.length; i++) {
    final e = s.at(i) - origin;
    final z = e.dot(axis);
    if (z < low || z > high) continue;
    final x = e.dot(bend.intoA), y = e.dot(na);
    if (x * x + y * y > zone * zone) continue;
    near.add((x, y, z));
  }
  if (near.length < 30) return null;
  // Both in the plane square to the axis, with X into a and Y inwards.
  final bx = bend.intoB.dot(bend.intoA), by = bend.intoB.dot(na);
  final nx = nb.dot(bend.intoA), ny = nb.dot(na);
  final half = math.tan(bend.angle / 2);
  final cap = math.max(off, t * 0.25);

  // How far x, y is from the sheet's faces if it is bent with this radius
  // in the middle, and whether that is in the bend.
  (double, bool) miss(double x, double y, double r) {
    final cut = r * half;
    var best = double.infinity, bent = false;
    void leg(double along, double up) {
      if (along < cut) return;
      best = math.min(best, (up.abs() - t / 2).abs());
    }

    leg(x, y);
    leg(x * bx + y * by, x * nx + y * ny);
    final cx = x - cut, cy = y - r;
    if (cx <= 0 && cx * bx + cy * by <= 0) {
      final d = ((math.sqrt(cx * cx + cy * cy) - r).abs() - t / 2).abs();
      if (d < best) (best, bent) = (d, true);
    }
    return (best, bent);
  }

  final step = math.max(1, near.length ~/ 3000);
  double cost(double r) {
    var sum = 0.0, count = 0;
    for (var i = 0; i < near.length; i += step) {
      final d = math.min(cap, miss(near[i].$1, near[i].$2, r).$1) / cap;
      sum += d * d;
      count++;
    }
    return sum / count;
  }

  var best = t / 2, least = double.infinity;
  final most = math.min(zone * 0.7 / math.max(half, 0.3), t * 25);
  for (var r = t / 2; r < most; r += math.max(t * 0.1, r * 0.04)) {
    final c = cost(r);
    if (c < least) (best, least) = (r, c);
  }
  for (var d = math.max(t * 0.1, best * 0.04); d > t * 0.002; d /= 2) {
    for (final r in [best - d, best + d]) {
      if (r < t / 2) continue;
      final c = cost(r);
      if (c < least) (best, least) = (r, c);
    }
  }
  bend.radius = best - t / 2;
  bend.error = least;

  // Which of its length was seen, well away from where it becomes flat.
  final size = math.max(s.spacing * 1.5, (high - low) / 400);
  final seen = List.filled(((high - low) / size).ceil() + 1, false);
  final edge = math.min(best * bend.angle * 0.2, off);
  for (final (x, y, z) in near) {
    final (d, bent) = miss(x, y, best);
    if (!bent || d > off) continue;
    // From the lines where it starts and ends.
    final cut = best * half;
    if (cut - x < edge || cut - (x * bx + y * by) < edge) continue;
    // On the prolonged faces it would be a corner, not a bend.
    seen[((z - low) / size).floor()] = true;
  }
  final count = seen.where((v) => v).length;
  if (count < seen.length * 0.35) return null;
  // As long as what it joins: where it wasn't seen, that is a gap.
  bend.from = low;
  bend.to = high;
  return bend;
}
