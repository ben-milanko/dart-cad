import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

/// Clips each family of [lines] against [rings] (even-odd) and returns the
/// visible dash segments as x0, y0, x1, y1 quadruples, in the rings' plane.
///
/// Gives up (returns null) past [maxSegments], so a pathologically dense
/// pattern falls back to a translucent fill instead of stalling the UI.
Float64List? hatchSegments(
  List<List<CadVec3>> rings,
  List<CadHatchLine> lines, {
  int maxSegments = 200000,
}) {
  final edges = <double>[];
  for (final ring in rings) {
    for (var i = 0; i < ring.length; i++) {
      final a = ring[i], b = ring[(i + 1) % ring.length];
      edges
        ..add(a.x)
        ..add(a.y)
        ..add(b.x)
        ..add(b.y);
    }
  }
  if (edges.isEmpty) return Float64List(0);
  final out = <double>[];
  final ts = <double>[];
  for (final line in lines) {
    final dx = math.cos(line.angle), dy = math.sin(line.angle);
    final nx = -dy, ny = dx;
    final spacing = line.offset.x * nx + line.offset.y * ny;
    if (spacing.abs() < 1e-12) continue;
    var lo = double.infinity, hi = double.negativeInfinity;
    for (var i = 0; i < edges.length; i += 2) {
      final v = edges[i] * nx + edges[i + 1] * ny;
      if (v < lo) lo = v;
      if (v > hi) hi = v;
    }
    final base = line.base.x * nx + line.base.y * ny;
    var k0 = ((lo - base) / spacing).ceil();
    var k1 = ((hi - base) / spacing).floor();
    if (k0 > k1) {
      final t = k0;
      k0 = k1;
      k1 = t;
    }
    if ((k1 - k0) * 2 > maxSegments) return null;
    final dashes = line.dashes;
    final period = dashes.fold<double>(0, (s, d) => s + d.abs());
    for (var k = k0; k <= k1; k++) {
      final px = line.base.x + k * line.offset.x;
      final py = line.base.y + k * line.offset.y;
      ts.clear();
      for (var i = 0; i < edges.length; i += 4) {
        final ax = edges[i], ay = edges[i + 1];
        final bx = edges[i + 2], by = edges[i + 3];
        final da = (ax - px) * nx + (ay - py) * ny;
        final db = (bx - px) * nx + (by - py) * ny;
        if ((da > 0) == (db > 0)) continue;
        final f = da / (da - db);
        final ix = ax + (bx - ax) * f, iy = ay + (by - ay) * f;
        ts.add((ix - px) * dx + (iy - py) * dy);
      }
      ts.sort();
      for (var i = 0; i + 1 < ts.length; i += 2) {
        final t0 = ts[i], t1 = ts[i + 1];
        // Between two outlines drawn on top of each other there is nothing,
        // but rounding can leave a crumb that would show as a dot.
        if (t1 - t0 < spacing.abs() * 1e-3) continue;
        if (period <= 1e-12) {
          _seg(out, px, py, dx, dy, t0, t1);
          continue;
        }
        // Dashes start at (px, py), which already has the row's shift.
        var t = (t0 / period).floor() * period;
        while (t < t1) {
          for (final d in dashes) {
            final len = d.abs();
            if (d >= 0) {
              final s0 = math.max(t, t0);
              final s1 = math.min(t + (d == 0 ? 0 : len), t1);
              if (d == 0 ? (t >= t0 && t <= t1) : s1 > s0) {
                _seg(out, px, py, dx, dy, s0, d == 0 ? s0 : s1);
              }
            }
            t += len;
            if (t >= t1) break;
          }
          if (out.length > maxSegments * 4) return null;
        }
      }
      if (out.length > maxSegments * 4) return null;
    }
  }
  return Float64List.fromList(out);
}

void _seg(
  List<double> out,
  double px,
  double py,
  double dx,
  double dy,
  double t0,
  double t1,
) {
  out
    ..add(px + dx * t0)
    ..add(py + dy * t0)
    ..add(px + dx * t1)
    ..add(py + dy * t1);
}
