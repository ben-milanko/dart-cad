import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'face_graph.dart';
import 'solid.dart';
import 'solid_tidy.dart';
import 'surface.dart';
import 'surface_crossing.dart';

/// How two solids are combined.
enum SolidOperation { union, subtract, intersect }

/// The solid with everything that is in [a] or [b].
///
/// Like [subtractSolids] and [intersectSolids], this checks its own result
/// and throws a [SolidException] rather than return a doubtful one.
Solid uniteSolids(Solid a, Solid b) =>
    combineSolids(a, b, SolidOperation.union);

/// [a] with [b] cut out of it.
Solid subtractSolids(Solid a, Solid b) =>
    combineSolids(a, b, SolidOperation.subtract);

/// The solid with everything that is in both [a] and [b]. Empty when they
/// only touch.
Solid intersectSolids(Solid a, Solid b) =>
    combineSolids(a, b, SolidOperation.intersect);

/// [a] and [b] combined by [operation].
Solid combineSolids(Solid a, Solid b, SolidOperation operation) {
  final union = operation == SolidOperation.union;
  if (a.isEmpty) return union ? b : a;
  if (b.isEmpty) return operation == SolidOperation.intersect ? b : a;
  final combined = _Combination(a, b, operation);
  if (!a.bounds.touches(b.bounds, combined.tolerance)) {
    return switch (operation) {
      SolidOperation.union => Solid([...a.lumps, ...b.lumps]),
      SolidOperation.subtract => a,
      SolidOperation.intersect => Solid.empty,
    };
  }
  return combined.run();
}

/// Where part of one solid's skin is relative to the other solid: also on
/// its skin, facing the same way ([same]) or the other way ([opposite]).
enum _Side { inside, outside, same, opposite }

class _Combination {
  _Combination(this.a, this.b, this.operation) {
    final box = Box3()
      ..addBox(a.bounds)
      ..addBox(b.bounds);
    final far = math.max(box.lo.length, box.hi.length);
    tolerance = math.max(1e-7 * box.diagonal, 1e-12 * far);
  }

  final Solid a, b;
  final SolidOperation operation;

  /// Points closer than this are one.
  late final double tolerance;

  /// How far a corner may be from a curve that goes through it.
  double get near => 1.5 * tolerance;

  // Corners of the result, found by position.
  final _corners = <int, List<SolidVertex>>{};
  final _all = <SolidVertex>[];

  /// The pieces edges and crossings are cut into, by their ends.
  final _pieces = <(SolidVertex, SolidVertex), List<SolidEdge>>{};

  /// Pieces that are more than just part of one solid's own edges.
  final _shared = <SolidEdge>{};
  final _of = <SolidEdge, Set<Solid>>{};

  final _same = <(SolidFace, SolidFace)>{};

