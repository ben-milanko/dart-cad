import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Points spread evenly over a scan, each with the direction its surface
/// faces. Relative to the origin of the scan.
class Samples {
  Samples._(this.p, this.n, {required this.outward});

  /// Some [most] of the points of [scan], or of its triangles by their area.
  factory Samples.of(CadScan scan, {int most = 150000}) {
    final t = scan.triangles;
    final p = t == null ? _thinned(scan, most) : null;
    if (p != null) {
      final all = Samples._(p, Float32List(p.length), outward: false);
      all._measure();
      all._face(null);
      return all;
    }
    final (points, ways) = _spread(scan, t!, most);
    final all = Samples._(points, Float32List(points.length), outward: true);
    all._measure();
    all._face(ways);
    return all;
  }

  final Float32List p, n;

  /// Whether [n] is known to point out of the solid. Loose points don't say
  /// which side was scanned.
  final bool outward;

  int get length => p.length ~/ 3;

  /// How far apart neighbours are.
  late final double spacing;

  /// How far they are off a flat surface, typically.
  late final double noise;

  late final Buckets near;

  CadVec3 at(int i) => CadVec3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
  CadVec3 way(int i) => CadVec3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]);

  static Float32List _thinned(CadScan scan, int most) {
    final share = math.min(1.0, most / math.max(1, scan.pointCount));
    final out = <double>[];
    for (final c in scan.cells) {
      // They are shuffled, so the first of each cell are an even part.
      final end = c.start + ((c.end - c.start) * share).ceil();
      for (var i = c.start * 3; i < end * 3; i++) {
        out.add(scan.points[i]);
      }
    }
    return Float32List.fromList(out);
  }

  static (Float32List, Float32List) _spread(
    CadScan scan,
    Int32List t,
    int most,
  ) {
    final p = scan.points;
    CadVec3 corner(int i) =>
        CadVec3(p[t[i] * 3], p[t[i] * 3 + 1], p[t[i] * 3 + 2]);
    final areas = Float64List(t.length ~/ 3);
    var all = 0.0;
    for (var i = 0; i < areas.length; i++) {
      final a = corner(i * 3);
      final n = (corner(i * 3 + 1) - a).cross(corner(i * 3 + 2) - a);
      all += areas[i] = n.length / 2;
    }
    final points = <double>[], ways = <double>[];
    if (all == 0) return (Float32List(0), Float32List(0));
    final random = math.Random(1);
    final each = all / most;
    var due = each / 2;
    for (var i = 0; i < areas.length; i++) {
      due -= areas[i];
      if (due > 0) continue;
      final a = corner(i * 3);
      final u = corner(i * 3 + 1) - a, v = corner(i * 3 + 2) - a;
      final n = u.cross(v).normalized();
      while (due <= 0) {
        due += each;
        var r = random.nextDouble(), s = random.nextDouble();
        if (r + s > 1) (r, s) = (1 - r, 1 - s);
        final q = a + u * r + v * s;
        points.addAll([q.x, q.y, q.z]);
        ways.addAll([n.x, n.y, n.z]);
      }
    }
    return (Float32List.fromList(points), Float32List.fromList(ways));
  }

  void _measure() {
    final random = math.Random(2);
    var low = CadVec3(double.infinity, double.infinity, double.infinity);
    var high = low * -1;
    for (var i = 0; i < length; i++) {
      final q = at(i);
      low = CadVec3(
        math.min(low.x, q.x),
        math.min(low.y, q.y),
        math.min(low.z, q.z),
      );
      high = CadVec3(
        math.max(high.x, q.x),
        math.max(high.y, q.y),
        math.max(high.z, q.z),
      );
    }
    final size = (high - low).length;
    if (length < 200 || !(size > 0)) {
      spacing = noise = 0;
      return;
    }
    // From the area around some of them: a disc around each that holds a
    // dozen.
    final far = <double>[];
    for (var k = 0; k < 60; k++) {
      final i = random.nextInt(length) * 3;
      final d = Float64List(length);
      for (var j = 0, o = 0; j < length; j++, o += 3) {
        final x = p[o] - p[i], y = p[o + 1] - p[i + 1], z = p[o + 2] - p[i + 2];
        d[j] = x * x + y * y + z * z;
      }
      far.add(math.sqrt(_nth(d, 12)));
    }
    far.sort();
    spacing = far[far.length ~/ 2] * math.sqrt(math.pi / 12);
    near = Buckets(p, spacing * 3);
    final off = <double>[];
    for (var k = 0; k < 400; k++) {
      final i = random.nextInt(length);
      final around = near.within(at(i), spacing * 4);
      final f = _through(around, 40, random);
      if (f == null) continue;
      // A third are within 0.43 of the deviation when all are of one side of
      // the sheet, and fewer of each when both are here. So again with what
      // is near that plane.
      var (point, normal, miss) = (f.point, f.normal, f.off / 0.43);
      for (var k = 0; k < 3; k++) {
        final g = planeOf(
          around.where((j) => (at(j) - point).dot(normal).abs() < miss * 2.5),
        );
        if (g == null) break;
        (point, normal, miss) = (g.point, g.normal, g.off * 1.05);
      }
      off.add(miss);
    }
    off.sort();
    // Where they are on a corner they are further off.
    noise = off.isEmpty ? 0 : off[off.length ~/ 3];
  }

  /// The plane through three of [of] that a third of them are nearest to,
  /// and how near. The thin sheet's other side doesn't disturb it.
  ({CadVec3 normal, CadVec3 point, double off})? _through(
    List<int> of,
    int tries,
    math.Random random,
  ) {
    final n = of.length;
    if (n < 8) return null;
    final off = Float64List(n);
    ({CadVec3 normal, CadVec3 point, double off})? best;
    for (var k = 0; k < tries; k++) {
      final a = at(of[random.nextInt(n)]);
      final m = (at(of[random.nextInt(n)]) - a).cross(
        at(of[random.nextInt(n)]) - a,
      );
      // Not from points nearly in line.
      if (m.length < spacing * spacing * 0.5) continue;
      final w = m.normalized();
      for (var j = 0; j < n; j++) {
        off[j] = (at(of[j]) - a).dot(w).abs();
      }
      final d = _nth(off, n ~/ 3);
      if (best == null || d < best.off) best = (normal: w, point: a, off: d);
    }
    return best;
  }

  /// The [k]th smallest of [d], by keeping only the smallest.
  static double _nth(Float64List d, int k) {
    final best = Float64List(k + 1)..fillRange(0, k + 1, double.infinity);
    for (final v in d) {
      if (v >= best[k]) continue;
      var i = k;
      while (i > 0 && best[i - 1] > v) {
        best[i] = best[i - 1];
        i--;
      }
      best[i] = v;
    }
    return best[k];
  }

  void _face(Float32List? ways) {
    if (spacing == 0) return;
    final reach = math.max(spacing * 2.2, noise * 12);
    final random = math.Random(3);
    for (var i = 0; i < length; i++) {
      final around = near.within(at(i), reach);
      var f = planeOf(around);
      if (f != null && f.off > noise * 1.6) {
        // Near a corner, or with points of the other side: only those that
        // are on one plane with it.
        final own = _through([i, ...around], 12, random);
        if (own != null) {
          f =
              planeOf(
                around.where(
                  (j) =>
                      (at(j) - own.point).dot(own.normal).abs() < noise * 2.5,
                ),
              ) ??
              f;
        }
      }
      var w = f?.normal ?? CadVec3.zero;
      if (ways != null) {
        final own = CadVec3(ways[i * 3], ways[i * 3 + 1], ways[i * 3 + 2]);
        final d = own.dot(w);
        // On thin edges what is around mixes both sides.
        if (d.abs() < 0.5) {
          w = own;
        } else if (d < 0) {
          w = w * -1;
        }
      }
      n[i * 3] = w.x;
      n[i * 3 + 1] = w.y;
      n[i * 3 + 2] = w.z;
    }
  }

  /// The plane through the samples [of]: a point, its normal and how far
  /// they are off it. Null for fewer than five.
  ({CadVec3 point, CadVec3 normal, double off})? planeOf(
    Iterable<int> of, [
    CadVec3 Function(int i)? moved,
  ]) {
    var count = 0, sx = 0.0, sy = 0.0, sz = 0.0;
    var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
    CadVec3? first;
    for (final i in of) {
      final q = moved == null ? at(i) : moved(i);
      final o = first ??= q;
      final x = q.x - o.x, y = q.y - o.y, z = q.z - o.z;
      count++;
      sx += x;
      sy += y;
      sz += z;
      xx += x * x;
      xy += x * y;
      xz += x * z;
      yy += y * y;
      yz += y * z;
      zz += z * z;
    }
    if (count < 5) return null;
    final mx = sx / count, my = sy / count, mz = sz / count;
    final (normal, least) = _flattest(
      xx / count - mx * mx,
      xy / count - mx * my,
      xz / count - mx * mz,
      yy / count - my * my,
      yz / count - my * mz,
      zz / count - mz * mz,
    );
    return (
      point: first! + CadVec3(mx, my, mz),
      normal: normal,
      off: math.sqrt(math.max(0, least)),
    );
  }

  /// The direction in which points with these moments spread least, and by
  /// how much, squared.
  static (CadVec3, double) _flattest(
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
    final size = xx + yy + zz;
    for (var sweep = 0; sweep < 12; sweep++) {
      final rest = a[0][1].abs() + a[0][2].abs() + a[1][2].abs();
      if (rest <= size * 1e-13) break;
      for (final (i, j) in const [(0, 1), (0, 2), (1, 2)]) {
        if (a[i][j] == 0) continue;
        final h = (a[j][j] - a[i][i]) / (2 * a[i][j]);
        final t = (h < 0 ? -1 : 1) / (h.abs() + math.sqrt(h * h + 1));
        final c = 1 / math.sqrt(t * t + 1), s = t * c;
        for (var k = 0; k < 3; k++) {
          final p = a[k][i], q = a[k][j];
          a[k][i] = c * p - s * q;
          a[k][j] = s * p + c * q;
        }
        for (var k = 0; k < 3; k++) {
          final p = a[i][k], q = a[j][k];
          a[i][k] = c * p - s * q;
          a[j][k] = s * p + c * q;
          final x = v[k][i], y = v[k][j];
          v[k][i] = c * x - s * y;
          v[k][j] = s * x + c * y;
        }
      }
    }
    var k = 0;
    if (a[1][1] < a[k][k]) k = 1;
    if (a[2][2] < a[k][k]) k = 2;
    return (CadVec3(v[0][k], v[1][k], v[2][k]).normalized(), a[k][k]);
  }
}

