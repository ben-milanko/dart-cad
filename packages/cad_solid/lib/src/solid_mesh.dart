import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'mesh.dart';
import 'profile.dart';
import 'solid.dart';
import 'surface.dart';
import 'triangulate.dart';

/// [solid] as triangles within [tolerance] of its faces, turning at most
/// [angle] radians from one to the next. The mesh's faces are numbered as in
/// [Solid.faces]. It is closed, with its corners exactly on the solid.
TriMesh meshSolid(
  Solid solid, {
  double tolerance = 0.05,
  double angle = math.pi / 18,
}) {
  final points = <CadVec3>[];
  final triangles = <int>[], owners = <int>[];
  final corners = <SolidVertex, int>{};
  final fineness = <SolidEdge, int>{};
  int add(CadVec3 p) {
    points.add(p);
    return points.length - 1;
  }

  // Edges are cut once, so that the faces on both sides meet exactly.
  final cuts = <SolidEdge, List<int>>{};
  void cut(SolidEdge e) {
    final level = math.pow(2, fineness[e] ?? 0).toDouble();
    cuts[e] = [
      corners[e.start] ??= add(e.start.point),
      for (final t in edgeStops(
        e,
        tolerance: tolerance / (level * level),
        angle: angle / level,
      ))
        add(e.curve.at(t)),
      corners[e.end] ??= add(e.end.point),
    ];
  }

  solid.edges.forEach(cut);
  List<List<int>> rings(SolidFace f) => [
    for (final l in f.loops)
      [
        for (final u in l)
          ...(u.reversed ? cuts[u.edge]!.reversed : cuts[u.edge]!).take(
            cuts[u.edge]!.length - 1,
          ),
      ],
  ];

  // Two curves close together can cross once they are cut into straight
  // steps. Finer steps separate them.
  final laid = <SolidFace, _FlatFace>{};
  for (var round = 0; round < 5; round++) {
    final tangled = <SolidEdge>{};
    for (final f in solid.faces) {
      if (f.uses.every((u) => cuts[u.edge]!.length == 2)) continue;
      final flat = laid[f] = _FlatFace(f, rings(f), points, tolerance, angle);
      if (flat.tangled) {
        tangled.addAll([
          for (final u in f.uses)
            if (u.edge.curve is! LineCurve) u.edge,
        ]);
      }
    }
    if (tangled.isEmpty) break;
    laid.clear();
    for (final e in tangled) {
      fineness[e] = (fineness[e] ?? 0) + 1;
      cut(e);
    }
  }

  for (final (i, f) in solid.faces.indexed) {
    final flat =
        laid.remove(f) ?? _FlatFace(f, rings(f), points, tolerance, angle);
    flat.fill();
    final names = [...flat.names, for (final p in flat.added) add(p)];
    for (final t in flat.triangles) {
      final (a, b, c) = (names[t[0]], names[t[1]], names[t[2]]);
      if (a == b || b == c || c == a) continue;
      triangles.addAll([a, b, c]);
      owners.add(i);
    }
  }

  final seams = [
    for (final e in solid.seams)
      for (var i = 1; i < cuts[e]!.length; i++) (cuts[e]![i - 1], cuts[e]![i]),
  ];
  return _compact(points, triangles, owners, seams);
}

/// Drops points that were replaced by finer ones.
TriMesh _compact(
  List<CadVec3> points,
  List<int> triangles,
  List<int> owners,
  List<(int, int)> seams,
) {
  final names = <int, int>{};
  final kept = <CadVec3>[];
  final out = [
    for (final i in triangles)
      names[i] ??= () {
        kept.add(points[i]);
        return kept.length - 1;
      }(),
  ];
  return TriMesh(
    kept,
    out,
    owners,
    smoothFaces: true,
    seams: {
      for (final (i, j) in seams)
        if ((names[i], names[j]) case (final a?, final b?))
          a < b ? (a, b) : (b, a),
    },
  );
}