  Solid run() {
    for (final s in [a, b]) {
      for (final v in s.vertices) {
        _corner(v.point);
      }
    }
    final seeds = <(SolidFace, SolidFace), List<CadVec3>>{};
    _edgesThroughFaces(a, b, (fa, fb, p) => (seeds[(fa, fb)] ??= []).add(p));
    _edgesThroughFaces(b, a, (fb, fa, p) => (seeds[(fa, fb)] ??= []).add(p));
    _edgesThroughEdges();

    final crossings = <(SolidFace, SolidFace, Curve3)>[];
    for (final fa in a.faces) {
      for (final fb in b.faces) {
        if (!fa.bounds.touches(fb.bounds, tolerance)) continue;
        if (sameSurface(fa, fb, tolerance)) {
          _same.add((fa, fb));
          continue;
        }
        final (:curves, :corners) = crossFaces(
          fa,
          fb,
          tolerance,
          seeds: seeds[(fa, fb)] ?? const [],
        );
        for (final p in corners) {
          if (_onBoth(fa, fb, p)) _corner(p);
        }
        for (final c in curves) {
          crossings.add((fa, fb, c));
        }
      }
    }
    // Curves that meet no edge get corners of their own, before anything is
    // cut at the corners.
    final cuts = [
      for (final (fa, fb, c) in crossings) (fa, fb, c, _stops(fa, fb, c)),
    ];

    final own = <SolidEdge, List<EdgeUse>>{};
    for (final s in [a, b]) {
      for (final e in s.edges) {
        own[e] = _cutEdge(e);
        for (final u in own[e]!) {
          (_of[u.edge] ??= {}).add(s);
        }
      }
    }
    for (final (fa, fb, c, stops) in cuts) {
      for (var i = 0; i + 1 < stops.length; i++) {
        final (t0, v0) = stops[i];
        final (t1, v1) = stops[i + 1];
        if (v0 == v1) continue;
        final on = [
          0.5,
          0.1,
          0.3,
          0.7,
          0.9,
        ].map((k) => _onBoth(fa, fb, c.at(t0 + (t1 - t0) * k)));
        if (!on.first) continue;
        // Leaving a face between corners means one was missed.
        if (!on.every((k) => k)) throw _doubtful;
        _shared.add(_piece(SolidEdge(c, t0, t1, v0, v1)).edge);
      }
    }

    final kept = <SolidFace>[];
    for (final (s, other) in [(a, b), (b, a)]) {
      for (final f in s.faces) {
        for (final part in _divide(f, s, own)) {
          final (side, p) = _side(part, f, other);
          final keep = switch (operation) {
            SolidOperation.union =>
              side == _Side.outside || (side == _Side.same && s == a),
            SolidOperation.intersect =>
              side == _Side.inside || (side == _Side.same && s == a),
            SolidOperation.subtract =>
              s == a
                  ? side == _Side.outside || side == _Side.opposite
                  : side == _Side.inside,
          };
          final flip = operation == SolidOperation.subtract && s == b;
          // The second of two faces in the same place says nothing new.
          final twice = side == _Side.same || side == _Side.opposite;
          if (!twice || s == a) {
            _check(part, p, kept: keep, flipped: flip);
          }
          if (!keep) continue;
          kept.add(flip ? part.flipped() : part);
        }
      }
    }
    if (kept.isEmpty) return Solid.empty;
    final result = tidySolid(assembleSolid(kept), tolerance);
    if (result.problems(tolerance: 5 * tolerance).isNotEmpty) throw _doubtful;
    return result;
  }

  static const _doubtful = SolidException(
    'The solids meet in a way that could not be worked out reliably. '
    'Moving one of them slightly may help.',
  );

  static int _cellHash(int x, int y, int z) =>
      ((x * 73856093) ^ (y * 19349663) ^ (z * 83492791)) & 0x3FFFFFFF;

  /// The corner at [p], new unless there is one within the tolerance.
  SolidVertex _corner(CadVec3 p) {
    final invSize = 0.25 / tolerance;
    final fx = p.x * invSize, fy = p.y * invSize, fz = p.z * invSize;
    final x0 = fx.floor(), y0 = fy.floor(), z0 = fz.floor();
    final x1 = fx - x0 < 0.5 ? x0 - 1 : x0 + 1;
    final y1 = fy - y0 < 0.5 ? y0 - 1 : y0 + 1;
    final z1 = fz - z0 < 0.5 ? z0 - 1 : z0 + 1;
    final px = p.x, py = p.y, pz = p.z, tol2 = tolerance * tolerance;
    for (var ix = 0; ix < 2; ix++) {
      final u = ix == 0 ? x0 : x1;
      final hu = u * 73856093;
      for (var iy = 0; iy < 2; iy++) {
        final v = iy == 0 ? y0 : y1;
        final huv = hu ^ (v * 19349663);
        for (var iz = 0; iz < 2; iz++) {
          final w = iz == 0 ? z0 : z1;
          final bucket = _corners[(huv ^ (w * 83492791)) & 0x3FFFFFFF];
          if (bucket == null) continue;
          for (var b = 0; b < bucket.length; b++) {
            final c = bucket[b];
            final cp = c.point;
            final dx = cp.x - px, dy = cp.y - py, dz = cp.z - pz;
            if (dx * dx + dy * dy + dz * dz <= tol2) return c;
          }
        }
      }
    }
    final c = SolidVertex(p);
    (_corners[_cellHash(x0, y0, z0)] ??= []).add(c);
    _all.add(c);
    return c;
  }

  bool _onBoth(SolidFace f, SolidFace g, CadVec3 p) =>
      f.locate(p, near) != Containment.outside &&
      g.locate(p, near) != Containment.outside;

