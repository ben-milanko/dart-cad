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
  final d = origin.dot(n);
  double above(int i) =>
      p[i * 3] * n.x + p[i * 3 + 1] * n.y + p[i * 3 + 2] * n.z - d;

  final t = scan.triangles;
  if (t != null) return _cut(scan, t, cells, above, origin, x, y);

  final near = <int>[];
  for (final c in cells) {
    for (var i = c.start; i < c.end; i++) {
      if (above(i).abs() <= reach) near.add(i);
    }
  }
  final each = near.length / math.max(1, math.min(most, near.length));
  final ox = origin.dot(x), oy = origin.dot(y);
  return ScanSlice(
    points: [
      for (var k = 0.0; k < near.length; k += each)
        () {
          final i = near[k.toInt()] * 3;
          return (
            x: p[i] * x.x + p[i + 1] * x.y + p[i + 2] * x.z - ox,
            y: p[i] * y.x + p[i + 1] * y.y + p[i + 2] * y.z - oy,
          );
        }(),
    ],
  );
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
  double Function(int) above,
  CadVec3 o,
  CadVec3 x,
  CadVec3 y,
) {
  // Every edge that is cut gives one point, which the triangles on both its
  // sides share.
  final count = scan.pointCount;
  final ends = <int, List<int>>{};
  final p = scan.points;
  // On the plane counts as above it, so that no edge is cut at its end by one
  // triangle and not by the next.
  bool up(int i) => above(i) >= 0;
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
    for (var i = c.firstTriangle * 3; i < c.lastTriangle * 3; i += 3) {
      final a = t[i], b = t[i + 1], e = t[i + 2];
      final ua = up(a), ub = up(b), ue = up(e);
      if (ua == ub && ub == ue) continue;
      // The corner that is alone on its side has both edges.
      final (alone, q, r) = ub == ue
          ? (a, b, e)
          : (ua == ue ? (b, e, a) : (e, a, b));
      final from = edge(alone, q), to = edge(alone, r);
      (ends[from] ??= []).add(to);
      (ends[to] ??= []).add(from);
    }
  }
  final at = <int, ({double x, double y})>{};
  ({double x, double y}) point(int key) => at[key] ??= () {
    final a = key ~/ count, b = key % count;
    final ha = above(a), hb = above(b);
    final s = ha == hb ? 0.5 : ha / (ha - hb);
    double along(int k) => p[a * 3 + k] + (p[b * 3 + k] - p[a * 3 + k]) * s;
    final v = CadVec3(along(0), along(1), along(2)) - o;
    return (x: v.dot(x), y: v.dot(y));
  }();

  final loops = <List<({double x, double y})>>[];
  final runs = <List<({double x, double y})>>[];
  final seen = <int>{};
  List<int> follow(int from) {
    final run = [from];
    seen.add(from);
    for (var now = from; ;) {
      final next = ends[now]!.where((k) => !seen.contains(k)).firstOrNull;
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
