import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'solid.dart';
import 'surface.dart';
import 'triangulate.dart';

/// Finds the parts a face falls into when it is cut along edges.
class FaceGraph {
  FaceGraph(this.face);

  /// Gives the surface, and which side of it is outside.
  final SolidFace face;

  /// The parts bounded by [outline], whose edges have material on their
  /// left only, and by [cuts], which have it on both sides.
  ///
  /// Cuts that don't separate anything are left out. Throws a
  /// [SolidException] when the edges don't make closed outlines.
  List<SolidFace> parts(List<EdgeUse> outline, Set<SolidEdge> cuts) {
    final left = {...cuts};
    while (true) {
      _dropLoose(outline, left);
      final loops = _loops([
        ...outline,
        for (final e in left) ...[EdgeUse(e), EdgeUse(e, reversed: true)],
      ]);
      // An edge with the same loop on both sides is a dead end or a bridge.
      final idle = <SolidEdge>{};
      for (final l in loops) {
        final seen = <SolidEdge>{};
        for (final u in l) {
          if (!seen.add(u.edge) && left.contains(u.edge)) idle.add(u.edge);
        }
      }
      if (idle.isEmpty) return _nest(loops);
      left.removeAll(idle);
    }
  }

  void _dropLoose(List<EdgeUse> outline, Set<SolidEdge> cuts) {
    final count = <SolidVertex, int>{};
    void at(SolidEdge e, int n) {
      count[e.start] = (count[e.start] ?? 0) + n;
      count[e.end] = (count[e.end] ?? 0) + n;
    }

    for (final u in outline) {
      at(u.edge, 1);
    }
    for (final e in cuts) {
      at(e, 1);
    }
    while (true) {
      final loose = [
        for (final e in cuts)
          if (count[e.start] == 1 || count[e.end] == 1) e,
      ];
      if (loose.isEmpty) return;
      for (final e in loose) {
        at(e, -1);
        cuts.remove(e);
      }
    }
  }

  List<EdgeLoop> _loops(List<EdgeUse> uses) {
    final leaving = <SolidVertex, List<EdgeUse>>{};
    for (final u in uses) {
      (leaving[u.start] ??= []).add(u);
    }
    final next = <EdgeUse, EdgeUse>{};
    for (final u in uses) {
      final n = _next(u, leaving[u.end] ?? const []);
      if (n == null) throw _broken;
      next[u] = n;
    }
    if (next.values.toSet().length != uses.length) throw _broken;
    final done = <EdgeUse>{};
    final out = <EdgeLoop>[];
    for (final u in uses) {
      if (done.contains(u)) continue;
      final loop = <EdgeUse>[];
      var at = u;
      while (done.add(at)) {
        loop.add(at);
        at = next[at]!;
      }
      out.add(loop);
    }
    return out;
  }

  static const _broken = SolidException(
    'A face could not be divided where the solids meet.',
  );

  /// The way on from the end of [u] that keeps closest to its left.
  EdgeUse? _next(EdgeUse u, List<EdgeUse> ways) {
    if (ways.length < 2) return ways.firstOrNull;
    const same = 1e-5;
    final back = u.opposite;
    final from = _angle(back);
    EdgeUse? best;
    var least = double.infinity;
    for (final w in ways) {
      double turn;
      if (w.edge == u.edge && w.reversed != u.reversed) {
        turn = 2 * math.pi;
      } else {
        turn = _turn(from - _angle(w));
        if (turn < same || turn > 2 * math.pi - same) turn = _part(back, w);
      }
      if (best == null ||
          turn < least - same ||
          (turn < least + same && _part(best, w) > math.pi)) {
        best = w;
        least = turn;
      }
    }
    return best;
  }

  /// The angle in the chart at which [u] leaves its start.
  double _angle(EdgeUse u) {
    final h = 1e-4 * _length(u.edge), p = _along(u, 0);
    // Second order accurate, from three points.
    final d = (_along(u, h) - p) * 4 - (_along(u, 2 * h) - p);
    return math.atan2(d.y, d.x);
  }

  /// The clockwise turn from [a] to [b], which leave in the same direction
  /// but part company a bit further on.
  double _part(EdgeUse a, EdgeUse b) {
    final reach = 0.1 * math.min(_length(a.edge), _length(b.edge));
    double far(EdgeUse u) {
      final d = _along(u, reach) - _along(u, 0);
      return math.atan2(d.y, d.x);
    }

    return _turn(far(a) - far(b));
  }

  /// The chart point about a [distance] along [u].
  CadVec3 _along(EdgeUse u, double distance) {
    final e = u.edge, t = u.reversed ? e.to : e.from;
    final step = math.min(
      distance / e.curve.derivative(t).length,
      e.to - e.from,
    );
    return face.toChart(e.curve.at(u.reversed ? t - step : t + step));
  }

  static double _length(SolidEdge e) =>
      (e.start.point - e.middle).length + (e.middle - e.end.point).length;

  /// [a] as an angle from 0 up to a full turn.
  static double _turn(double a) {
    final t = a % (2 * math.pi);
    return t < 0 ? t + 2 * math.pi : t;
  }

