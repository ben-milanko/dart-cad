import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'profile.dart';
import 'triangulate.dart';

/// Fills outlines on a surface with triangles, in a flat picture of it.
class ChartFill {
  ChartFill({
    required this.rings,
    required this.solid,
    required this.lift,
    required this.tolerance,
    required this.steep,
    this.joined,
  }) {
    for (final r in rings) {
      for (final v in r) {
        points.add(CadVec3(v.x, v.y));
      }
    }
  }

  /// The outline, counter-clockwise, and the holes in it, clockwise.
  final List<Loop> rings;

  /// Where each point of the [rings] is on the surface, and later each of
  /// the [added] too.
  final List<CadVec3> solid;

  /// The point on the surface at one in the picture.
  final CadVec3 Function(CadVec3 q) lift;

  /// How far the triangles may be from the surface.
  final double tolerance;

  /// Whether the surface turns too much between two points, by number.
  final bool Function(int a, int b) steep;

  /// Whether two points of the outline are really one.
  final bool Function(int a, int b)? joined;

  /// All points in the picture: the outline's, then the [added].
  final points = <CadVec3>[];

  /// Points on the surface inside the outline.
  final added = <CadVec3>[];

  final triangles = <List<int>>[];

  /// The triangle on the left of each directed edge.
  final _sides = <int, int>{};

  /// Fills the outline without points inside it, which is all a flat face
  /// needs.
  void fill() {
    final t = triangulate(rings.first, rings.skip(1).toList());
    for (var i = 0; i < t.length; i += 3) {
      _put(triangles.length, [t[i], t[i + 1], t[i + 2]]);
    }
  }

  /// Fills an outline that is a rectangle with a grid of lines at [xs] and
  /// [ys], both rising, joined to the points on its four
  /// [sides]. Those have the corners at both of their ends.
  void fillBox(List<List<int>> sides, List<double> xs, List<double> ys) {
    final first = points.length, w = xs.length, h = ys.length;
    for (final y in ys) {
      for (final x in xs) {
        _add(CadVec3(x, y));
      }
    }
    int at(int i, int j) => first + j * w + i;
    void put(int a, int b, int c) => _put(triangles.length, [a, b, c]);
    for (var j = 0; j + 1 < h; j++) {
      for (var i = 0; i + 1 < w; i++) {
        put(at(i, j), at(i + 1, j), at(i + 1, j + 1));
        put(at(i, j), at(i + 1, j + 1), at(i, j + 1));
      }
    }
    final inner = [
      [for (var i = 0; i < w; i++) at(i, 0)],
      [for (var j = 0; j < h; j++) at(w - 1, j)],
      [for (var i = w - 1; i >= 0; i--) at(i, h - 1)],
      [for (var j = h - 1; j >= 0; j--) at(0, j)],
    ];
    for (final (k, rim) in sides.indexed) {
      final row = inner[k];
      double along(int i) => switch (k) {
        0 => points[i].x,
        1 => points[i].y,
        2 => -points[i].x,
        _ => -points[i].y,
      };
      var i = 0, j = 0;
      while (i + 1 < rim.length || j + 1 < row.length) {
        final outer =
            j + 1 == row.length ||
            i + 1 < rim.length &&
                along(rim[i]) + along(rim[i + 1]) <=
                    along(row[j]) + along(row[j + 1]);
        if (outer) {
          put(rim[i], rim[i + 1], row[j]);
          i++;
        } else {
          put(rim[i], row[j + 1], row[j]);
          j++;
        }
      }
    }
  }

  /// Swaps, adds and splits until the triangles follow the surface, with a
  /// grid of points [grid] apart, if given.
  void follow([(double, double)? grid]) {
    _settle([..._sides.keys]);
    if (grid != null) _seed(grid.$1, grid.$2);
    refine();
  }

  static const _k = 1 << 26;

  void _put(int at, List<int> t) {
    if (at == triangles.length) {
      triangles.add(t);
    } else {
      triangles[at] = t;
    }
    for (var i = 0; i < 3; i++) {
      _sides[t[i] * _k + t[(i + 1) % 3]] = at;
    }
  }

