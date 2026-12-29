import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'chart_fill.dart';
import 'curve.dart';
import 'mesh.dart';
import 'profile.dart';
import 'solid.dart';
import 'surface.dart';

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
    allSeams: true,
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
  }

  final SolidFace face;
  final double tolerance, angle;

  /// The mesh point each outline point is.
  final names = <int>[];

  /// Points inside the face, numbered after the outline's.
  final added = <CadVec3>[];

  final triangles = <List<int>>[];

  final _rings = <Loop>[];
  final _solid = <CadVec3>[];
  double _squash = 1;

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
    final s = face.surface;
    // A diagonal between lines turns with both.
    final limit = math.cos(angle * (s is SplineSurface ? 1.5 : 1.05));
    final normals = <int, CadVec3>{};
    late final ChartFill fill;
    CadVec3 normal(int i) => normals[i] ??= s is SplineSurface
        ? s.normalAt(_chart(fill.points[i]))
        : s.normal(_solid[i]);
    fill = ChartFill(
      rings: _rings,
      solid: _solid,
      lift: _lift,
      tolerance: tolerance,
      joined: (a, b) =>
          names.length > a && names.length > b && names[a] == names[b],
      steep: (a, b) {
        if (s.tip == null) return normal(a).dot(normal(b)) < limit;
        // The tip of a cone has no normal of its own.
        final p = _solid[a], q = _solid[b];
        final na = s.normal(p + (q - p) * 1e-3);
        final nb = s.normal(q + (p - q) * 1e-3);
        return na.dot(nb) < limit;
      },
    );
    if (_grid case (final sides, final xs, final ys)?) {
      fill
        ..fillBox(sides, xs, ys)
        ..refine();
    } else {
      fill.fill();
      if (s is! PlaneSurface) {
        final steps = _steps;
        fill.follow(steps == null ? null : (steps.$1, steps.$2 * _squash));
      }
    }
    added.addAll(fill.added);
    triangles.addAll(fill.triangles);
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

  /// The [_box] and the lines to fill it with, across and up.
  (List<List<int>>, List<double>, List<double>)? get _grid {
    final sides = _box, lines = _lines, s = face.surface;
    if (sides == null || lines == null || s is! SplineSurface) return null;
    final a = _rings.single[sides[0].first], b = _rings.single[sides[1].last];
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
    if (xs.isEmpty || ys.isEmpty) return null;
    return (sides, xs, ys);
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
}
