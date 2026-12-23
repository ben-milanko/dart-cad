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
  for (var i = 0; i < samples.length; i += step) {
    final n = samples[i].normal;
    if (n.z.abs() < 0.75) continue;
    var sum = 0.0;
    for (final s in samples) {
      if (s.normal.dot(n).abs() > 0.995) sum += s.weight;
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
  CadVec3 at(int i) => CadVec3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
  final out = <_Facing>[];
  if (scan.triangles case final t?) {
    final n = t.length ~/ 3;
    // Any few of them would miss the large ones.
    final step = math.max(1, n ~/ 200000);
    final all = <_Facing>[];
    for (var i = 0; i < n; i += step) {
      final a = at(t[i * 3]), b = at(t[i * 3 + 1]), c = at(t[i * 3 + 2]);
      final v = (b - a).cross(c - a);
      final l = v.length;
      if (l == 0) continue;
      all.add((
        point: (a + b + c) * (1 / 3),
        normal: v * (1 / l),
        weight: l / 2,
      ));
    }
    final total = all.fold(0.0, (s, f) => s + f.weight);
    final share = total / 6000;
    var due = 0.0;
    for (final f in all) {
      due += f.weight;
      if (due < share) continue;
      out.add((point: f.point, normal: f.normal, weight: due));
      due = 0;
    }
    return out;
  }
  // Of points alone: by the plane of those around some in every cell.
  final cells = scan.cells;
  final each = math.max(1, 4000 ~/ math.max(1, cells.length));
  final reach = scan.spacing * 5;
  for (final c in cells) {
    final n = c.end - c.start;
    if (n < 20) continue;
    final of = math.min(each, n);
    for (var k = 0; k < of; k++) {
      final from = at(c.start + k);
      final patch = _Patch();
      for (var i = c.start; i < c.end; i++) {
        final x = p[i * 3] - from.x, y = p[i * 3 + 1] - from.y;
        final z = p[i * 3 + 2] - from.z;
        if (x * x + y * y + z * z < reach * reach) {
          patch.add(p[i * 3], p[i * 3 + 1], p[i * 3 + 2], 1);
        }
      }
      if (patch.count < 12) continue;
      final plane = patch.plane();
      if (plane == null || patch.offBy(plane) > reach * 0.2) continue;
      // Each cell has as much as it has of the surface.
      final d = c.high - c.low;
      final area = math.max(d.x * d.y, math.max(d.y * d.z, d.z * d.x));
      out.add((point: from, normal: plane.$2, weight: area / of));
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
    bool inside(double x, double y, double z) {
      final dx = x - at.x, dy = y - at.y, dz = z - at.z;
      return dx * dx + dy * dy + dz * dz <= r2;
    }

    final cells = [
      for (final c in scan.cells)
        if (_away(c, at) <= radius) c,
    ];
    if (t != null) {
      final step = radius / 10;
      final all = cells.fold(0, (n, c) => n + c.lastTriangle - c.firstTriangle);
      final each = math.max(1, all ~/ _most);
      for (final c in cells) {
        final last = c.lastTriangle * 3;
        for (var i = c.firstTriangle * 3; i < last; i += 3 * each) {
          _spread(p, t[i] * 3, t[i + 1] * 3, t[i + 2] * 3, step, at, radius, (
            x,
            y,
            z,
            w,
          ) {
            if (inside(x, y, z)) patch.add(x, y, z, w * each);
          });
        }
      }
      return patch;
    }
    // Any first part of a cell is a thinner version of it.
    final all = cells.fold(0, (n, c) => n + c.end - c.start);
    final share = all > _most ? _most / all : 1.0;
    for (final c in cells) {
      final end = c.start + ((c.end - c.start) * share).ceil();
      for (var i = c.start * 3; i < end * 3; i += 3) {
        if (inside(p[i], p[i + 1], p[i + 2])) {
          patch.add(p[i], p[i + 1], p[i + 2], 1 / share);
        }
      }
    }
    return patch;
  }

  final double radius;

  /// More points than this say nothing new about a plane.
  static const _most = 60000;

  final _xyz = <double>[];
  final _weights = <double>[];

  int get count => _weights.length;

  void add(double x, double y, double z, double weight) {
    _xyz
      ..add(x)
      ..add(y)
      ..add(z);
    _weights.add(weight);
  }

  static double _away(CadScanCell c, CadVec3 p) {
    double axis(double v, double a, double b) =>
        v < a ? a - v : (v > b ? v - b : 0);
    final a = c.low, b = c.high;
    return CadVec3(
      axis(p.x, a.x, b.x),
      axis(p.y, a.y, b.y),
      axis(p.z, a.z, b.z),
    ).length;
  }

  /// The points of an even grid on a triangle, [step] apart at most, that can
  /// be within [radius] of [at].
  static void _spread(
    Float32List p,
    int a,
    int b,
    int c,
    double step,
    CadVec3 at,
    double radius,
    void Function(double x, double y, double z, double weight) add,
  ) {
    final u = CadVec3(p[b] - p[a], p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]);
    final v = CadVec3(p[c] - p[a], p[c + 1] - p[a + 1], p[c + 2] - p[a + 2]);
    final m = u.cross(v);
    final twice = m.length;
    if (twice == 0) return;
    final d = at - CadVec3(p[a], p[a + 1], p[a + 2]);
    if (d.dot(m).abs() > radius * twice) return;
    final ul = u.length, vl = v.length;
    final longest = math.max(math.max(ul, vl), (v - u).length);
    final n = math.min(400, (longest / step).ceil());
    // How far along both sides the ball reaches.
    final s0 = d.cross(v).dot(m) / (twice * twice);
    final r0 = u.cross(d).dot(m) / (twice * twice);
    final ds = radius * vl / twice, dr = radius * ul / twice;
    // The middles of the small triangles it splits into.
    final weight = twice / 2 / (n * n);
    for (final third in [1 / 3, 2 / 3]) {
      final first = ((s0 - ds) * n - third).ceil().clamp(0, n);
      final last = ((s0 + ds) * n - third).floor().clamp(-1, n - 1);
      for (var i = first; i <= last; i++) {
        final s = (i + third) / n;
        final from = ((r0 - dr) * n - third).ceil().clamp(0, n);
        final to = math.min(
          ((r0 + dr) * n - third).floor(),
          n - i - (third < 0.5 ? 1 : 2),
        );
        for (var k = from; k <= to; k++) {
          final r = (k + third) / n;
          add(
            p[a] + u.x * s + v.x * r,
            p[a + 1] + u.y * s + v.y * r,
            p[a + 2] + u.z * s + v.z * r,
            weight,
          );
        }
      }
    }
  }

  /// How far the points are off [plane], typically; only of those [within]
  /// that.
  double offBy((CadVec3, CadVec3) plane, {double? within}) {
    final (o, n) = plane;
    final all = <double>[];
    // The middle one of a few thousand is as good.
    final step = math.max(1, count ~/ 5000);
    for (var i = 0; i < _xyz.length; i += 3 * step) {
      final d =
          ((_xyz[i] - o.x) * n.x +
                  (_xyz[i + 1] - o.y) * n.y +
                  (_xyz[i + 2] - o.z) * n.z)
              .abs();
      if (within == null || d <= within) all.add(d);
    }
    if (all.isEmpty) return 0;
    all.sort();
    // As a standard deviation, which strays don't change.
    return all[all.length ~/ 2] * 1.4826;
  }

  double weightWithin((CadVec3, CadVec3) plane, double within) {
    final (o, n) = plane;
    var sum = 0.0;
    for (var i = 0; i < _xyz.length; i += 3) {
      final d =
          (_xyz[i] - o.x) * n.x +
          (_xyz[i + 1] - o.y) * n.y +
          (_xyz[i + 2] - o.z) * n.z;
      if (d.abs() <= within) sum += _weights[i ~/ 3];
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
    final keep = within == null || of == null
        ? null
        : (int i) {
            final (o, m) = of;
            // Of an exact plane too.
            return ((_xyz[i] - o.x) * m.x +
                        (_xyz[i + 1] - o.y) * m.y +
                        (_xyz[i + 2] - o.z) * m.z)
                    .abs() <=
                within + 1e-7 * (1 + o.length);
          };
    for (var i = 0; i < _xyz.length; i += 3) {
      if (keep != null && !keep(i)) continue;
      final w = _weights[i ~/ 3];
      sx += _xyz[i] * w;
      sy += _xyz[i + 1] * w;
      sz += _xyz[i + 2] * w;
      sum += w;
      n++;
    }
    if (n < 3 || sum == 0) return null;
    final cx = sx / sum, cy = sy / sum, cz = sz / sum;
    var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
    for (var i = 0; i < _xyz.length; i += 3) {
      if (keep != null && !keep(i)) continue;
      final w = _weights[i ~/ 3];
      final x = _xyz[i] - cx, y = _xyz[i + 1] - cy, z = _xyz[i + 2] - cz;
      xx += w * x * x;
      xy += w * x * y;
      xz += w * x * z;
      yy += w * y * y;
      yz += w * y * z;
      zz += w * z * z;
    }
    final normal = _least(xx, xy, xz, yy, yz, zz);
    return normal == null ? null : (CadVec3(cx, cy, cz), normal);
  }

  /// The direction in which a symmetric matrix stretches least, or null when
  /// that could be more than one, as for points in a line.
  static CadVec3? _least(
    double xx,
    double xy,
    double xz,
    double yy,
    double yz,
    double zz,
  ) {
    final a = [
      [xx, xy, xz],
      [xy, yy, yz],
      [xz, yz, zz],
    ];
    final v = [
      [1.0, 0.0, 0.0],
      [0.0, 1.0, 0.0],
      [0.0, 0.0, 1.0],
    ];
    // Jacobi: turn away what isn't on the diagonal, until nothing is.
    for (var sweep = 0; sweep < 30; sweep++) {
      final off = a[0][1].abs() + a[0][2].abs() + a[1][2].abs();
      final on = a[0][0].abs() + a[1][1].abs() + a[2][2].abs();
      if (off <= on * 1e-15) break;
      for (final (p, q) in const [(0, 1), (0, 2), (1, 2)]) {
        if (a[p][q] == 0) continue;
        final theta = (a[q][q] - a[p][p]) / (2 * a[p][q]);
        final t =
            (theta < 0 ? -1 : 1) / (theta.abs() + math.sqrt(theta * theta + 1));
        final c = 1 / math.sqrt(t * t + 1), s = t * c;
        for (var k = 0; k < 3; k++) {
          final x = a[k][p], y = a[k][q];
          a[k][p] = c * x - s * y;
          a[k][q] = s * x + c * y;
        }
        for (var k = 0; k < 3; k++) {
          final x = a[p][k], y = a[q][k];
          a[p][k] = c * x - s * y;
          a[q][k] = s * x + c * y;
        }
        for (var k = 0; k < 3; k++) {
          final x = v[k][p], y = v[k][q];
          v[k][p] = c * x - s * y;
          v[k][q] = s * x + c * y;
        }
      }
    }
    final order = [0, 1, 2]..sort((i, j) => a[i][i].compareTo(a[j][j]));
    if (a[order[1]][order[1]] <= a[order[2]][order[2]] * 1e-9) return null;
    final i = order[0];
    return CadVec3(v[0][i], v[1][i], v[2][i]).normalized();
  }
}