/// Parameters between the ends of [e] where straight steps drawing it
/// should meet.
List<double> edgeStops(
  SolidEdge e, {
  required double tolerance,
  double angle = math.pi / 18,
}) {
  final c = e.curve;
  if (c is LineCurve) return const [];
  final sweep = e.to - e.from;
  if (c is EllipseCurve && c.isCircle) {
    final n = math.max(
      arcSteps(c.a, sweep, tolerance),
      (sweep / angle - 1e-9).ceil(),
    );
    return [for (var i = 1; i < n; i++) e.from + sweep * i / n];
  }
  final out = <double>[];
  if (c is SplineCurve) {
    return c.spline
        .part(e.from, e.to)
        .steps(tolerance, angle * 1.2)
        .skip(1)
        .toList();
  }
  void split(double a, CadVec3 pa, double b, CadVec3 pb, int depth) {
    final m = (a + b) / 2, pm = c.at(m);
    final turn = c.derivative(a).normalized().dot(c.derivative(b).normalized());
    if (depth > 1 &&
        (depth > 14 ||
            ((pm - (pa + pb) * 0.5).length <= tolerance &&
                turn >= math.cos(angle * 1.2)))) {
      return;
    }
    split(a, pa, m, pm, depth + 1);
    out.add(m);
    split(m, pm, b, pb, depth + 1);
  }

  split(e.from, e.at(0), e.to, e.at(1), 0);
  return out;
}

/// A face laid flat for filling with triangles.
class _FlatFace {
  _FlatFace(
    this.face,
    List<List<int>> rings,
    List<CadVec3> points,
    this.tolerance,
    this.angle,
  ) {
    final s = face.surface;
    for (final ring in rings) {
      final loop = <CadPolylineVertex>[];
      for (var i = 0; i < ring.length; i++) {
        final p = points[ring[i]];
        // The tip of a cone is a whole line when the cone is laid out by
        // angle and height, reaching from one neighbour's angle to the
        // other's.
        if (s is ConeSurface &&
            (p - s.tip).length < 1e-9 * (1 + s.radius + p.length)) {
          for (final j in [i + ring.length - 1, i + 1]) {
            final q = points[ring[j % ring.length]];
            loop.add(_flat(CadVec3(s.turn(q), s.profile(p).$2)));
            names.add(ring[i]);
            _solid.add(p);
          }
          continue;
        }
        loop.add(_flat(_layOut(p)));
        names.add(ring[i]);
        _solid.add(p);
      }
      _rings.add(loop);
    }
    if (s is CylinderSurface || s is ConeSurface || s is ExtrudedSurface) {
      // Straight along the height, so distances that way hardly count.
      final ys = [for (final r in _rings) ...r.map((v) => v.y)];
      final tall = ys.reduce(math.max) - ys.reduce(math.min);
      final wide = s is ExtrudedSurface ? s.curve.length / math.pi : 1;
      if (tall > 0) _squash = 0.05 * wide / tall;
    } else if (_steps case (final dx, final dy)) {
      // As many steps both ways in a square.
      _squash = dx / dy;
    }
    if (_squash != 1) {
      for (final (i, r) in _rings.indexed) {
        _rings[i] = [for (final v in r) CadPolylineVertex(v.x, v.y * _squash)];
      }
    }
    _pts.addAll([
      for (final r in _rings)
        for (final v in r) CadVec3(v.x, v.y),
    ]);
  }

  final SolidFace face;
  final double tolerance, angle;

  /// The mesh point each outline point is.
  final names = <int>[];

  /// Points inside the face, numbered after the outline's.
  final added = <CadVec3>[];

  final triangles = <List<int>>[];

  final _rings = <Loop>[];
  final _pts = <CadVec3>[];
  final _solid = <CadVec3>[];
  double _squash = 1;

  /// The triangle on the left of each directed edge.
  final _sides = <int, int>{};

  CadPolylineVertex _flat(CadVec3 q) =>
      CadPolylineVertex(q.x, face.reversed ? -q.y : q.y);

  CadVec3 _layOut(CadVec3 p) {
    final s = face.surface;
    return switch (s) {
      CylinderSurface() ||
      ConeSurface() => CadVec3((s as RevolvedSurface).turn(p), s.profile(p).$2),
      _ => s.toChart(p),
    };
  }