  double _area(int a, int b, int c) {
    final p = points[a], q = points[b], r = points[c];
    return (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
  }

  /// A new point inside the outline.
  int _add(CadVec3 q) {
    points.add(q);
    final p = lift(q);
    solid.add(p);
    added.add(p);
    return points.length - 1;
  }

  int _third(int t, int a, int b) {
    final tri = triangles[t];
    final v0 = tri[0];
    if (v0 != a && v0 != b) return v0;
    final v1 = tri[1];
    if (v1 != a && v1 != b) return v1;
    return tri[2];
  }

  /// Swaps diagonals until no triangle can be made rounder.
  void _settle(List<int> edges) {
    var left = 200 * (edges.length + 100);
    while (edges.isNotEmpty && left-- > 0) {
      final e = edges.removeLast();
      final a = e ~/ _k, b = e % _k;
      final t = _sides[e], u = _sides[b * _k + a];
      if (t == null || u == null || t == u) continue;
      final c = _third(t, a, b), d = _third(u, a, b);
      if (c == d) continue;
      final p = points[a], q = points[b], r = points[c], s = points[d];
      final pqx = q.x - p.x, pqy = q.y - p.y;
      final rsx = s.x - r.x, rsy = s.y - r.y;
      final small = 1e-12 * (pqx * pqx + pqy * pqy + rsx * rsx + rsy * rsy);
      if (_area(c, d, b) <= small || _area(d, c, a) <= small) continue;
      // Opposite angles over half a turn together: swap.
      final rpx = p.x - r.x, rpy = p.y - r.y;
      final rqx = q.x - r.x, rqy = q.y - r.y;
      final cotR = (rpx * rqx + rpy * rqy) / (rpx * rqy - rpy * rqx).abs();
      final spx = p.x - s.x, spy = p.y - s.y;
      final sqx = q.x - s.x, sqy = q.y - s.y;
      final cotS = (spx * sqx + spy * sqy) / (spx * sqy - spy * sqx).abs();
      if (cotR + cotS >= -1e-9) continue;
      _sides
        ..remove(e)
        ..remove(b * _k + a);
      _put(t, [c, d, b]);
      _put(u, [d, c, a]);
      edges
        ..add(a * _k + d)
        ..add(d * _k + b)
        ..add(b * _k + c)
        ..add(c * _k + a);
    }
  }

  /// Puts a new point on the side from [a] to [b].
  void _split(int a, int b, CadVec3 q) {
    final n = _add(q);
    final t = _sides[a * _k + b]!, u = _sides[b * _k + a]!;
    final c = _third(t, a, b), d = _third(u, a, b);
    _sides
      ..remove(a * _k + b)
      ..remove(b * _k + a);
    _put(t, [a, n, c]);
    _put(u, [b, n, d]);
    _put(triangles.length, [n, b, c]);
    _put(triangles.length, [n, a, d]);
    _settle([a * _k + d, d * _k + b, b * _k + c, c * _k + a]);
  }

  /// Puts a new point inside triangle [t].
  void _insert(int t, CadVec3 q) {
    final n = _add(q);
    final [a, b, c] = triangles[t];
    _put(t, [a, b, n]);
    _put(triangles.length, [b, c, n]);
    _put(triangles.length, [c, a, n]);
    _settle([a * _k + b, b * _k + c, c * _k + a]);
  }

  /// An even grid of points on faces that curve both ways.
  void _seed(double dx, double dy) {
    final box = CadBounds();
    for (final p in points) {
      box.add(p.x, p.y);
    }
    final nx = (box.width / dx).round(), ny = (box.height / dy).round();
    // Finer than this is a mistake in the tolerance.
    if (nx * ny > 250000) return;
    var edgeCount = 0;
    for (final r in rings) {
      edgeCount += r.length;
    }
    // Precompute scaled endpoints and padded bounding boxes for fast rejection.
    final invDx = 1.0 / dx, invDy = 1.0 / dy;
    final edgeData = Float64List(edgeCount * 9);
    var ei = 0;
    for (final r in rings) {
      final rl = r.length;
      for (var i = 0; i < rl; i++) {
        final a = r[i], b = r[(i + 1) % rl];
        final ax = a.x * invDx, ay = a.y * invDy;
        final bx = b.x * invDx, by = b.y * invDy;
        final ux = bx - ax, uy = by - ay;
        final l = ux * ux + uy * uy;
        edgeData[ei] = ax;
        edgeData[ei + 1] = ay;
        edgeData[ei + 2] = ux;
        edgeData[ei + 3] = uy;
        edgeData[ei + 4] = l == 0 ? 0.0 : 1.0 / l;
        edgeData[ei + 5] = (ax < bx ? ax : bx) - 0.5;
        edgeData[ei + 6] = (ax > bx ? ax : bx) + 0.5;
        edgeData[ei + 7] = (ay < by ? ay : by) - 0.5;
        edgeData[ei + 8] = (ay > by ? ay : by) + 0.5;
        ei += 9;
      }
    }
    final edgeEnd = ei;
    var last = 0;
    final stepX = box.width / nx, stepY = box.height / ny;
    for (var i = 1; i < nx; i++) {
      final qx = box.minX + stepX * i;
      final sqx = qx * invDx;
      for (var j = 1; j < ny; j++) {
        final qy = box.minY + stepY * j;
        final sqy = qy * invDy;
        var near = false;
        for (var e = 0; e < edgeEnd; e += 9) {
          if (sqx < edgeData[e + 5] ||
              sqx > edgeData[e + 6] ||
              sqy < edgeData[e + 7] ||
              sqy > edgeData[e + 8]) {
            continue;
          }
          final ux = edgeData[e + 2], uy = edgeData[e + 3];
          final vx = sqx - edgeData[e], vy = sqy - edgeData[e + 1];
          final invL = edgeData[e + 4];
          var k = invL == 0 ? 0.0 : (ux * vx + uy * vy) * invL;
          if (k < 0) {
            k = 0;
          } else if (k > 1) {
            k = 1;
          }
          final wx = vx - ux * k, wy = vy - uy * k;
          if (wx * wx + wy * wy < 0.25) {
            near = true;
            break;
          }
        }
        if (near) continue;
        final q = CadVec3(qx, qy);
        final t = _find(q, last);
        if (t == null) continue;
        last = t;
        _insert(t, q);
      }
    }
  }

  /// The triangle [q] is well inside of.
  int? _find(CadVec3 q, int from) {
    final qx = q.x, qy = q.y;
    bool within(int i) {
      final t = triangles[i];
      final a = points[t[0]], b = points[t[1]], c = points[t[2]];
      var dx = b.x - a.x, dy = b.y - a.y;
      if (dx * (qy - a.y) - dy * (qx - a.x) <= 1e-9 * (dx * dx + dy * dy)) {
        return false;
      }
      dx = c.x - b.x;
      dy = c.y - b.y;
      if (dx * (qy - b.y) - dy * (qx - b.x) <= 1e-9 * (dx * dx + dy * dy)) {
        return false;
      }
      dx = a.x - c.x;
      dy = a.y - c.y;
      return dx * (qy - c.y) - dy * (qx - c.x) > 1e-9 * (dx * dx + dy * dy);
    }

    // Walk across adjacent triangles from [from]: usually 1-2 hops on a grid.
    var cur = from, prev = -1;
    final triCount = triangles.length;
    if (cur >= 0 && cur < triCount) {
      final limit = triCount < 256 ? triCount : 256;
      for (var step = 0; step < limit; step++) {
        final t = triangles[cur];
        final t0 = t[0], t1 = t[1], t2 = t[2];
        final a = points[t0], b = points[t1], c = points[t2];
        final dx0 = b.x - a.x, dy0 = b.y - a.y;
        if (dx0 * (qy - a.y) - dy0 * (qx - a.x) <=
            1e-9 * (dx0 * dx0 + dy0 * dy0)) {
          final next = _sides[t1 * _k + t0];
          if (next == null || next == cur || next == prev) break;
          prev = cur;
          cur = next;
          continue;
        }
        final dx1 = c.x - b.x, dy1 = c.y - b.y;
        if (dx1 * (qy - b.y) - dy1 * (qx - b.x) <=
            1e-9 * (dx1 * dx1 + dy1 * dy1)) {
          final next = _sides[t2 * _k + t1];
          if (next == null || next == cur || next == prev) break;
          prev = cur;
          cur = next;
          continue;
        }
        final dx2 = a.x - c.x, dy2 = a.y - c.y;
        if (dx2 * (qy - c.y) - dy2 * (qx - c.x) <=
            1e-9 * (dx2 * dx2 + dy2 * dy2)) {
          final next = _sides[t0 * _k + t2];
          if (next == null || next == cur || next == prev) break;
          prev = cur;
          cur = next;
          continue;
        }
        return cur;
      }
    }
    // New triangles are at the end and the next point is close by.
    for (var i = triCount - 1; i >= 0; i--) {
      if (within(i)) return i;
    }
    return null;
  }

  /// Splits sides that cut across the surface too far below it.
  void refine() {
    final limit2 = (tolerance * 1.05) * (tolerance * 1.05);
    final good = <int>{};
    bool coarse(int e, int a, int b) {
      if (good.contains(e)) return false;
      if (joined?.call(a, b) ?? false) {
        good.add(e);
        return false;
      }
      final pa = points[a], pb = points[b];
      final m = lift(CadVec3((pa.x + pb.x) * 0.5, (pa.y + pb.y) * 0.5));
      final sa = solid[a], sb = solid[b];
      final dx = m.x - (sa.x + sb.x) * 0.5;
      final dy = m.y - (sa.y + sb.y) * 0.5;
      final dz = m.z - (sa.z + sb.z) * 0.5;
      if (dx * dx + dy * dy + dz * dz > limit2 || steep(a, b)) return true;
      good.add(e);
      return false;
    }

    for (var round = 0; round < 12; round++) {
      final todo = [
        for (final e in _sides.keys)
          if (e ~/ _k < e % _k &&
              _sides.containsKey((e % _k) * _k + e ~/ _k) &&
              coarse(e, e ~/ _k, e % _k))
            e,
      ];
      if (todo.isEmpty) return;
      final len = <int, double>{
        for (final e in todo)
          e: () {
            final sa = solid[e ~/ _k], sb = solid[e % _k];
            final dx = sa.x - sb.x, dy = sa.y - sb.y, dz = sa.z - sb.z;
            return math.sqrt(dx * dx + dy * dy + dz * dz);
          }(),
      };
      todo.sort((a, b) => len[b]!.compareTo(len[a]!));
      for (final e in todo) {
        final a = e ~/ _k, b = e % _k;
        // Splitting one may have swapped or fixed others.
        if (!_sides.containsKey(e) || !_sides.containsKey(b * _k + a)) {
          continue;
        }
        final pa = points[a], pb = points[b];
        _split(a, b, CadVec3((pa.x + pb.x) * 0.5, (pa.y + pb.y) * 0.5));
      }
    }
  }
}