  /// Makes corners where edges of [s] go through or touch faces of [other].
  void _edgesThroughFaces(
    Solid s,
    Solid other,
    void Function(SolidFace, SolidFace, CadVec3) found,
  ) {
    final beside = Map<SolidEdge, List<SolidFace>>.identity();
    for (final f in s.faces) {
      for (final u in f.uses) {
        (beside[u.edge] ??= []).add(f);
      }
    }
    for (final e in s.edges) {
      final eb = e.bounds;
      for (final f in other.faces) {
        if (!eb.touches(f.bounds, tolerance)) continue;
        for (final t in _hits(e, f.surface)) {
          final p = e.curve.at(t);
          if (f.locate(p, near) == Containment.outside) continue;
          _corner(p);
          for (final g in beside[e]!) {
            found(g, f, p);
          }
        }
      }
    }
  }

  /// Parameters where [e] crosses or touches [s]; none when it runs along.
  List<double> _hits(SolidEdge e, Surface s) {
    final c = e.curve;
    if (c is LineCurve && s is PlaneSurface) {
      final u = s.distance(c.at(e.from)), v = s.distance(c.at(e.to));
      if (u.abs() <= tolerance && v.abs() <= tolerance) return const [];
      if (u.abs() <= tolerance * 1e-3) return [e.from];
      if (v.abs() <= tolerance * 1e-3) return [e.to];
      if (u < 0 == v < 0) return const [];
      return [e.from + (e.to - e.from) * u / (u - v)];
    }
    if (c is LineCurve && s is CylinderSurface) {
      final sf = s.frame;
      final rel = c.origin - sf.origin;
      final rx = rel.dot(sf.x), ry = rel.dot(sf.y);
      final dx = c.direction.dot(sf.x), dy = c.direction.dot(sf.y);
      final qa = dx * dx + dy * dy;
      final r = s.radius;
      final band = 1e-6 * (r + e.to - e.from) + 10 * tolerance;
      if (qa <= 1e-18) {
        return const [];
      }
      final qb = rx * dx + ry * dy;
      final r2 = rx * rx + ry * ry;
      final rMin2 = r2 - qb * qb / qa;
      final rMin = rMin2 <= 0 ? 0.0 : math.sqrt(rMin2);
      if (rMin > r + band) return const [];
      if (rMin < r - band) {
        final disc = qb * qb - qa * (r2 - r * r);
        if (disc > 0) {
          final sq = math.sqrt(disc);
          final t1 = (-qb - sq) / qa, t2 = (-qb + sq) / qa;
          final out = <double>[];
          if (t1 >= e.from && t1 <= e.to) out.add(t1);
          if (t2 >= e.from && t2 <= e.to) out.add(t2);
          return out;
        }
        return const [];
      }
    }
    if (c is EllipseCurve && s is PlaneSurface) {
      final n = s.frame.z;
      final c0 = s.distance(c.center);
      final ca = c.a * c.x.dot(n);
      final cb = c.b * c.y.dot(n);
      final amp = math.sqrt(ca * ca + cb * cb);
      final band = 1e-6 * (amp + c0.abs()) + 10 * tolerance;
      if (amp <= tolerance && c0.abs() <= tolerance) return const [];
      if (c0.abs() > amp + band) return const [];
      if (c0.abs() < amp - band) {
        final phi = math.atan2(cb, ca);
        final delta = math.acos((-c0 / amp).clamp(-1.0, 1.0));
        final out = <double>[];
        for (var sign = -1; sign <= 1; sign += 2) {
          var t = phi + sign * delta;
          t += 2 * math.pi * ((e.from - t) / (2 * math.pi)).ceil();
          while (t <= e.to) {
            out.add(t);
            t += 2 * math.pi;
          }
        }
        if (out.length > 1) out.sort();
        return out;
      }
    }
    final roots = functionRoots(
      (t) => s.distance(c.at(t)),
      e.from,
      e.to,
      tolerance,
      samples: c is LineCurve ? 32 : 48,
    );
    return [for (final r in roots ?? const <Root>[]) r.at];
  }

  /// Makes corners where edges of the two solids cross each other, which
  /// matters where both lie in the same surface.
  void _edgesThroughEdges() {
    for (final e in a.edges) {
      for (final g in b.edges) {
        if (!e.bounds.touches(g.bounds, tolerance)) continue;
        final c = e.curve, d = g.curve;
        if (c is LineCurve && d is LineCurve) {
          final n = c.direction.cross(d.direction), l = n.dot(n);
          // Parallel ones meet at ends, which are corners already.
          if (l < 1e-18) continue;
          final o = d.origin - c.origin;
          final p = c.at(o.cross(d.direction).dot(n) / l);
          if (e.distance(p) <= tolerance && g.distance(p) <= tolerance) {
            _corner(p);
          }
          continue;
        }
        _closeCalls(e, g);
      }
    }
  }

