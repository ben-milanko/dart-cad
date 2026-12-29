import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// A flat part of a scan: a floor, a wall, the side of a bracket. In the
/// coordinates of [CadScan.points], which are relative to its origin.
class ScanSurface {
  const ScanSurface({
    required this.point,
    required this.normal,
    required this.roughness,
    required this.reach,
  });

  /// In the middle of what was found.
  final CadVec3 point;

  /// Square to it, a unit vector.
  final CadVec3 normal;

  /// How far the points are off it, typically: the noise of the scanner and
  /// how flat the thing is.
  final double roughness;

  /// How far around where was asked it was followed.
  final double reach;

  /// How far [p] is above it, on the side of [normal].
  double heightOf(CadVec3 p) => (p - point).dot(normal);

  ScanSurface facing(CadVec3 way) => normal.dot(way) >= 0
      ? this
      : ScanSurface(
          point: point,
          normal: normal * -1,
          roughness: roughness,
          reach: reach,
        );
}

/// Finds the flat surface that [at], a point of [scan], is on, by the points
/// around it: more and more of them for as long as they lie in one plane, so
/// that noise averages out. Null where it isn't flat, or where there is too
/// little to tell.
ScanSurface? flatSurfaceAt(CadScan scan, CadVec3 at) {
  final (low, high) = scan.box;
  final size = (high - low).length;
  if (size == 0) return null;
  // Enough for a plane even when some of it is of something else. The
  // triangles of a drawn part are far larger than what is asked about.
  final few = scan.spacing * 6;
  var radius = math.max(
    scan.triangles == null ? few : math.min(few, size * 0.02),
    size * 1e-4,
  );
  // Around an edge or on something round it is as thick as it is wide, but
  // so is a dense scan, by its noise, until seen from further off.
  var near = _Patch();
  (CadVec3, CadVec3)? plane;
  var first = 0.0;
  for (var tries = 0; plane == null; tries++, radius *= 1.6) {
    if (tries == 8 || radius > size * (tries > 1 ? 0.1 : 1)) return null;
    near = _Patch.around(scan, at, radius);
    if (near.count < 40) continue;
    final found = _flat(near, radius);
    if (found == null) continue;
    first = near.offBy(found);
    if (first > radius * 0.12) continue;
    if ((at - found.$1).dot(found.$2).abs() > radius * 0.4) continue;
    plane = found;
  }
  radius = near.radius;
  final slack = math.max(3 * first, radius * 0.02);
  final density = near.weightWithin(plane, slack) / (radius * radius);
  var reach = radius;
  while (reach < size / 2) {
    final next = reach * 1.5;
    final patch = _Patch.around(scan, at, next);
    final more = patch.weightWithin(plane!, slack);
    final before = near.weightWithin(plane, slack);
    // Scanners see less from further away, so far from all has to be there.
    if (more - before < density * (next * next - reach * reach) * 0.15) break;
    final better = patch.plane(within: slack, of: plane);
    if (better == null || better.$2.dot(plane.$2).abs() < 0.999) break;
    plane = better;
    near = patch;
    reach = next;
  }
  return ScanSurface(
    point: plane!.$1,
    normal: plane.$2,
    roughness: near.offBy(plane, within: slack),
    reach: reach,
  );
}

/// The plane most of [near] is in.
(CadVec3, CadVec3)? _flat(_Patch near, double radius) {
  var plane = near.guess();
  for (var i = 0; i < 4 && plane != null; i++) {
    plane = near.plane(
      within: math.max(3 * near.offBy(plane), radius * 0.005),
      of: plane,
    );
  }
  return plane;
}

/// How a scan lies: which way is up from its largest level surface and
/// which way its walls or sides run.
class ScanLie {
  const ScanLie(this.floor, this.along);

  /// The lowest large surface that is about level, facing up.
  final ScanSurface floor;

  /// Level, along most of the walls; null when there are none.
  final CadVec3? along;
}