/// Points by where they are, to find those near others.
class Buckets {
  Buckets(this.p, this.size) {
    final n = p.length ~/ 3;
    var slots = 1;
    while (slots < n) {
      slots *= 2;
    }
    _slots = slots;
    _start = Int32List(_slots + 1);
    final key = Int32List(n);
    for (var i = 0; i < n; i++) {
      key[i] = _key(_cell(p[i * 3]), _cell(p[i * 3 + 1]), _cell(p[i * 3 + 2]));
      _start[key[i] + 1]++;
    }
    for (var k = 0; k < _slots; k++) {
      _start[k + 1] += _start[k];
    }
    final next = Int32List.fromList(_start);
    _order = Int32List(n);
    for (var i = 0; i < n; i++) {
      _order[next[key[i]]++] = i;
    }
  }

  final Float32List p;
  final double size;
  late final int _slots;
  late final Int32List _start, _order;

  int _cell(double v) => (v / size).floor();

  // Cells that share a slot only take longer. The products stay small enough
  // for the web.
  int _key(int x, int y, int z) =>
      ((x * 73856 + y * 19349 + z * 83492) & 0x7FFFFFFF) & (_slots - 1);

  List<int> within(CadVec3 at, double reach) {
    final out = <int>[];
    final most = reach * reach;
    final x0 = _cell(at.x - reach), x1 = _cell(at.x + reach);
    final y0 = _cell(at.y - reach), y1 = _cell(at.y + reach);
    final z0 = _cell(at.z - reach), z1 = _cell(at.z + reach);
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        for (var z = z0; z <= z1; z++) {
          final k = _key(x, y, z);
          for (var s = _start[k]; s < _start[k + 1]; s++) {
            final i = _order[s], o = i * 3;
            final px = p[o], py = p[o + 1], pz = p[o + 2];
            // Of another cell in the same slot.
            if (_cell(px) != x || _cell(py) != y || _cell(pz) != z) continue;
            final dx = px - at.x, dy = py - at.y, dz = pz - at.z;
            if (dx * dx + dy * dy + dz * dz <= most) out.add(i);
          }
        }
      }
    }
    return out;
  }
}