  void _closeCalls(SolidEdge e, SolidEdge g) {
    const n = 24;
    final step = (e.to - e.from) / n;
    double off(double t) => g.distance(e.curve.at(t));
    final v = [for (var i = 0; i <= n; i++) off(e.from + step * i)];
    for (var i = 0; i <= n; i++) {
      final lo = math.max(i - 1, 0), hi = math.min(i + 1, n);
      if (v[lo] < v[i] || v[hi] < v[i]) continue;
      // Edges that run together end at corners already.
      if (i != lo && v[lo] <= tolerance || i != hi && v[hi] <= tolerance) {
        continue;
      }
      var p = e.from + step * lo, q = e.from + step * hi;
      for (var k = 0; k < 80 && q - p > 1e-12 * (q.abs() + p.abs()); k++) {
        final s = p + (q - p) * 0.382, t = p + (q - p) * 0.618;
        if (off(s) < off(t)) {
          q = t;
        } else {
          p = s;
        }
      }
      final t = (p + q) / 2;
      if (off(t) <= tolerance) _corner(e.curve.at(t));
    }
  }

  /// Corners along a crossing in order, with their parameters. A closed one
  /// ends with its first corner again.
  List<(double, SolidVertex)> _stops(SolidFace f, SolidFace g, Curve3 c) {
    final found = <(double, SolidVertex)>[];
    final period = c.period;
    void look() {
      found.clear();
      for (final v in _all) {
        if (!f.bounds.contains(v.point, near) ||
            !g.bounds.contains(v.point, near)) {
          continue;
        }
        var t = c.nearest(v.point);
        if ((c.at(t) - v.point).length > near) continue;
        if (period != null) t -= period * (t / period).floorToDouble();
        found.add((t, v));
        // An open curve can come back to where it began.
        if (c is CrossingCurve && !c.closed) {
          final other = t < c.length / 2 ? c.length : 0.0;
          if ((c.at(other) - v.point).length <= near) found.add((other, v));
        }
      }
      found.sort((a, b) => a.$1.compareTo(b.$1));
    }

    look();
    if (period == null) {
      if (found.length > 1 && found.first.$2 == found.last.$2) {
        // Edges need two different ends.
        final t = (found.first.$1 + found.last.$1) / 2;
        if (found.length == 2 && _onBoth(f, g, c.at(t))) {
          _corner(c.at(t));
          look();
        }
      }
      return found;
    }
    if (found.length < 2) {
      // Nothing in between: it is wholly in both faces, or not at all.
      final t = found.isEmpty ? 0.0 : found.first.$1;
      final ways = [0.13, 0.37, 0.5, 0.71].map((k) => c.at(t + k * period));
      if (!ways.every((p) => _onBoth(f, g, p))) return const [];
      if (found.isEmpty) _corner(c.at(t));
      _corner(c.at(t + period / 2));
      look();
    }
    if (found.length < 2) return const [];
    return [...found, (found.first.$1 + period, found.first.$2)];
  }

  /// [e] cut at every corner on it.
  List<EdgeUse> _cutEdge(SolidEdge e) {
    final start = _corner(e.start.point), end = _corner(e.end.point);
    final on = <(double, SolidVertex)>[];
    for (final v in _all) {
      if (v == start || v == end) continue;
      if (!e.bounds.contains(v.point, near)) continue;
      final t = e.nearest(v.point);
      if (t <= e.from || t >= e.to) continue;
      if ((e.curve.at(t) - v.point).length <= near) on.add((t, v));
    }
    on.sort((a, b) => a.$1.compareTo(b.$1));
    final stops = [(e.from, start), ...on, (e.to, end)];
    return [
      for (var i = 0; i + 1 < stops.length; i++)
        if (stops[i].$2 != stops[i + 1].$2)
          _piece(
            SolidEdge(
              e.curve,
              stops[i].$1,
              stops[i + 1].$1,
              stops[i].$2,
              stops[i + 1].$2,
            ),
          ),
    ];
  }

  /// [e], or the piece already there that runs the same way or back.
  EdgeUse _piece(SolidEdge e) {
    final m = e.middle;
    final limit = 2 * near;
    final fwd = _pieces[(e.start, e.end)];
    if (fwd != null) {
      for (var i = 0; i < fwd.length; i++) {
        final p = fwd[i];
        if (p.distance(m) <= limit) return EdgeUse(p);
      }
    }
    final rev = _pieces[(e.end, e.start)];
    if (rev != null) {
      for (var i = 0; i < rev.length; i++) {
        final p = rev[i];
        if (p.distance(m) <= limit) return EdgeUse(p, reversed: true);
      }
    }
    (_pieces[(e.start, e.end)] ??= []).add(e);
    return EdgeUse(e);
  }

