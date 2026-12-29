import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// What a plane cuts a scan in: runs along the surface of one with
/// triangles, and the points near the plane of one without.
class ScanSlice {
  const ScanSlice({
    this.loops = const [],
    this.runs = const [],
    this.points = const [],
  });

  /// All the way round, the last point next to the first.
  final List<List<({double x, double y})>> loops;

  /// From one hole in the surface to another.
  final List<List<({double x, double y})>> runs;

  /// In no order.
  final List<({double x, double y})> points;

  bool get isEmpty => loops.isEmpty && runs.isEmpty && points.isEmpty;
}

/// Cuts [scan] by the plane through [origin] that [x] and [y] lie in, which
/// are unit vectors square to each other. All are relative to the origin of
/// the scan, as its points are. What comes out is measured along [x] and [y]
/// from [origin]. Points count when they are at most half of [thickness]
/// away from the plane; of more than [most], an even part is taken.
ScanSlice sliceScan(
  CadScan scan, {
  required CadVec3 origin,
  required CadVec3 x,
  required CadVec3 y,
  double thickness = 0,
  int most = 40000,
}) {
  final n = x.cross(y);
  final reach = scan.triangles == null ? thickness / 2 : 0.0;
  final cells = [
    for (final c in scan.cells)
      if (_meets(c, origin, n, reach)) c,
  ];
  final p = scan.points;
  final nx = n.x, ny = n.y, nz = n.z;
  final d = origin.dot(n);

  final t = scan.triangles;
  if (t != null) return _cut(scan, t, cells, nx, ny, nz, d, origin, x, y);

  final near = <int>[];
  for (final c in cells) {
    for (var i = c.start, at = c.start * 3; i < c.end; i++, at += 3) {
      final h = p[at] * nx + p[at + 1] * ny + p[at + 2] * nz - d;
      if (h >= -reach && h <= reach) near.add(i);
    }
  }
  final nearLen = near.length;
  final each = nearLen / math.max(1, math.min(most, nearLen));
  final xx = x.x, xy = x.y, xz = x.z;
  final yx = y.x, yy = y.y, yz = y.z;
  final ox = origin.dot(x), oy = origin.dot(y);
  final out = <({double x, double y})>[];
  for (var k = 0.0; k < nearLen; k += each) {
    final i = near[k.toInt()] * 3;
    final px = p[i], py = p[i + 1], pz = p[i + 2];
    out.add((
      x: px * xx + py * xy + pz * xz - ox,
      y: px * yx + py * yy + pz * yz - oy,
    ));
  }
  return ScanSlice(points: out);
}

bool _meets(CadScanCell c, CadVec3 o, CadVec3 n, double reach) {
  final m = (c.low + c.high) * 0.5 - o, h = (c.high - c.low) * 0.5;
  final far = h.x * n.x.abs() + h.y * n.y.abs() + h.z * n.z.abs();
  return m.dot(n).abs() <= far + reach;
}

ScanSlice _cut(
  CadScan scan,
  Int32List t,
  List<CadScanCell> cells,
  double nx,
  double ny,
  double nz,
  double d,
  CadVec3 o,
  CadVec3 x,
  CadVec3 y,
) {
  // Every edge that is cut gives one point, which the triangles on both its
  // sides share.
  final count = scan.pointCount;
  final ends = <int, List<int>>{};
  final p = scan.points;
  // Files may give each triangle, or each piece, corners of its own, so what
  // is at one place counts as one.
  final first = <(double, double, double), int>{};
  final same = <int, int>{};
  int one(int i) => same[i] ??= first.putIfAbsent((
    p[i * 3],
    p[i * 3 + 1],
    p[i * 3 + 2],
  ), () => i);
  int edge(int i, int j) {
    final a = one(i), b = one(j);
    return a < b ? a * count + b : b * count + a;
  }

  for (final c in cells) {
    final endTri = c.lastTriangle * 3;
    for (var i = c.firstTriangle * 3; i < endTri; i += 3) {
      final a = t[i], b = t[i + 1], e = t[i + 2];
      final a3 = a * 3, b3 = b * 3, e3 = e * 3;
      // On the plane counts as above it, so that no edge is cut at its end by
      // one triangle and not by the next.
      final ua = p[a3] * nx + p[a3 + 1] * ny + p[a3 + 2] * nz >= d;
      final ub = p[b3] * nx + p[b3 + 1] * ny + p[b3 + 2] * nz >= d;
      final ue = p[e3] * nx + p[e3 + 1] * ny + p[e3 + 2] * nz >= d;
      if (ua == ub && ub == ue) continue;
      // The corner that is alone on its side has both edges.
      final int alone, q, r;
      if (ub == ue) {
        alone = a;
        q = b;
        r = e;
      } else if (ua == ue) {
        alone = b;
        q = e;
        r = a;
      } else {
        alone = e;
        q = a;
        r = b;
      }
      final from = edge(alone, q), to = edge(alone, r);
      (ends[from] ??= []).add(to);
      (ends[to] ??= []).add(from);
    }
  }
  final ox = o.x, oy = o.y, oz = o.z;
  final xx = x.x, xy = x.y, xz = x.z;
  final yx = y.x, yy = y.y, yz = y.z;
  final at = <int, ({double x, double y})>{};
  ({double x, double y}) point(int key) => at[key] ??= () {
    final a = key ~/ count, b = key - a * count;
    final a3 = a * 3, b3 = b * 3;
    final ax = p[a3], ay = p[a3 + 1], az = p[a3 + 2];
    final bx = p[b3], by = p[b3 + 1], bz = p[b3 + 2];
    final ha = ax * nx + ay * ny + az * nz - d;
    final hb = bx * nx + by * ny + bz * nz - d;
    final s = ha == hb ? 0.5 : ha / (ha - hb);
    final vx = ax + (bx - ax) * s - ox;
    final vy = ay + (by - ay) * s - oy;
    final vz = az + (bz - az) * s - oz;
    return (x: vx * xx + vy * xy + vz * xz, y: vx * yx + vy * yy + vz * yz);
  }();

  final loops = <List<({double x, double y})>>[];
  final runs = <List<({double x, double y})>>[];
  final seen = <int>{};
  List<int> follow(int from) {
    final run = [from];
    seen.add(from);
    for (var now = from; ;) {
      int? next;
      final list = ends[now]!;
      for (var i = 0; i < list.length; i++) {
        final k = list[i];
        if (!seen.contains(k)) {
          next = k;
          break;
        }
      }
      if (next == null) return run;
      seen.add(next);
      run.add(now = next);
    }
  }

  List<({double x, double y})> placed(List<int> run) {
    final out = <({double x, double y})>[];
    for (final k in run) {
      final q = point(k);
      if (out.isEmpty || out.last != q) out.add(q);
    }
    return out;
  }

  // Those with an end first, so that the rest go round.
  for (final MapEntry(:key, :value) in ends.entries) {
    if (value.length != 1 || seen.contains(key)) continue;
    final run = placed(follow(key));
    if (run.length > 1) runs.add(run);
  }
  for (final key in ends.keys) {
    if (seen.contains(key)) continue;
    final keys = follow(key);
    final run = placed(keys);
    if (run.length > 1 && run.first == run.last) run.removeLast();
    if (run.length < 3) continue;
    (ends[keys.last]!.contains(key) ? loops : runs).add(run);
  }
  return ScanSlice(loops: loops, runs: runs);
}