  /// Groups loops into faces, holes with the outline around them.
  List<SolidFace> _nest(List<EdgeLoop> loops) {
    final outers = <(EdgeLoop, double, SolidFace)>[];
    final holes = <EdgeLoop>[];
    for (final l in loops) {
      final a = chartArea(l, face.toChart);
      if (a > 0) {
        outers.add((
          l,
          a,
          SolidFace(face.surface, [l], reversed: face.reversed),
        ));
      } else {
        holes.add(l);
      }
    }
    outers.sort((a, b) => a.$2.compareTo(b.$2));
    final inside = {for (final o in outers) o.$1: <EdgeLoop>[]};
    for (final h in holes) {
      final edges = {for (final u in h) u.edge};
      final p = face.toChart(h.first.at(0.5));
      final home = outers
          .where(
            (o) =>
                !o.$1.any((u) => edges.contains(u.edge)) &&
                o.$3.chartContains(p),
          )
          .firstOrNull;
      if (home == null) throw _broken;
      inside[home.$1]!.add(h);
    }
    return [
      for (final (l, _, _) in outers)
        SolidFace(face.surface, [l, ...inside[l]!], reversed: face.reversed),
    ];
  }
}

/// The area within [loop] in a face's chart, negative for a clockwise loop.
double chartArea(EdgeLoop loop, CadVec3 Function(CadVec3) chart) {
  final o = chart(loop.first.at(0));
  double cross(CadVec3 a, CadVec3 b) => a.x * b.y - b.x * a.y;
  var sum = 0.0;
  for (final u in loop) {
    final straight =
        u.edge.curve is LineCurve && chartSegments(u, chart).length == 1;
    final stops = straight ? const [0.0, 1.0] : u.edge.fractions(16);
    double at(double k) => u.reversed ? 1 - k : k;
    final n = stops.length - 1;
    var a = chart(u.at(0)) - o;
    for (var i = 1; i <= n; i++) {
      final from = at(stops[u.reversed ? n - i + 1 : i - 1]);
      final to = at(stops[u.reversed ? n - i : i]);
      final b = chart(u.at(to)) - o;
      sum += cross(a, b);
      if (!straight) {
        // A parabola through the middle covers 4/3 of its triangle.
        final m = chart(u.at((from + to) / 2)) - o;
        sum += cross(m - a, b - m) * 4 / 3;
      }
      a = b;
    }
  }
  return sum / 2;
}

/// Up to [count] points well inside [f], the roomiest places first.
List<CadVec3> pointsInside(SolidFace f, int count, double tolerance) {
  // How wide the face is, give or take.
  var area = 0.0, around = 0.0;
  for (final l in f.outline) {
    for (final s in l) {
      area += (s.a.x * s.b.y - s.b.x * s.a.y) / 2;
      around += (s.b - s.a).length;
    }
  }
  final width = 2 * area.abs() / around;
  double clearance(CadVec3 q) {
    var least = double.infinity;
    for (final l in f.outline) {
      for (final s in l) {
        final d = s.b - s.a, n = d.dot(d);
        final k = n == 0 ? 0.0 : ((q - s.a).dot(d) / n).clamp(0.0, 1.0);
        least = math.min(least, (s.a + d * k - q).length - s.sag);
      }
    }
    return least;
  }

  // Curves may need finer steps before a thin face shows up properly, or at
  // all.
  var rest = const <CadVec3>[];
  for (final pieces in [6, 24, 96]) {
    final rings = [
      for (final l in f.loops)
        <CadPolylineVertex>[
          for (final u in l)
            for (final s in chartSegments(u, f.toChart, pieces: pieces))
              CadPolylineVertex(s.a.x, s.a.y),
        ],
    ];
    if (rings.any((r) => r.length < 3)) continue;
    final pts = [for (final r in rings) ...r];
    final t = triangulate(rings.first, rings.skip(1).toList());
    final found = <(double, CadVec3)>[];
    for (var i = 0; i < t.length; i += 3) {
      final a = pts[t[i]], b = pts[t[i + 1]], c = pts[t[i + 2]];
      final area = (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
      if (area <= 0) continue;
      final longest = [
        math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2),
        math.pow(c.x - b.x, 2) + math.pow(c.y - b.y, 2),
        math.pow(a.x - c.x, 2) + math.pow(a.y - c.y, 2),
      ].reduce(math.max);
      found.add((
        area / math.sqrt(longest),
        CadVec3((a.x + b.x + c.x) / 3, (a.y + b.y + c.y) / 3),
      ));
    }
    found.sort((a, b) => b.$1.compareTo(a.$1));
    final roomy = [
      for (final (_, q) in found.take(4 * count)) (clearance(q), q),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    final out = <CadVec3>[];
    for (final (_, q) in roomy) {
      final p = f.fromChart(q);
      if (f.locate(p, tolerance) == Containment.inside) out.add(p);
      if (out.length == count) break;
    }
    if (out.isEmpty) continue;
    if (roomy.first.$1 > width / 10) return out;
    rest = out;
  }
  return rest;
}

/// Whether two faces lie in the same surface, as far as the smaller of
/// them reaches.
bool sameSurface(SolidFace f, SolidFace g, double tolerance) {
  final s = f.surface, t = g.surface;
  if (s.runtimeType != t.runtimeType) return false;
  if (s is SphereSurface && t is SphereSurface) {
    return (s.frame.origin - t.frame.origin).length <= tolerance &&
        (s.radius - t.radius).abs() <= tolerance;
  }
  if (s is CylinderSurface && t is CylinderSurface) {
    if ((s.radius - t.radius).abs() > 2 * tolerance) return false;
  }
  if (s is TorusSurface && t is TorusSurface) {
    if ((s.radius - t.radius).abs() > tolerance ||
        (s.tube - t.tube).abs() > tolerance) {
      return false;
    }
  }
  final small = f.bounds.diagonal <= g.bounds.diagonal;
  final by = small ? f : g, on = small ? t : s;
  return by.uses.every(
        (u) => [
          0.0,
          0.25,
          0.5,
          0.75,
        ].every((k) => on.distance(u.at(k)).abs() <= tolerance),
      ) &&
      pointsInside(
        by,
        3,
        tolerance,
      ).every((p) => on.distance(p).abs() <= tolerance);
}