  /// The parts [f] of [s] is cut into.
  List<SolidFace> _divide(
    SolidFace f,
    Solid s,
    Map<SolidEdge, List<EdgeUse>> own,
  ) {
    final loops = [
      for (final l in f.loops)
        [
          for (final u in l)
            ...(u.reversed
                ? own[u.edge]!.reversed.map((p) => p.opposite)
                : own[u.edge]!),
        ],
    ];
    final outline = [for (final l in loops) ...l];
    final mine = {for (final u in outline) u.edge};
    final cuts = <SolidEdge>{};
    for (final list in _pieces.values) {
      for (final p in list) {
        if (mine.contains(p) || !p.bounds.touches(f.bounds, near)) continue;
        final of = _of[p];
        if (!_shared.contains(p) && of!.length == 1 && of.contains(s)) continue;
        if (f.locate(p.middle, near) != Containment.inside) continue;
        if ([
          0.2,
          0.8,
        ].any((k) => f.locate(p.at(k), near) == Containment.outside)) {
          continue;
        }
        cuts.add(p);
      }
    }
    // A face can also be pinched where one of its corners is on its edge.
    if (cuts.isEmpty) {
      final corners = <SolidVertex>{};
      if (outline.every((u) => corners.add(u.start))) {
        return [SolidFace(f.surface, loops, reversed: f.reversed)];
      }
    }
    return FaceGraph(f).parts(outline, cuts);
  }

  /// Which side of [other] a part of [whole] is on, and a point of it that
  /// says so.
  (_Side, CadVec3) _side(SolidFace part, SolidFace whole, Solid other) {
    (_Side, CadVec3)? all;
    var sure = 0;
    for (final p in pointsInside(part, 5, near)) {
      final side = _sideAt(p, whole, other);
      if (side == null) continue;
      // Parts on both sides mean a crossing was missed.
      if (all != null && side != all.$1) throw _doubtful;
      all ??= (side, p);
      if (++sure == 3) break;
    }
    if (all == null) throw _doubtful;
    return all;
  }

  _Side? _sideAt(CadVec3 p, SolidFace f, Solid other) {
    for (final g in other.faces) {
      if (g.locate(p, near) == Containment.outside) continue;
      if (!_same.contains((f, g)) && !_same.contains((g, f))) return null;
      return f.normal(p).dot(g.normal(p)) > 0 ? _Side.same : _Side.opposite;
    }
    return switch (other.locate(p, tolerance: tolerance)) {
      Containment.inside => _Side.inside,
      Containment.outside => _Side.outside,
      Containment.boundary => null,
    };
  }

  /// Asks the original solids what is on both sides of [part] at [p], and
  /// throws unless there is material on just one side exactly when it is
  /// [kept].
  void _check(
    SolidFace part,
    CadVec3 p, {
    required bool kept,
    required bool flipped,
  }) {
    bool? solid(CadVec3 q) {
      final u = a.locate(q, tolerance: tolerance);
      final v = b.locate(q, tolerance: tolerance);
      if (u == Containment.boundary || v == Containment.boundary) return null;
      final x = u == Containment.inside, y = v == Containment.inside;
      return switch (operation) {
        SolidOperation.union => x || y,
        SolidOperation.subtract => x && !y,
        SolidOperation.intersect => x && y,
      };
    }

    // Close up for the sake of thin walls, if further away looks wrong.
    for (final far in [20, 3]) {
      final n = part.normal(p) * (far * tolerance);
      final front = solid(p + n), back = solid(p - n);
      if (front == null || back == null) return;
      if (kept ? front == flipped && back != flipped : front == back) return;
    }
    throw _doubtful;
  }
}