  /// Where [q] is in the surface's own chart.
  CadVec3 _chart(CadVec3 q) =>
      CadVec3(q.x, (face.reversed ? -q.y : q.y) / _squash);

  CadVec3 _lift(CadVec3 q) {
    final s = face.surface;
    final y = _chart(q).y;
    switch (s) {
      case CylinderSurface():
        return s.fromChart(CadVec3(q.x * s.radius, y));
      case ConeSurface():
        final r = s.radius + y * math.tan(s.slope);
        return s.frame.at(r * math.cos(q.x), r * math.sin(q.x), y);
      default:
        return s.fromChart(CadVec3(q.x, y));
    }
  }

  bool get tangled {
    if (_rings.isEmpty || loopArea(_rings.first) <= 0) return true;
    if (_box != null) return false;
    for (var i = 0; i < _rings.length; i++) {
      if (loopsCross(_rings[i])) return true;
      for (var j = i + 1; j < _rings.length; j++) {
        if (loopsCross(_rings[i], _rings[j])) return true;
      }
    }
    return false;
  }

  void fill() {
    if (_fillBox()) {
      _refine();
      return;
    }
    final t = triangulate(_rings.first, _rings.skip(1).toList());
    for (var i = 0; i < t.length; i += 3) {
      _put(triangles.length, [t[i], t[i + 1], t[i + 2]]);
    }
    final s = face.surface;
    if (s is PlaneSurface) return;
    _settle([..._sides.keys]);
    _seed();
    _refine();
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
    final p = _pts[a], q = _pts[b], r = _pts[c];
    return (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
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
      final p = _pts[a], q = _pts[b], r = _pts[c], s = _pts[d];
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

  /// Where lines across and along a free surface should be, from its first
  /// parameters on: those of the finest of a few. Half the [tolerance] each,
  /// as a diagonal is off by both.
  late final (List<double>, List<double>)? _lines = () {
    final s = face.surface;
    if (s is! SplineSurface) return null;
    List<double> finest(Iterable<BSpline> lines) =>
        [for (final l in lines) l.steps(tolerance / 2, angle)]
            .reduce((a, b) => b.length > a.length ? b : a);
    return (finest(s.across(4)), finest(s.along(4)));
  }();

  /// The outline points on each side of a free surface whose outline is a
  /// whole rectangle in its chart, from the lower left corner on, with the
  /// corners in both of their sides.
  late final List<List<int>>? _box = () {
    if (face.surface is! SplineSurface || _rings.length != 1) return null;
    final l = _rings.single, n = l.length;
    final box = CadBounds();
    for (final p in l) {
      box.add(p.x, p.y);
    }
    final ex = 1e-6 * box.width, ey = 1e-6 * box.height;
    final start = l.indexWhere(
      (p) => p.x - box.minX <= ex && p.y - box.minY <= ey,
    );
    if (start < 0) return null;
    // How far along the side, and how far off it.
    final sides = [
      (CadPolylineVertex p) => (p.x - box.minX, p.y - box.minY, ex, ey),
      (CadPolylineVertex p) => (p.y - box.minY, box.maxX - p.x, ey, ex),
      (CadPolylineVertex p) => (box.maxX - p.x, box.maxY - p.y, ex, ey),
      (CadPolylineVertex p) => (box.maxY - p.y, p.x - box.minX, ey, ex),
    ];
    final out = <List<int>>[];
    var i = start;
    for (final (k, side) in sides.indexed) {
      final long = k.isEven ? box.width : box.height;
      final own = [i % n];
      while (true) {
        final (at, _, e, _) = side(l[i % n]);
        if (at >= long - e) break;
        if (++i > start + n) return null;
        final (next, off, _, far) = side(l[i % n]);
        if (off > far || next <= at) return null;
        own.add(i % n);
      }
      out.add(own);
    }
    return i == start + n ? out : null;
  }();

  /// Fills a [_box] with a grid, joined to the points of its outline.
  bool _fillBox() {
    final sides = _box, lines = _lines, s = face.surface;
    if (sides == null || lines == null || s is! SplineSurface) return false;
    final a = _pts[sides[0].first], b = _pts[sides[1].last];
    List<double> inside(Iterable<double> all, double from, double to) {
      final row = [...all]..sort();
      final gap = (to - from) / (row.length + 1) * 0.3;
      return [
        for (final v in row)
          if (v > from + gap && v < to - gap) v,
      ];
    }

    final xs = inside(lines.$1.map((u) => (u - s.fromU) * s.paceU), a.x, b.x);
    final ys = inside(
      lines.$2.map(
        (v) => (v - s.fromV) * s.paceV * (face.reversed ? -_squash : _squash),
      ),
      a.y,
      b.y,
    );
    if (xs.isEmpty || ys.isEmpty) return false;
    final first = _pts.length, w = xs.length, h = ys.length;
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
        0 => _pts[i].x,
        1 => _pts[i].y,
        2 => -_pts[i].x,
        _ => -_pts[i].y,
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
    return true;
  }

  /// A new point inside the face.
  int _add(CadVec3 q) {
    _pts.add(q);
    final p = _lift(q);
    _solid.add(p);
    added.add(p);
    return _pts.length - 1;
  }

  /// How far apart points can be in the chart of a face that curves both
  /// ways, along its x and its y.
  late final (double, double)? _steps = () {
    final s = face.surface;
    double step(double r) => math.min(
      angle,
      r <= tolerance ? angle : 2 * math.acos(1 - tolerance / r),
    );
    switch (s) {
      case SphereSurface():
        final d = step(s.radius) * s.radius;
        return (d, d);
      case TorusSurface():
        return (step(s.radius + s.tube) * s.radius, step(s.tube) * s.tube);
      case TurnedSurface(:final curve) when !s.hasPole:
        final widest = curve.poles.fold(0.0, (r, p) => math.max(r, p.x));
        return (
          step(widest) * s.wide,
          curve.length / curve.steps(tolerance, angle).length,
        );
      case SplineSurface():
        final (u, v) = _lines!;
        return (
          (s.toU - s.fromU) * s.paceU / u.length,
          (s.toV - s.fromV) * s.paceV / v.length,
        );
      default:
        return null;
    }
  }();

  /// An even grid of points on faces that curve both ways.
  void _seed() {
    final steps = _steps;
    if (steps == null) return;
    final dx = steps.$1, dy = steps.$2 * _squash;
    final box = CadBounds();
    for (final p in _pts) {
      box.add(p.x, p.y);
    }
    final nx = (box.width / dx).round(), ny = (box.height / dy).round();
    // Finer than this is a mistake in the tolerance.
    if (nx * ny > 250000) return;
    final edge = [
      for (final r in _rings)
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
        final a = _pts[t[k]], b = _pts[t[(k + 1) % 3]];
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
  void _refine() {
    final s = face.surface;
    // A diagonal between lines turns with both.
    final limit = math.cos(angle * (s is SplineSurface ? 1.5 : 1.05));
    final normals = <int, CadVec3>{};
    CadVec3 normal(int i) => normals[i] ??= s is SplineSurface
        ? s.normalAt(_chart(_pts[i]))
        : s.normal(_solid[i]);
    bool coarse(int a, int b) {
      final p = _solid[a], q = _solid[b];
      if (names.length > a && names.length > b && names[a] == names[b]) {
        return false;
      }
      final m = _lift((_pts[a] + _pts[b]) * 0.5);
      if ((m - (p + q) * 0.5).length > tolerance * 1.05) return true;
      if (s.tip == null) return normal(a).dot(normal(b)) < limit;
      // The tip of a cone has no normal of its own.
      final na = s.normal(p + (q - p) * 1e-3);
      final nb = s.normal(q + (p - q) * 1e-3);
      return na.dot(nb) < limit;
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
      double length(int e) => (_solid[e ~/ _k] - _solid[e % _k]).length;
      todo.sort((a, b) => length(b).compareTo(length(a)));
      for (final e in todo) {
        final a = e ~/ _k, b = e % _k;
        // Splitting one may have swapped or fixed others.
        if (!_sides.containsKey(e) || !_sides.containsKey(b * _k + a)) {
          continue;
        }
        _split(a, b, (_pts[a] + _pts[b]) * 0.5);
      }
    }
  }
}
