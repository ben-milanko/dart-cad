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
    var total = 0;
    for (final c in scan.cells) {
      total += ((c.end - c.start) * share).ceil();
    }
    final out = Float32List(total * 3);
    final src = scan.points;
    var dst = 0;
    for (final c in scan.cells) {
      // They are shuffled, so the first of each cell are an even part.
      final end = (c.start + ((c.end - c.start) * share).ceil()) * 3;
      final start = c.start * 3;
      final len = end - start;
      out.setRange(dst, dst + len, src, start);
      dst += len;
    }
    return out;
  }

  static (Float32List, Float32List) _spread(
    CadScan scan,
    Int32List t,
    int most,
  ) {
    final p = scan.points;
    final triCount = t.length ~/ 3;
    final areas = Float64List(triCount);
    var all = 0.0;
    for (var i = 0, ti = 0; i < triCount; i++, ti += 3) {
      final a = t[ti] * 3, b = t[ti + 1] * 3, c = t[ti + 2] * 3;
      final ax = p[a], ay = p[a + 1], az = p[a + 2];
      final ux = p[b] - ax, uy = p[b + 1] - ay, uz = p[b + 2] - az;
      final vx = p[c] - ax, vy = p[c + 1] - ay, vz = p[c + 2] - az;
      final cx = uy * vz - uz * vy;
      final cy = uz * vx - ux * vz;
      final cz = ux * vy - uy * vx;
      all += areas[i] = math.sqrt(cx * cx + cy * cy + cz * cz) * 0.5;
    }
    if (all == 0) return (Float32List(0), Float32List(0));
    var cap = (most + 64) * 3;
    var points = Float32List(cap);
    var ways = Float32List(cap);
    var outLen = 0;
    final random = math.Random(1);
    final each = all / most;
    var due = each / 2;
    for (var i = 0, ti = 0; i < triCount; i++, ti += 3) {
      due -= areas[i];
      if (due > 0) continue;
      final a = t[ti] * 3, b = t[ti + 1] * 3, c = t[ti + 2] * 3;
      final ax = p[a], ay = p[a + 1], az = p[a + 2];
      final ux = p[b] - ax, uy = p[b + 1] - ay, uz = p[b + 2] - az;
      final vx = p[c] - ax, vy = p[c + 1] - ay, vz = p[c + 2] - az;
      final cx = uy * vz - uz * vy;
      final cy = uz * vx - ux * vz;
      final cz = ux * vy - uy * vx;
      final invL = 1.0 / math.sqrt(cx * cx + cy * cy + cz * cz);
      final nx = cx * invL, ny = cy * invL, nz = cz * invL;
      while (due <= 0) {
        due += each;
        var r = random.nextDouble(), s = random.nextDouble();
        if (r + s > 1) (r, s) = (1 - r, 1 - s);
        if (outLen + 3 > cap) {
          cap *= 2;
          points = Float32List(cap)..setRange(0, outLen, points);
          ways = Float32List(cap)..setRange(0, outLen, ways);
        }
        points[outLen] = ax + ux * r + vx * s;
        points[outLen + 1] = ay + uy * r + vy * s;
        points[outLen + 2] = az + uz * r + vz * s;
        ways[outLen] = nx;
        ways[outLen + 1] = ny;
        ways[outLen + 2] = nz;
        outLen += 3;
      }
    }
    return (
      Float32List.sublistView(points, 0, outLen),
      Float32List.sublistView(ways, 0, outLen),
    );
  }

  void _measure() {
    final random = math.Random(2);
    final len = length;
    var minX = double.infinity, minY = double.infinity, minZ = double.infinity;
    var maxX = double.negativeInfinity,
        maxY = double.negativeInfinity,
        maxZ = double.negativeInfinity;
    for (var o = 0; o < p.length; o += 3) {
      final x = p[o], y = p[o + 1], z = p[o + 2];
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      if (z < minZ) minZ = z;
      if (z > maxZ) maxZ = z;
    }
    final dxS = maxX - minX, dyS = maxY - minY, dzS = maxZ - minZ;
    final size = math.sqrt(dxS * dxS + dyS * dyS + dzS * dzS);
    if (len < 200 || !(size > 0)) {
      spacing = noise = 0;
      return;
    }
    // From the area around some of them: a disc around each that holds a
    // dozen.
    final far = <double>[];
    final best13 = Float64List(13);
    for (var k = 0; k < 60; k++) {
      final i = random.nextInt(len) * 3;
      final px = p[i], py = p[i + 1], pz = p[i + 2];
      best13.fillRange(0, 13, double.infinity);
      var cap = double.infinity;
      for (var o = 0; o < p.length; o += 3) {
        final x = p[o] - px, y = p[o + 1] - py, z = p[o + 2] - pz;
        final d2 = x * x + y * y + z * z;
        if (d2 >= cap) continue;
        var pos = 12;
        while (pos > 0 && best13[pos - 1] > d2) {
          best13[pos] = best13[pos - 1];
          pos--;
        }
        best13[pos] = d2;
        cap = best13[12];
      }
      far.add(math.sqrt(cap));
    }
    far.sort();
    spacing = far[far.length ~/ 2] * math.sqrt(math.pi / 12);
    near = Buckets(p, spacing * 3);
    final off = <double>[];
    final around = <int>[];
    final filtered = <int>[];
    var scratch = Float64List(128);
    for (var k = 0; k < 400; k++) {
      final i = random.nextInt(len);
      final o = i * 3;
      near.withinInto(p[o], p[o + 1], p[o + 2], spacing * 4, around);
      if (around.length > scratch.length) {
        scratch = Float64List(around.length * 2);
      }
      final f = _through(around, 40, random, scratch);
      if (f == null) continue;
      // A third are within 0.43 of the deviation when all are of one side of
      // the sheet, and fewer of each when both are here. So again with what
      // is near that plane.
      var (point, normal, miss) = (f.point, f.normal, f.off / 0.43);
      for (var step = 0; step < 3; step++) {
        filtered.clear();
        final lim = miss * 2.5;
        final ox = point.x, oy = point.y, oz = point.z;
        final nx = normal.x, ny = normal.y, nz = normal.z;
        for (var a = 0; a < around.length; a++) {
          final j = around[a], jo = j * 3;
          final dist =
              (p[jo] - ox) * nx + (p[jo + 1] - oy) * ny + (p[jo + 2] - oz) * nz;
          if (dist.abs() < lim) filtered.add(j);
        }
        final g = planeOfList(filtered);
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
    Float64List off,
  ) {
    final n = of.length;
    if (n < 8) return null;
    final minArea2 = (spacing * spacing * 0.5) * (spacing * spacing * 0.5);
    final kTarget = n ~/ 3;
    var bestOff = double.infinity;
    var bx = 0.0, by = 0.0, bz = 0.0, bnx = 0.0, bny = 0.0, bnz = 0.0;
    for (var k = 0; k < tries; k++) {
      final ia = of[random.nextInt(n)] * 3;
      final ib = of[random.nextInt(n)] * 3;
      final ic = of[random.nextInt(n)] * 3;
      final ax = p[ia], ay = p[ia + 1], az = p[ia + 2];
      final ux = p[ib] - ax, uy = p[ib + 1] - ay, uz = p[ib + 2] - az;
      final vx = p[ic] - ax, vy = p[ic + 1] - ay, vz = p[ic + 2] - az;
      final mx = uy * vz - uz * vy;
      final my = uz * vx - ux * vz;
      final mz = ux * vy - uy * vx;
      final m2 = mx * mx + my * my + mz * mz;
      // Not from points nearly in line.
      if (m2 < minArea2) continue;
      final invM = 1.0 / math.sqrt(m2);
      final wx = mx * invM, wy = my * invM, wz = mz * invM;
      for (var j = 0; j < n; j++) {
        final jo = of[j] * 3;
        final d =
            (p[jo] - ax) * wx + (p[jo + 1] - ay) * wy + (p[jo + 2] - az) * wz;
        off[j] = d < 0 ? -d : d;
      }
      final d = _nth(off, n, kTarget);
      if (d < bestOff) {
        bestOff = d;
        bx = ax;
        by = ay;
        bz = az;
        bnx = wx;
        bny = wy;
        bnz = wz;
      }
    }
    if (!bestOff.isFinite) return null;
    return (
      normal: CadVec3(bnx, bny, bnz),
      point: CadVec3(bx, by, bz),
      off: bestOff,
    );
  }

  /// The [k]th smallest of the first [n] values of [d] (in-place 3-way
  /// quickselect, O(n) even with many equal values).
  static double _nth(Float64List d, int n, int k) {
    var lo = 0, hi = n - 1;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      // Median-of-three pivot.
      final a = d[lo], b = d[mid], c = d[hi];
      final pivot = a < b
          ? (b < c ? b : (a < c ? c : a))
          : (a < c ? a : (b < c ? c : b));
      // 3-way partition: [lo..lt-1] < pivot, [lt..gt] == pivot, [gt+1..hi] > pivot.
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

  void _face(Float32List? ways) {
    if (spacing == 0) return;
    final reach = math.max(spacing * 2.2, noise * 12);
    final random = math.Random(3);
    final len = length;
    final around = <int>[];
    final withSelf = <int>[];
    final filtered = <int>[];
    var scratch = Float64List(128);
    final cornerOff = noise * 1.6;
    final keepOff = noise * 2.5;
    for (var i = 0, o = 0; i < len; i++, o += 3) {
      near.withinInto(p[o], p[o + 1], p[o + 2], reach, around);
      var f = planeOfList(around);
      if (f != null && f.off > cornerOff) {
        // Near a corner, or with points of the other side: only those that
        // are on one plane with it.
        withSelf
          ..clear()
          ..add(i)
          ..addAll(around);
        if (withSelf.length > scratch.length) {
          scratch = Float64List(withSelf.length * 2);
        }
        final own = _through(withSelf, 12, random, scratch);
        if (own != null) {
          final ox = own.point.x, oy = own.point.y, oz = own.point.z;
          final onx = own.normal.x, ony = own.normal.y, onz = own.normal.z;
          filtered.clear();
          for (var a = 0; a < around.length; a++) {
            final j = around[a], jo = j * 3;
            final dist =
                (p[jo] - ox) * onx +
                (p[jo + 1] - oy) * ony +
                (p[jo + 2] - oz) * onz;
            if (dist.abs() < keepOff) filtered.add(j);
          }
          f = planeOfList(filtered) ?? f;
        }
      }
      var wx = f == null ? 0.0 : f.normal.x;
      var wy = f == null ? 0.0 : f.normal.y;
      var wz = f == null ? 0.0 : f.normal.z;
      if (ways != null) {
        final ox = ways[o], oy = ways[o + 1], oz = ways[o + 2];
        final d = ox * wx + oy * wy + oz * wz;
        // On thin edges what is around mixes both sides.
        if (d.abs() < 0.5) {
          wx = ox;
          wy = oy;
          wz = oz;
        } else if (d < 0) {
          wx = -wx;
          wy = -wy;
          wz = -wz;
        }
      }
      n[o] = wx;
      n[o + 1] = wy;
      n[o + 2] = wz;
    }
  }

  /// Fast unboxed specialization of [planeOf] for a [List] of sample indices.
  ({CadVec3 point, CadVec3 normal, double off})? planeOfList(List<int> of) {
    final count = of.length;
    if (count < 5) return null;
    final o0 = of[0] * 3;
    final ox = p[o0], oy = p[o0 + 1], oz = p[o0 + 2];
    var sx = 0.0, sy = 0.0, sz = 0.0;
    var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
    for (var k = 1; k < count; k++) {
      final o = of[k] * 3;
      final x = p[o] - ox, y = p[o + 1] - oy, z = p[o + 2] - oz;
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
    final inv = 1.0 / count;
    final mx = sx * inv, my = sy * inv, mz = sz * inv;
    final (normal, least) = _flattest(
      xx * inv - mx * mx,
      xy * inv - mx * my,
      xz * inv - mx * mz,
      yy * inv - my * my,
      yz * inv - my * mz,
      zz * inv - mz * mz,
    );
    return (
      point: CadVec3(ox + mx, oy + my, oz + mz),
      normal: normal,
      off: math.sqrt(math.max(0, least)),
    );
  }

  /// The plane through the samples [of]: a point, its normal and how far
  /// they are off it. Null for fewer than five.
  ({CadVec3 point, CadVec3 normal, double off})? planeOf(
    Iterable<int> of, [
    CadVec3 Function(int i)? moved,
  ]) {
    if (moved == null && of is List<int>) return planeOfList(of);
    var count = 0, sx = 0.0, sy = 0.0, sz = 0.0;
    var xx = 0.0, xy = 0.0, xz = 0.0, yy = 0.0, yz = 0.0, zz = 0.0;
    var ox = 0.0, oy = 0.0, oz = 0.0;
    if (moved == null) {
      for (final i in of) {
        final o = i * 3;
        final px = p[o], py = p[o + 1], pz = p[o + 2];
        if (count == 0) {
          ox = px;
          oy = py;
          oz = pz;
          count = 1;
          continue;
        }
        final x = px - ox, y = py - oy, z = pz - oz;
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
    } else {
      for (final i in of) {
        final q = moved(i);
        if (count == 0) {
          ox = q.x;
          oy = q.y;
          oz = q.z;
          count = 1;
          continue;
        }
        final x = q.x - ox, y = q.y - oy, z = q.z - oz;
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
    }
    if (count < 5) return null;
    final inv = 1.0 / count;
    final mx = sx * inv, my = sy * inv, mz = sz * inv;
    final (normal, least) = _flattest(
      xx * inv - mx * mx,
      xy * inv - mx * my,
      xz * inv - mx * mz,
      yy * inv - my * my,
      yz * inv - my * mz,
      zz * inv - mz * mz,
    );
    return (
      point: CadVec3(ox + mx, oy + my, oz + mz),
      normal: normal,
      off: math.sqrt(math.max(0, least)),
    );
  }

  /// The direction in which points with these moments spread least.
  static CadVec3 flattestNormal(
    double a00,
    double a01,
    double a02,
    double a11,
    double a12,
    double a22,
  ) => _flattest(a00, a01, a02, a11, a12, a22).$1;

  /// The direction in which points with these moments spread least, and by
  /// how much, squared. Scalar 3x3 symmetric Jacobi (zero heap allocations).
  static (CadVec3, double) _flattest(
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
    final size = (a00 + a11 + a22) * 1e-13;
    for (var sweep = 0; sweep < 12; sweep++) {
      final rest = a01.abs() + a02.abs() + a12.abs();
      if (rest <= size) break;
      if (a01 != 0) {
        final h = (a11 - a00) / (2 * a01);
        final t = (h < 0 ? -1.0 : 1.0) / (h.abs() + math.sqrt(h * h + 1));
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
        final h = (a22 - a00) / (2 * a02);
        final t = (h < 0 ? -1.0 : 1.0) / (h.abs() + math.sqrt(h * h + 1));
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
        final h = (a22 - a11) / (2 * a12);
        final t = (h < 0 ? -1.0 : 1.0) / (h.abs() + math.sqrt(h * h + 1));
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
    if (a00 <= a11 && a00 <= a22) {
      return (CadVec3(v00, v10, v20).normalized(), a00);
    }
    if (a11 <= a22) {
      return (CadVec3(v01, v11, v21).normalized(), a11);
    }
    return (CadVec3(v02, v12, v22).normalized(), a22);
  }
}

/// Points by where they are, to find those near others.
class Buckets {
  Buckets(this.p, this.size) : _invSize = 1.0 / size {
    final n = p.length ~/ 3;
    var slots = 1;
    while (slots < n) {
      slots *= 2;
    }
    _slots = slots;
    _mask = slots - 1;
    _start = Int32List(_slots + 1);
    final key = Int32List(n);
    final inv = _invSize;
    for (var i = 0, o = 0; i < n; i++, o += 3) {
      final k = _key(
        (p[o] * inv).floor(),
        (p[o + 1] * inv).floor(),
        (p[o + 2] * inv).floor(),
      );
      key[i] = k;
      _start[k + 1]++;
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
  final double _invSize;
  late final int _slots;
  late final int _mask;
  late final Int32List _start, _order;

  // Cells that share a slot only take longer. The products stay small enough
  // for the web.
  int _key(int x, int y, int z) =>
      ((x * 73856 + y * 19349 + z * 83492) & 0x7FFFFFFF) & _mask;

  List<int> within(CadVec3 at, double reach) {
    final out = <int>[];
    withinInto(at.x, at.y, at.z, reach, out);
    return out;
  }

  void withinInto(
    double ax,
    double ay,
    double az,
    double reach,
    List<int> out,
  ) {
    out.clear();
    final most = reach * reach;
    final inv = _invSize;
    final x0 = ((ax - reach) * inv).floor();
    final x1 = ((ax + reach) * inv).floor();
    final y0 = ((ay - reach) * inv).floor();
    final y1 = ((ay + reach) * inv).floor();
    final z0 = ((az - reach) * inv).floor();
    final z1 = ((az + reach) * inv).floor();
    final starts = _start, order = _order, pts = p;
    final mask = _mask;
    for (var x = x0; x <= x1; x++) {
      final hx = x * 73856;
      for (var y = y0; y <= y1; y++) {
        final hxy = hx + y * 19349;
        for (var z = z0; z <= z1; z++) {
          final k = ((hxy + z * 83492) & 0x7FFFFFFF) & mask;
          final end = starts[k + 1];
          for (var s = starts[k]; s < end; s++) {
            final i = order[s], o = i * 3;
            final px = pts[o], py = pts[o + 1], pz = pts[o + 2];
            final dx = px - ax, dy = py - ay, dz = pz - az;
            if (dx * dx + dy * dy + dz * dz > most) continue;
            // Of another cell in the same slot.
            if ((px * inv).floor() != x ||
                (py * inv).floor() != y ||
                (pz * inv).floor() != z) {
              continue;
            }
            out.add(i);
          }
        }
      }
    }
  }
}