/// Joins faces that share edges into shells and lumps.
///
/// Every edge must have a face on each side. Where more than two meet at an
/// edge, it is doubled so that each copy joins the two with material between
/// them. Throws a [SolidException] when the faces don't close.
Solid assembleSolid(List<SolidFace> faces) {
  final uses = <SolidEdge, List<(int, EdgeUse)>>{};
  for (final (i, f) in faces.indexed) {
    for (final u in f.uses) {
      (uses[u.edge] ??= []).add((i, u));
    }
  }
  const open = SolidException(
    'The solids meet in a way that leaves the result open.',
  );
  final group = [for (var i = 0; i < faces.length; i++) i];
  int root(int i) {
    while (group[i] != i) {
      i = group[i] = group[group[i]];
    }
    return i;
  }

  final copies = <(int, EdgeUse), SolidEdge>{};
  for (final MapEntry(key: e, value: list) in uses.entries) {
    final back = list.where((u) => u.$2.reversed).length;
    if (back * 2 != list.length) throw open;
    if (list.length == 2) {
      group[root(list[0].$1)] = root(list[1].$1);
      continue;
    }
    var first = true;
    for (final (one, two) in _pairs(e, list, faces)) {
      group[root(one.$1)] = root(two.$1);
      if (!first) {
        final copy = SolidEdge(e.curve, e.from, e.to, e.start, e.end);
        copies[one] = copy;
        copies[two] = copy;
      }
      first = false;
    }
  }
  final shells = <int, List<SolidFace>>{};
  for (final (i, f) in faces.indexed) {
    (shells[root(i)] ??= []).add(
      copies.isEmpty
          ? f
          : SolidFace(f.surface, [
              for (final l in f.loops)
                [
                  for (final u in l)
                    EdgeUse(copies[(i, u)] ?? u.edge, reversed: u.reversed),
                ],
            ], reversed: f.reversed),
    );
  }
  return _lumps([for (final s in shells.values) SolidShell(s)]);
}

typedef _FaceUse = (int, EdgeUse);

/// The uses of [e] in pairs that have material between them.
List<(_FaceUse, _FaceUse)> _pairs(
  SolidEdge e,
  List<_FaceUse> uses,
  List<SolidFace> faces,
) {
  final p = e.middle;
  final along = e.curve.derivative((e.from + e.to) / 2).normalized();
  final x = ocsAxes(along).$1, y = along.cross(x);
  final reach = 1e-3 * (e.end.point - e.start.point).length;
  // Around the edge: where each face goes, and whether its material is on
  // the side of increasing angles.
  final around = [
    for (final u in uses)
      () {
        final f = faces[u.$1], n = f.normal(p);
        final into = n.cross(u.$2.reversed ? along * -1 : along);
        final d = f.surface.project(p + into * reach) - p;
        return (
          angle: math.atan2(d.dot(y), d.dot(x)),
          up: along.cross(into).dot(n) < 0,
          use: u,
        );
      }(),
  ]..sort((a, b) => a.angle.compareTo(b.angle));
  final out = <(_FaceUse, _FaceUse)>[];
  for (var i = 0; i < around.length; i++) {
    final a = around[i], b = around[(i + 1) % around.length];
    if (!a.up) continue;
    final gap = (b.angle - a.angle) % (2 * math.pi);
    if (b.up || gap < 1e-7) {
      throw const SolidException(
        'Several faces meet along one edge in a way that is not clear.',
      );
    }
    out.add((a.use, b.use));
  }
  return out;
}

Solid _lumps(List<SolidShell> shells) {
  if (shells.length == 1) return Solid([SolidLump(shells.single)]);
  // Just within the material is inside an outer shell, but outside the wall
  // of a void, which faces inwards.
  final outer = <(double, SolidShell, List<SolidShell>)>[];
  final voids = <SolidShell>[];
  for (final s in shells) {
    final alone = Solid([SolidLump(s)]);
    final size = alone.bounds.diagonal;
    int? within;
    for (final f in s.faces) {
      for (final p in pointsInside(f, 2, 1e-7 * size)) {
        within ??= alone.enclosure(p - f.normal(p) * (1e-7 * size));
      }
      if (within != null) break;
    }
    if (within == 1) {
      outer.add((size, s, []));
    } else {
      voids.add(s);
    }
  }
  outer.sort((a, b) => a.$1.compareTo(b.$1));
  for (final v in voids) {
    final p = v.faces.first.uses.first.at(0.5);
    final home = outer
        .where(
          (o) =>
              Solid([SolidLump(o.$2)]).locate(p, tolerance: 0) ==
              Containment.inside,
        )
        .firstOrNull;
    if (home == null) {
      throw const SolidException(
        'The result has a hollow that is not inside anything.',
      );
    }
    home.$3.add(v);
  }
  return Solid([for (final (_, s, v) in outer) SolidLump(s, v)]);
}
