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

  int _third(int t, int a, int b) =>
      triangles[t].firstWhere((i) => i != a && i != b);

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
      final small = 1e-12 * ((q - p).dot(q - p) + (s - r).dot(s - r));
      if (_area(c, d, b) <= small || _area(d, c, a) <= small) continue;
      // Opposite angles over half a turn together: swap.
      double cot(CadVec3 at, CadVec3 v, CadVec3 w) {
        final m = v - at, n = w - at;
        return m.dot(n) / (m.x * n.y - m.y * n.x).abs();
      }

      if (cot(r, p, q) + cot(s, p, q) >= -1e-9) continue;
      _sides
        ..remove(e)
        ..remove(b * _k + a);
      _put(t, [c, d, b]);
      _put(u, [d, c, a]);
      edges.addAll([a * _k + d, d * _k + b, b * _k + c, c * _k + a]);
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
    final edge = [
      for (final r in rings)
        for (var i = 0; i < r.length; i++) (r[i], r[(i + 1) % r.length]),
    ];
    var last = 0;
    for (var i = 1; i < nx; i++) {
      for (var j = 1; j < ny; j++) {
        final q = CadVec3(
          box.minX + box.width * i / nx,
          box.minY + box.height * j / ny,
        );
        final near = edge.any((e) {
          final (a, b) = e;
          final ux = (b.x - a.x) / dx, uy = (b.y - a.y) / dy;
          final vx = (q.x - a.x) / dx, vy = (q.y - a.y) / dy;
          final l = ux * ux + uy * uy;
          final k = l == 0 ? 0.0 : ((ux * vx + uy * vy) / l).clamp(0.0, 1.0);
          final wx = vx - ux * k, wy = vy - uy * k;
          return wx * wx + wy * wy < 0.25;
        });
        if (near) continue;
        final t = _find(q, last);
        if (t == null) continue;
        last = t;
        _insert(t, q);
      }
    }
  }

  /// The triangle [q] is well inside of.
  int? _find(CadVec3 q, int from) {
    bool within(int i) {
      final t = triangles[i];
      for (var k = 0; k < 3; k++) {
        final a = points[t[k]], b = points[t[(k + 1) % 3]];
        final c = (b.x - a.x) * (q.y - a.y) - (b.y - a.y) * (q.x - a.x);
        if (c <= 1e-9 * (b - a).dot(b - a)) return false;
      }
      return true;
    }

    // New triangles are at the end and the next point is close by.
    for (var i = triangles.length - 1; i >= 0; i--) {
      if (within(i)) return i;
    }
    return within(from) ? from : null;
  }

  /// Splits sides that cut across the surface too far below it.
  void refine() {
    bool coarse(int a, int b) {
      if (joined?.call(a, b) ?? false) return false;
      final m = lift((points[a] + points[b]) * 0.5);
      return (m - (solid[a] + solid[b]) * 0.5).length > tolerance * 1.05 ||
          steep(a, b);
    }

    for (var round = 0; round < 12; round++) {
      final todo = [
        for (final e in _sides.keys)
          if (e ~/ _k < e % _k &&
              _sides.containsKey((e % _k) * _k + e ~/ _k) &&
              coarse(e ~/ _k, e % _k))
            e,
      ];
      if (todo.isEmpty) return;
      double length(int e) => (solid[e ~/ _k] - solid[e % _k]).length;
      todo.sort((a, b) => length(b).compareTo(length(a)));
      for (final e in todo) {
        final a = e ~/ _k, b = e % _k;
        // Splitting one may have swapped or fixed others.
        if (!_sides.containsKey(e) || !_sides.containsKey(b * _k + a)) {
          continue;
        }
        _split(a, b, (points[a] + points[b]) * 0.5);
      }
    }
  }
}