/// Finds how [scan] lies by itself, or null when nothing in it is flat.
/// What is up in it needs to be so within some 40 degrees.
ScanLie? lieOf(CadScan scan) {
  final samples = _directions(scan);
  if (samples.isEmpty) return null;
  final all = samples.fold(0.0, (sum, s) => sum + s.weight);

  // The direction most of what is about level faces.
  _Facing? best;
  var most = 0.0;
  final step = math.max(1, samples.length ~/ 300);
  final sLen = samples.length;
  final sNx = Float64List(sLen),
      sNy = Float64List(sLen),
      sNz = Float64List(sLen);
  final sW = Float64List(sLen);
  for (var i = 0; i < sLen; i++) {
    final s = samples[i];
    sNx[i] = s.normal.x;
    sNy[i] = s.normal.y;
    sNz[i] = s.normal.z;
    sW[i] = s.weight;
  }
  for (var i = 0; i < sLen; i += step) {
    final nx = sNx[i], ny = sNy[i], nz = sNz[i];
    if (nz.abs() < 0.75) continue;
    var sum = 0.0;
    for (var j = 0; j < sLen; j++) {
      final d = sNx[j] * nx + sNy[j] * ny + sNz[j] * nz;
      if (d > 0.995 || d < -0.995) sum += sW[j];
    }
    if (sum > most) (best, most) = (samples[i], sum);
  }
  if (best == null || most < all * 0.02) return null;
  final up = best.normal * (best.normal.z < 0 ? -1 : 1);

  // Floor, ceiling and tables all face that way: the lowest that is large.
  final level = [
    for (final s in samples)
      if (s.normal.dot(up).abs() > 0.99) (s.point.dot(up), s),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  final (low, high) = scan.box;
  final band = (high - low).length * 0.01;
  final heights = <double>[];
  var tallest = 0.0;
  for (var i = 0, j = 0, sum = 0.0; i < level.length; i++) {
    sum += level[i].$2.weight;
    while (level[i].$1 - level[j].$1 > band) {
      sum -= level[j++].$2.weight;
    }
    heights.add(sum);
    tallest = math.max(tallest, sum);
  }
  final i = heights.indexWhere((h) => h >= tallest * 0.5);
  if (i < 0) return null;
  // From the last band's height down, where most of it is.
  final floor = _largest(scan, [
    for (var k = i; k >= 0 && level[i].$1 - level[k].$1 <= band; k--)
      level[k].$2,
  ], up);
  if (floor == null) return null;
  return ScanLie(floor, _along(scan, samples, floor.normal, all));
}

/// The surface that goes on the furthest from any of [from], facing [way].
ScanSurface? _largest(CadScan scan, List<_Facing> from, CadVec3 way) {
  ScanSurface? best;
  const tries = 5;
  final step = math.max(1, from.length ~/ tries);
  for (var i = step ~/ 2; i < from.length; i += step) {
    final f = flatSurfaceAt(scan, from[i].point)?.facing(way);
    if (f == null || f.normal.dot(way) < 0.98) continue;
    if (best == null || f.reach > best.reach) best = f;
  }
  return best;
}

/// The level direction that most upright surfaces run in or square to.
CadVec3? _along(CadScan scan, List<_Facing> samples, CadVec3 up, double all) {
  final (x, y, _) = _axes(up);
  const bins = 180;
  final sums = Float64List(bins);
  const turn = math.pi / 2;
  for (final s in samples) {
    if (s.normal.dot(up).abs() > 0.1) continue;
    final a = math.atan2(s.normal.dot(y), s.normal.dot(x)) % turn;
    sums[(a / turn * bins).floor() % bins] += s.weight;
  }
  double around(int b) =>
      sums[(b + bins - 1) % bins] + sums[b] + sums[(b + 1) % bins];
  var best = 0;
  for (var b = 1; b < bins; b++) {
    if (around(b) > around(best)) best = b;
  }
  if (around(best) < all * 0.02) return null;
  ScanSurface? found;
  final angle = (best + 0.5) / bins * turn;
  // Small pieces are only roughly right about it, a whole wall is exact.
  for (final a in [angle, angle + turn]) {
    final way = x * math.cos(a) + y * math.sin(a);
    final wall = _largest(scan, [
      for (final s in samples)
        if (s.normal.dot(way).abs() > 0.998) s,
    ], way);
    if (wall != null && (found == null || wall.reach > found.reach)) {
      found = wall;
    }
  }
  if (found == null) return null;
  return (found.normal - up * found.normal.dot(up)).normalized();
}

/// Two directions in a level plane, and [up].
(CadVec3, CadVec3, CadVec3) _axes(CadVec3 up) {
  final n = up.normalized();
  final x = (n.x.abs() < 0.9 ? const CadVec3(1, 0) : const CadVec3(0, 1));
  final a = (x - n * x.dot(n)).normalized();
  return (a, n.cross(a), n);
}

/// Which way a bit of a scan faces, and how much of it that stands for.
typedef _Facing = ({CadVec3 point, CadVec3 normal, double weight});

/// A few thousand of those from all over [scan], by area.
List<_Facing> _directions(CadScan scan) {
  final p = scan.points;
  final out = <_Facing>[];
  if (scan.triangles case final t?) {
    final n = t.length ~/ 3;
    // Any few of them would miss the large ones.
    final step = math.max(1, n ~/ 200000);
    final kept = (n + step - 1) ~/ step;
    final px = Float64List(kept),
        py = Float64List(kept),
        pz = Float64List(kept);
    final nx = Float64List(kept),
        ny = Float64List(kept),
        nz = Float64List(kept);
    final wt = Float64List(kept);
    var count = 0;
    var total = 0.0;
    for (var i = 0, ti = 0; i < n; i += step, ti += step * 3) {
      final a = t[ti] * 3, b = t[ti + 1] * 3, c = t[ti + 2] * 3;
      final ax = p[a], ay = p[a + 1], az = p[a + 2];
      final bx = p[b], by = p[b + 1], bz = p[b + 2];
      final cx = p[c], cy = p[c + 1], cz = p[c + 2];
      final ux = bx - ax, uy = by - ay, uz = bz - az;
      final vx = cx - ax, vy = cy - ay, vz = cz - az;
      final mx = uy * vz - uz * vy;
      final my = uz * vx - ux * vz;
      final mz = ux * vy - uy * vx;
      final l = math.sqrt(mx * mx + my * my + mz * mz);
      if (l == 0) continue;
      final invL = 1.0 / l;
      final w = l * 0.5;
      px[count] = (ax + bx + cx) * (1 / 3);
      py[count] = (ay + by + cy) * (1 / 3);
      pz[count] = (az + bz + cz) * (1 / 3);
      nx[count] = mx * invL;
      ny[count] = my * invL;
      nz[count] = mz * invL;
      wt[count] = w;
      total += w;
      count++;
    }
    final share = total / 6000;
    var due = 0.0;
    for (var i = 0; i < count; i++) {
      due += wt[i];
      if (due < share) continue;
      out.add((
        point: CadVec3(px[i], py[i], pz[i]),
        normal: CadVec3(nx[i], ny[i], nz[i]),
        weight: due,
      ));
      due = 0;
    }
    return out;
  }
  // Of points alone: by the plane of those around some in every cell.
  final cells = scan.cells;
  final each = math.max(1, 4000 ~/ math.max(1, cells.length));
  final reach = scan.spacing * 5;
  final reach2 = reach * reach;
  final patch = _Patch();
  for (final c in cells) {
    final n = c.end - c.start;
    if (n < 20) continue;
    final of = math.min(each, n);
    final d = c.high - c.low;
    final area = math.max(d.x * d.y, math.max(d.y * d.z, d.z * d.x));
    final wCell = area / of;
    for (var k = 0; k < of; k++) {
      final fo = (c.start + k) * 3;
      final fx = p[fo], fy = p[fo + 1], fz = p[fo + 2];
      patch.clear();
      for (var o = c.start * 3, end = c.end * 3; o < end; o += 3) {
        final qx = p[o], qy = p[o + 1], qz = p[o + 2];
        final x = qx - fx, y = qy - fy, z = qz - fz;
        if (x * x + y * y + z * z < reach2) {
          patch.add(qx, qy, qz, 1);
        }
      }
      if (patch.count < 12) continue;
      final plane = patch.plane();
      if (plane == null || patch.offBy(plane) > reach * 0.2) continue;
      // Each cell has as much as it has of the surface.
      out.add((point: CadVec3(fx, fy, fz), normal: plane.$2, weight: wCell));
    }
  }
  return out;
}

/// Points of a scan near each other, with how much of it each stands for.
class _Patch {
  _Patch([this.radius = 0]);

  factory _Patch.around(CadScan scan, CadVec3 at, double radius) {
    final patch = _Patch(radius);
    final p = scan.points, t = scan.triangles;
    final r2 = radius * radius;
    final atX = at.x, atY = at.y, atZ = at.z;

    final cells = [
      for (final c in scan.cells)
        if (_away2(c, atX, atY, atZ) <= r2) c,
    ];
    if (t != null) {
      final step = radius / 10;
      final all = cells.fold(0, (n, c) => n + c.lastTriangle - c.firstTriangle);
      final each = math.max(1, all ~/ _most);
      for (final c in cells) {
        final last = c.lastTriangle * 3;
        for (var i = c.firstTriangle * 3; i < last; i += 3 * each) {
          _spreadInto(
            patch,
            p,
            t[i] * 3,
            t[i + 1] * 3,
            t[i + 2] * 3,
            step,
            atX,
            atY,
            atZ,
            radius,
            r2,
            each,
          );
        }
      }
      return patch;
    }
    // Any first part of a cell is a thinner version of it.
    final all = cells.fold(0, (n, c) => n + c.end - c.start);
    final share = all > _most ? _most / all : 1.0;
    final invShare = 1.0 / share;
    for (final c in cells) {
      final end = (c.start + ((c.end - c.start) * share).ceil()) * 3;
      for (var i = c.start * 3; i < end; i += 3) {
        final qx = p[i], qy = p[i + 1], qz = p[i + 2];
        final dx = qx - atX, dy = qy - atY, dz = qz - atZ;
        if (dx * dx + dy * dy + dz * dz <= r2) {
          patch.add(qx, qy, qz, invShare);
        }
      }
    }
    return patch;
  }

  final double radius;

  /// More points than this say nothing new about a plane.
  static const _most = 60000;

  Float64List _xyz = Float64List(384);
  Float64List _weights = Float64List(128);
  int _count = 0;

  int get count => _count;

  void clear() => _count = 0;

  void add(double x, double y, double z, double weight) {
    final c = _count;
    if (c == _weights.length) {
      final cap = c * 2;
      _xyz = Float64List(cap * 3)..setRange(0, c * 3, _xyz);
      _weights = Float64List(cap)..setRange(0, c, _weights);
    }
    final o = c * 3;
    _xyz[o] = x;
    _xyz[o + 1] = y;
    _xyz[o + 2] = z;
    _weights[c] = weight;
    _count = c + 1;
  }

  static double _away2(CadScanCell c, double px, double py, double pz) {
    final a = c.low, b = c.high;
    final dx = px < a.x ? a.x - px : (px > b.x ? px - b.x : 0.0);
    final dy = py < a.y ? a.y - py : (py > b.y ? py - b.y : 0.0);
    final dz = pz < a.z ? a.z - pz : (pz > b.z ? pz - b.z : 0.0);
    return dx * dx + dy * dy + dz * dz;
  }

  /// The points of an even grid on a triangle, [step] apart at most, that can
  /// be within [radius] of [at].
  static void _spreadInto(
    _Patch patch,
    Float32List p,
    int a,
    int b,
    int c,
    double step,
    double atX,
    double atY,
    double atZ,
    double radius,
    double r2,
    int each,
  ) {
    final ax = p[a], ay = p[a + 1], az = p[a + 2];
    final bx0 = p[b], by0 = p[b + 1], bz0 = p[b + 2];
    final cx0 = p[c], cy0 = p[c + 1], cz0 = p[c + 2];
    // Fast AABB-vs-sphere rejection before cross products and square roots.
    final minX = ax < bx0 ? (ax < cx0 ? ax : cx0) : (bx0 < cx0 ? bx0 : cx0);
    if (minX > atX + radius) return;
    final maxX = ax > bx0 ? (ax > cx0 ? ax : cx0) : (bx0 > cx0 ? bx0 : cx0);
    if (maxX < atX - radius) return;
    final minY = ay < by0 ? (ay < cy0 ? ay : cy0) : (by0 < cy0 ? by0 : cy0);
    if (minY > atY + radius) return;
    final maxY = ay > by0 ? (ay > cy0 ? ay : cy0) : (by0 > cy0 ? by0 : cy0);
    if (maxY < atY - radius) return;
    final minZ = az < bz0 ? (az < cz0 ? az : cz0) : (bz0 < cz0 ? bz0 : cz0);
    if (minZ > atZ + radius) return;
    final maxZ = az > bz0 ? (az > cz0 ? az : cz0) : (bz0 > cz0 ? bz0 : cz0);
    if (maxZ < atZ - radius) return;

    final ux = bx0 - ax, uy = by0 - ay, uz = bz0 - az;
    final vx = cx0 - ax, vy = cy0 - ay, vz = cz0 - az;
    final mx = uy * vz - uz * vy;
    final my = uz * vx - ux * vz;
    final mz = ux * vy - uy * vx;
    final twice2 = mx * mx + my * my + mz * mz;
    if (twice2 == 0) return;
    final twice = math.sqrt(twice2);
    final dx = atX - ax, dy = atY - ay, dz = atZ - az;
    if ((dx * mx + dy * my + dz * mz).abs() > radius * twice) return;
    final ul2 = ux * ux + uy * uy + uz * uz;
    final vl2 = vx * vx + vy * vy + vz * vz;
    final wux = vx - ux, wuy = vy - uy, wuz = vz - uz;
    final wl2 = wux * wux + wuy * wuy + wuz * wuz;
    final longest2 = ul2 > vl2
        ? (ul2 > wl2 ? ul2 : wl2)
        : (vl2 > wl2 ? vl2 : wl2);
    // Fast path for triangles smaller than one grid step (n == 1): emit centroid.
    if (longest2 <= step * step) {
      final qx = (ax + bx0 + cx0) * (1.0 / 3.0);
      final qy = (ay + by0 + cy0) * (1.0 / 3.0);
      final qz = (az + bz0 + cz0) * (1.0 / 3.0);
      final ex = qx - atX, ey = qy - atY, ez = qz - atZ;
      if (ex * ex + ey * ey + ez * ez <= r2) {
        patch.add(qx, qy, qz, twice * 0.5 * each);
      }
      return;
    }
    final ul = math.sqrt(ul2), vl = math.sqrt(vl2);
    final longest = math.sqrt(longest2);
    final n = math.min(400, (longest / step).ceil());
    // How far along both sides the ball reaches.
    final invTwice2 = 1.0 / twice2;
    final dvx = dy * vz - dz * vy,
        dvy = dz * vx - dx * vz,
        dvz = dx * vy - dy * vx;
    final udx = uy * dz - uz * dy,
        udy = uz * dx - ux * dz,
        udz = ux * dy - uy * dx;
    final s0 = (dvx * mx + dvy * my + dvz * mz) * invTwice2;
    final r0 = (udx * mx + udy * my + udz * mz) * invTwice2;
    final invTwice = 1.0 / twice;
    final ds = radius * vl * invTwice, dr = radius * ul * invTwice;
    // The middles of the small triangles it splits into.
    final weight = twice * 0.5 / (n * n) * each;
    final invN = 1.0 / n;
    for (var pass = 0; pass < 2; pass++) {
      final third = pass == 0 ? (1.0 / 3.0) : (2.0 / 3.0);
      final limOff = pass == 0 ? 1 : 2;
      final first = ((s0 - ds) * n - third).ceil().clamp(0, n);
      final last = ((s0 + ds) * n - third).floor().clamp(-1, n - 1);
      final fromBase = ((r0 - dr) * n - third).ceil().clamp(0, n);
      final toBase = ((r0 + dr) * n - third).floor();
      for (var i = first; i <= last; i++) {
        final s = (i + third) * invN;
        final bx = ax + ux * s, by = ay + uy * s, bz = az + uz * s;
        final to = math.min(toBase, n - i - limOff);
        for (var k = fromBase; k <= to; k++) {
          final r = (k + third) * invN;
          final qx = bx + vx * r, qy = by + vy * r, qz = bz + vz * r;
          final ex = qx - atX, ey = qy - atY, ez = qz - atZ;
          if (ex * ex + ey * ey + ez * ez <= r2) {
            patch.add(qx, qy, qz, weight);
          }
        }
      }
    }
  }

  static Float64List _medianBuf = Float64List(512);

  /// How far the points are off [plane], typically; only of those [within]
  /// that.
  double offBy((CadVec3, CadVec3) plane, {double? within}) {
    final (o, n) = plane;
    final ox = o.x, oy = o.y, oz = o.z;
    final nx = n.x, ny = n.y, nz = n.z;
    // The middle one of a few thousand is as good.
    final step = math.max(1, _count ~/ 5000);
    final stride = 3 * step;
    final len = _count * 3;
    final maxOut = (_count + step - 1) ~/ step;
    if (_medianBuf.length < maxOut) _medianBuf = Float64List(maxOut * 2);
    final buf = _medianBuf;
    final xyz = _xyz;
    var k = 0;
    if (within == null) {
      for (var i = 0; i < len; i += stride) {
        final d =
            (xyz[i] - ox) * nx +
            (xyz[i + 1] - oy) * ny +
            (xyz[i + 2] - oz) * nz;
        buf[k++] = d < 0 ? -d : d;
      }
    } else {
      for (var i = 0; i < len; i += stride) {
        final raw =
            (xyz[i] - ox) * nx +
            (xyz[i + 1] - oy) * ny +
            (xyz[i + 2] - oz) * nz;
        final d = raw < 0 ? -raw : raw;
        if (d <= within) buf[k++] = d;
      }
    }
    if (k == 0) return 0;
    // As a standard deviation, which strays don't change.
    return _quickSelect(buf, k, k >> 1) * 1.4826;
  }

  static double _quickSelect(Float64List d, int n, int k) {
    var lo = 0, hi = n - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      final a = d[lo], b = d[mid], c = d[hi];
      final pivot = a < b
          ? (b < c ? b : (a < c ? c : a))
          : (a < c ? a : (b < c ? c : b));
      var lt = lo, i = lo, gt = hi;
      while (i <= gt) {
        final v = d[i];
        if (v < pivot) {
          d[i] = d[lt];
          d[lt] = v;
          lt++;
          i++;
        } else if (v > pivot) {
          d[i] = d[gt];
          d[gt] = v;
          gt--;
        } else {
          i++;
        }
      }
      if (k < lt) {
        hi = lt - 1;
      } else if (k > gt) {
        lo = gt + 1;
      } else {
        return pivot;
      }
    }
    return d[lo];
  }

  double weightWithin((CadVec3, CadVec3) plane, double within) {
    final (o, n) = plane;
    final ox = o.x, oy = o.y, oz = o.z;
    final nx = n.x, ny = n.y, nz = n.z;
    final xyz = _xyz, weights = _weights;
    final len = _count * 3;
    var sum = 0.0;
    for (var i = 0, wi = 0; i < len; i += 3, wi++) {
      final d =
          (xyz[i] - ox) * nx + (xyz[i + 1] - oy) * ny + (xyz[i + 2] - oz) * nz;
      if (d <= within && d >= -within) sum += weights[wi];
    }
    return sum;
  }

  /// A plane that at least half of the points are near, whatever the rest are
  /// of: the best of some through three of them.
  (CadVec3, CadVec3)? guess() {
    CadVec3 at(int i) => CadVec3(_xyz[i * 3], _xyz[i * 3 + 1], _xyz[i * 3 + 2]);
    final n = count;
    final few = _Patch();
    for (var i = 0; i < n; i += math.max(1, n ~/ 300)) {
      few.add(_xyz[i * 3], _xyz[i * 3 + 1], _xyz[i * 3 + 2], 1);
    }
    (CadVec3, CadVec3)? best;
    var least = double.infinity;
    // The same every time, so that the same click gives the same plane.
    var seed = 12345;
    int next() => (seed = seed * 16807 % 2147483647) % n;
    for (var i = 0; i < 60; i++) {
      final a = at(next()), u = at(next()) - a, v = at(next()) - a;
      final m = u.cross(v);
      if (m.length <= u.length * v.length * 0.2) continue;
      final plane = (a, m.normalized());
      final off = few.offBy(plane);
      if (off < least) (best, least) = (plane, off);
    }
    return best;
  }

  /// The middle and the normal of the plane nearest to all the points, or to
  /// those [within] some distance of the plane [of].
  (CadVec3, CadVec3)? plane({double? within, (CadVec3, CadVec3)? of}) {
    var sx = 0.0, sy = 0.0, sz = 0.0, sum = 0.0;
    var n = 0;
    final xyz = _xyz, weights = _weights;
    final len = _count * 3;
    if (within == null || of == null) {
      for (var i = 0, wi = 0; i < len; i += 3, wi++) {
        final w = weights[wi];
        sx += xyz[i] * w;
        sy += xyz[i + 1] * w;
        sz += xyz[i + 2] * w;
        sum += w;
        n++;
      }
      if (n < 3 || sum == 0) return null;
      final cx = sx / sum, cy = sy / sum, cz = sz / sum;
      var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
      for (var i = 0, wi = 0; i < len; i += 3, wi++) {
        final w = weights[wi];
        final x = xyz[i] - cx, y = xyz[i + 1] - cy, z = xyz[i + 2] - cz;
        final wx = w * x, wy = w * y;
        xx += wx * x;
        xy += wx * y;
        xz += wx * z;
        yy += wy * y;
        yz += wy * z;
        zz += w * z * z;
      }
      final normal = _least(xx, xy, xz, yy, yz, zz);
      return normal == null ? null : (CadVec3(cx, cy, cz), normal);
    }
    final (o, m) = of;
    final ox = o.x, oy = o.y, oz = o.z;
    final mx = m.x, my = m.y, mz = m.z;
    final tol = within + 1e-7 * (1 + o.length);
    for (var i = 0, wi = 0; i < len; i += 3, wi++) {
      final d =
          (xyz[i] - ox) * mx + (xyz[i + 1] - oy) * my + (xyz[i + 2] - oz) * mz;
      if (d > tol || d < -tol) continue;
      final w = weights[wi];
      sx += xyz[i] * w;
      sy += xyz[i + 1] * w;
      sz += xyz[i + 2] * w;
      sum += w;
      n++;
    }
    if (n < 3 || sum == 0) return null;
    final cx = sx / sum, cy = sy / sum, cz = sz / sum;
    var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
    for (var i = 0, wi = 0; i < len; i += 3, wi++) {
      final px = xyz[i], py = xyz[i + 1], pz = xyz[i + 2];
      final d = (px - ox) * mx + (py - oy) * my + (pz - oz) * mz;
      if (d > tol || d < -tol) continue;
      final w = weights[wi];
      final x = px - cx, y = py - cy, z = pz - cz;
      final wx = w * x, wy = w * y;
      xx += wx * x;
      xy += wx * y;
      xz += wx * z;
      yy += wy * y;
      yz += wy * z;
      zz += w * z * z;
    }
    final normal = _least(xx, xy, xz, yy, yz, zz);
    return normal == null ? null : (CadVec3(cx, cy, cz), normal);
  }

  /// The direction in which a symmetric matrix stretches least, or null when
  /// that could be more than one, as for points in a line.
  static CadVec3? _least(
    double a00,
    double a01,
    double a02,
    double a11,
    double a12,
    double a22,
  ) {
    var v00 = 1.0, v01 = 0.0, v02 = 0.0;
    var v10 = 0.0, v11 = 1.0, v12 = 0.0;
    var v20 = 0.0, v21 = 0.0, v22 = 1.0;
    // Jacobi: turn away what isn't on the diagonal, until nothing is.
    for (var sweep = 0; sweep < 30; sweep++) {
      final off = a01.abs() + a02.abs() + a12.abs();
      final on = a00.abs() + a11.abs() + a22.abs();
      if (off <= on * 1e-15) break;
      if (a01 != 0) {
        final theta = (a11 - a00) / (2 * a01);
        final t =
            (theta < 0 ? -1.0 : 1.0) /
            (theta.abs() + math.sqrt(theta * theta + 1));
        final c = 1.0 / math.sqrt(t * t + 1), s = t * c;
        final n00 = c * c * a00 - 2 * s * c * a01 + s * s * a11;
        final n11 = s * s * a00 + 2 * s * c * a01 + c * c * a11;
        final n02 = c * a02 - s * a12;
        final n12 = s * a02 + c * a12;
        a00 = n00;
        a11 = n11;
        a01 = 0.0;
        a02 = n02;
        a12 = n12;
        final x0 = v00, y0 = v01;
        v00 = c * x0 - s * y0;
        v01 = s * x0 + c * y0;
        final x1 = v10, y1 = v11;
        v10 = c * x1 - s * y1;
        v11 = s * x1 + c * y1;
        final x2 = v20, y2 = v21;
        v20 = c * x2 - s * y2;
        v21 = s * x2 + c * y2;
      }
      if (a02 != 0) {
        final theta = (a22 - a00) / (2 * a02);
        final t =
            (theta < 0 ? -1.0 : 1.0) /
            (theta.abs() + math.sqrt(theta * theta + 1));
        final c = 1.0 / math.sqrt(t * t + 1), s = t * c;
        final n00 = c * c * a00 - 2 * s * c * a02 + s * s * a22;
        final n22 = s * s * a00 + 2 * s * c * a02 + c * c * a22;
        final n01 = c * a01 - s * a12;
        final n12 = s * a01 + c * a12;
        a00 = n00;
        a22 = n22;
        a02 = 0.0;
        a01 = n01;
        a12 = n12;
        final x0 = v00, y0 = v02;
        v00 = c * x0 - s * y0;
        v02 = s * x0 + c * y0;
        final x1 = v10, y1 = v12;
        v10 = c * x1 - s * y1;
        v12 = s * x1 + c * y1;
        final x2 = v20, y2 = v22;
        v20 = c * x2 - s * y2;
        v22 = s * x2 + c * y2;
      }
      if (a12 != 0) {
        final theta = (a22 - a11) / (2 * a12);
        final t =
            (theta < 0 ? -1.0 : 1.0) /
            (theta.abs() + math.sqrt(theta * theta + 1));
        final c = 1.0 / math.sqrt(t * t + 1), s = t * c;
        final n11 = c * c * a11 - 2 * s * c * a12 + s * s * a22;
        final n22 = s * s * a11 + 2 * s * c * a12 + c * c * a22;
        final n01 = c * a01 - s * a02;
        final n02 = s * a01 + c * a02;
        a11 = n11;
        a22 = n22;
        a12 = 0.0;
        a01 = n01;
        a02 = n02;
        final x0 = v01, y0 = v02;
        v01 = c * x0 - s * y0;
        v02 = s * x0 + c * y0;
        final x1 = v11, y1 = v12;
        v11 = c * x1 - s * y1;
        v12 = s * x1 + c * y1;
        final x2 = v21, y2 = v22;
        v21 = c * x2 - s * y2;
        v22 = s * x2 + c * y2;
      }
    }
    // Sort 3 eigenvalues (min, mid, max) without allocating a list.
    double eMin, eMid, eMax;
    double rx, ry, rz;
    if (a00 <= a11 && a00 <= a22) {
      eMin = a00;
      rx = v00;
      ry = v10;
      rz = v20;
      if (a11 <= a22) {
        eMid = a11;
        eMax = a22;
      } else {
        eMid = a22;
        eMax = a11;
      }
    } else if (a11 <= a22) {
      eMin = a11;
      rx = v01;
      ry = v11;
      rz = v21;
      if (a00 <= a22) {
        eMid = a00;
        eMax = a22;
      } else {
        eMid = a22;
        eMax = a00;
      }
    } else {
      eMin = a22;
      rx = v02;
      ry = v12;
      rz = v22;
      if (a00 <= a11) {
        eMid = a00;
        eMax = a11;
      } else {
        eMid = a11;
        eMax = a00;
      }
    }
    if (eMid <= eMax * 1e-9 || eMin.isNaN) return null;
    return CadVec3(rx, ry, rz).normalized();
  }
}
