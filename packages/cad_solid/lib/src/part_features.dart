import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'mate.dart';
import 'mesh.dart';

/// Something on a part that a mate can hold on to.
class PartFeature {
  const PartFeature(
    this.anchor, {
    this.triangles = const [],
    this.edges = const [],
  });

  final MateAnchor anchor;

  /// Triangles of the mesh it covers, for a face or the wall of a hole.
  final List<int> triangles;

  /// The line it runs along, for an edge, as pairs of points of the mesh.
  final List<(int, int)> edges;
}

/// The flat faces, hole and shaft walls, straight and round edges, and
/// corners of a mesh. They are worked out from its shape alone, so it can
/// come from anywhere.
class PartFeatures {
  factory PartFeatures.of(TriMesh mesh) =>
      _cache[mesh] ??= _Finder(mesh).find();

  PartFeatures._(this.mesh, this.faces, this.edges, this.corners)
    : _byTriangle = {
        for (final f in faces)
          for (final t in f.triangles) t: f,
      };

  static final _cache = Expando<PartFeatures>();

  final TriMesh mesh;

  /// Planes, and walls that are part of a cylinder, whose anchor is the
  /// cylinder's middle line.
  final List<PartFeature> faces;

  /// Straight edges, and round ones, whose anchor is a line through their
  /// centre.
  final List<PartFeature> edges;

  /// Points where edges end.
  final List<PartFeature> corners;

  final Map<int, PartFeature> _byTriangle;

  /// The face that triangle [i] is part of; null on a cone, a ball or a
  /// free-form surface.
  PartFeature? faceOf(int i) => _byTriangle[i];

  /// What [old], an anchor on an earlier shape of this part, most likely is
  /// now: something of the same kind that points the same way, as near as
  /// can be. Null when there is nothing like it.
  MateAnchor? find(MateAnchor old) {
    MateAnchor? best;
    var least = double.infinity;
    for (final f
        in old.kind == AnchorKind.point ? corners : faces.followedBy(edges)) {
      final a = f.anchor;
      if (a.kind != old.kind || (a.radius == null) != (old.radius == null)) {
        continue;
      }
      var turn = a.direction.dot(old.direction);
      if (a.kind == AnchorKind.axis) turn = turn.abs();
      if (a.kind != AnchorKind.point && turn < 0.9999) continue;
      final d = a.point - old.point;
      final along = d.dot(old.direction).abs();
      final across = (d - old.direction * d.dot(old.direction)).length;
      // A plane is the same one however far its middle has gone sideways,
      // and a line however far along.
      final (off, slide) = switch (a.kind) {
        AnchorKind.plane => (along, across),
        AnchorKind.axis => (across, along),
        AnchorKind.point => (d.length, 0.0),
      };
      final score =
          off + slide * 0.01 + ((a.radius ?? 0) - (old.radius ?? 0)).abs();
      if (score < least) {
        least = score;
        // Keep the direction, which decides which way round parts go.
        best = a.direction.dot(old.direction) < 0
            ? MateAnchor.axis(a.point, a.direction * -1, radius: a.radius)
            : a;
      }
    }
    return best;
  }
}

/// Triangles in one plane that hang together.
class _Patch {
  _Patch(this.normal, this.triangles, this.points);

  final CadVec3 normal;
  final List<int> triangles;
  final Set<int> points;
  final next = <int>{};
  bool taken = false;
}

class _Cylinder {
  _Cylinder(this.point, this.direction, this.radius, this.patches);

  CadVec3 point;
  final CadVec3 direction;
  final double radius;
  final List<_Patch> patches;
}

class _Finder {
  _Finder(this.mesh) {
    final (lo, hi) = mesh.bounds;
    near = math.max((hi - lo).length * 1e-6, 1e-9);
  }

  final TriMesh mesh;

  /// Points this close to a surface are on it.
  late final double near;

  final patches = <_Patch>[];

  PartFeatures find() {
    _split();
    final cylinders = _cylinders();
    final faces = <PartFeature>[
      for (final p in patches)
        if (!p.taken) PartFeature(_plane(p), triangles: p.triangles),
      for (final c in cylinders)
        PartFeature(
          MateAnchor.axis(c.point, c.direction, radius: c.radius),
          triangles: [for (final p in c.patches) ...p.triangles],
        ),
    ];
    final (edges, corners) = _edges();
    return PartFeatures._(mesh, faces, edges, corners);
  }

  MateAnchor _plane(_Patch p) {
    // The middle of its area.
    var sum = CadVec3.zero, area = 0.0;
    for (final t in p.triangles) {
      final (a, b, c) = mesh.triangle(t);
      final s = (b - a).cross(c - a).length;
      sum = sum + (a + b + c) * (s / 3);
      area += s;
    }
    return MateAnchor.plane(sum * (1 / area), p.normal);
  }

  /// Sorts triangles into flat patches.
  void _split() {
    final sides = <(int, int), List<int>>{};
    final n = mesh.triangleCount;
    final normals = <CadVec3>[], areas = <double>[];
    for (var i = 0; i < n; i++) {
      final (a, b, c) = mesh.triangle(i);
      final v = (b - a).cross(c - a);
      areas.add(v.length);
      normals.add(v.normalized());
      for (var k = 0; k < 3; k++) {
        final p = mesh.triangles[i * 3 + k];
        final q = mesh.triangles[i * 3 + (k + 1) % 3];
        (sides[p < q ? (p, q) : (q, p)] ??= []).add(i);
      }
    }
    final beside = List.generate(n, (_) => <int>[]);
    for (final s in sides.values) {
      if (s.length != 2) continue;
      beside[s[0]].add(s[1]);
      beside[s[1]].add(s[0]);
    }
    // From the largest, whose plane is the surest.
    final order = List.generate(n, (i) => i)
      ..sort((a, b) => areas[b].compareTo(areas[a]));
    final owner = List.filled(n, -1);
    for (final seed in order) {
      if (owner[seed] >= 0 || areas[seed] <= near * near) continue;
      final id = patches.length;
      final normal = normals[seed];
      final at = mesh.points[mesh.triangles[seed * 3]];
      final found = [seed];
      final points = <int>{};
      owner[seed] = id;
      for (var k = 0; k < found.length; k++) {
        for (var c = 0; c < 3; c++) {
          points.add(mesh.triangles[found[k] * 3 + c]);
        }
        for (final t in beside[found[k]]) {
          if (owner[t] >= 0) continue;
          final flat =
              (areas[t] <= near * near || normals[t].dot(normal) > 0.9999) &&
              Iterable<int>.generate(3).every(
                (c) =>
                    (mesh.points[mesh.triangles[t * 3 + c]] - at)
                        .dot(normal)
                        .abs() <=
                    near,
              );
          if (!flat) continue;
          owner[t] = id;
          found.add(t);
        }
      }
      patches.add(_Patch(normal, found, points));
    }
    for (var i = 0; i < n; i++) {
      for (final t in beside[i]) {
        if (owner[i] >= 0 && owner[t] >= 0 && owner[i] != owner[t]) {
          patches[owner[i]].next.add(owner[t]);
        }
      }
    }
  }

  List<_Cylinder> _cylinders() {
    final out = <_Cylinder>[];
    // Whole faces first: where the mesh says what belongs together there
    // is nothing to guess.
    final byFace = <int, List<_Patch>>{};
    for (final p in patches) {
      (byFace[mesh.faces[p.triangles.first]] ??= []).add(p);
    }
    for (final group in byFace.values) {
      if (group.length < 3) continue;
      // The corners of a box are on a cylinder too.
      if (!group.every((p) => p.next.any((k) => _smooth(p, patches[k])))) {
        continue;
      }
      final c = _fit(group);
      if (c == null) continue;
      if (group.any((p) => p.normal.dot(c.direction).abs() > 0.3)) continue;
      out.add(_take(c));
    }
    // Then grow them from pairs of facets, the smallest first: a flat side
    // of a slot and the facets at its ends are on a circle too, by chance.
    for (final (i, p) in patches.indexed.toList().reversed) {
      if (p.taken || p.points.length < 4) continue;
      for (final j in p.next) {
        final q = patches[j];
        if (j > i || q.taken || q.points.length < 4 || !_smooth(p, q)) {
          continue;
        }
        final first = _fit([p, q]);
        if (first == null) continue;
        final found = {i, j};
        final queue = [i, j];
        while (queue.isNotEmpty) {
          final at = queue.removeLast();
          for (final k in patches[at].next) {
            final r = patches[k];
            if (r.taken ||
                found.contains(k) ||
                !_smooth(patches[at], r) ||
                !_on(first, r)) {
              continue;
            }
            found.add(k);
            queue.add(k);
          }
        }
        // Any two flat strips fit some cylinder; a third doesn't by chance.
        if (found.length < 3) continue;
        // A belt round a ball is on a cylinder as well, but the surface
        // carries on smoothly past both its rims.
        final onward = [
          for (final k in found)
            for (final o in patches[k].next)
              if (!found.contains(o) && _smooth(patches[k], patches[o])) o,
        ];
        if (onward.length > found.length * 1.5) continue;
        out.add(
          _take(
            _Cylinder(first.point, first.direction, first.radius, [
              for (final k in found) patches[k],
            ]),
          ),
        );
        break;
      }
    }
    return _joined(out);
  }

  _Cylinder _take(_Cylinder c) {
    for (final p in c.patches) {
      p.taken = true;
    }
    // The middle of its length.
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final p in c.patches) {
      for (final i in p.points) {
        final z = (mesh.points[i] - c.point).dot(c.direction);
        lo = math.min(lo, z);
        hi = math.max(hi, z);
      }
    }
    c.point = c.point + c.direction * ((lo + hi) / 2);
    return c;
  }

  /// Joins the two halves of a hole, which solids keep apart.
  List<_Cylinder> _joined(List<_Cylinder> all) {
    final out = <_Cylinder>[];
    for (final c in all) {
      final points = {for (final p in c.patches) ...p.points};
      final same = out.indexWhere((o) {
        final d = c.point - o.point;
        return o.direction.dot(c.direction).abs() > 1 - 1e-9 &&
            (o.radius - c.radius).abs() <= 4 * near &&
            (d - o.direction * d.dot(o.direction)).length <= 4 * near &&
            o.patches.any((p) => p.points.any(points.contains));
      });
      if (same < 0) {
        out.add(c);
      } else {
        final o = out[same];
        out[same] = _take(
          _Cylinder(o.point, o.direction, o.radius, [
            ...o.patches,
            ...c.patches,
          ]),
        );
      }
    }
    return out;
  }

  bool _smooth(_Patch p, _Patch q) {
    final d = p.normal.dot(q.normal);
    return d > 0.7 && d < 1 - 1e-9;
  }

  bool _on(_Cylinder c, _Patch p) =>
      p.normal.dot(c.direction).abs() < 1e-3 &&
      p.points.every((i) {
        final d = mesh.points[i] - c.point;
        final across = (d - c.direction * d.dot(c.direction)).length;
        return (across - c.radius).abs() <= 2 * near;
      });

  /// The cylinder that all points of [group] are on, or null.
  _Cylinder? _fit(List<_Patch> group) {
    final axis = _across([for (final p in group) p.normal]);
    if (axis == null) return null;
    final (u, v, _) = ocsAxes(axis);
    final points = [
      for (final i in {for (final p in group) ...p.points}) mesh.points[i],
    ];
    final mid =
        points.fold(CadVec3.zero, (s, p) => s + p) * (1 / points.length);
    // A circle through the points seen along the axis: x² + y² = a x + b y
    // + c, by least squares.
    var m = List.generate(3, (_) => List.filled(4, 0.0));
    for (final p in points) {
      final d = p - mid;
      final x = d.dot(u), y = d.dot(v), row = [x, y, 1.0, x * x + y * y];
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 4; j++) {
          m[i][j] += row[i] * row[j];
        }
      }
    }
    final s = _solve(m);
    if (s == null) return null;
    var direction = axis;
    var center = mid + u * (s[0] / 2) + v * (s[1] / 2);
    var radius = math.sqrt(math.max(0, s[2] + (s[0] * s[0] + s[1] * s[1]) / 4));
    if (radius <= near || !radius.isFinite) return null;
    // The axis is a guess from triangles that needn't run straight along
    // the cylinder; put it right from the points, which are on it.
    for (var round = 0; round < 8; round++) {
      final (u, v, n) = ocsAxes(direction);
      m = List.generate(5, (_) => List.filled(6, 0.0));
      var worst = 0.0;
      for (final p in points) {
        final d = p - center, h = d.dot(n);
        final x = d.dot(u), y = d.dot(v), r = math.sqrt(x * x + y * y);
        if (r == 0) return null;
        final e = r - radius, cx = x / r, cy = y / r;
        worst = math.max(worst, e.abs());
        final row = [cx, cy, 1.0, cx * h / radius, cy * h / radius, e];
        for (var i = 0; i < 5; i++) {
          for (var j = 0; j < 6; j++) {
            m[i][j] += row[i] * row[j];
          }
        }
      }
      if (worst <= near) return _Cylinder(center, n, radius, group);
      if (worst > radius) return null;
      final t = _solve(m);
      if (t == null) return null;
      center = center + u * t[0] + v * t[1];
      radius += t[2];
      direction = (n + u * (t[3] / radius) + v * (t[4] / radius)).normalized();
    }
    return null;
  }

  /// The direction most square to all of [normals], or null when they are
  /// all alike.
  static CadVec3? _across(List<CadVec3> normals) {
    // The largest cross product points about the right way; then settle on
    // the one that all agree on.
    var axis = CadVec3.zero;
    for (final n in normals) {
      final c = normals.first.cross(n);
      if (c.length > axis.length) axis = c;
    }
    if (axis.length < 1e-6) return null;
    axis = axis.normalized();
    for (var round = 0; round < 3; round++) {
      final (u, v, n) = ocsAxes(axis);
      final m = [
        [1e-12, 0.0, 0.0],
        [0.0, 1e-12, 0.0],
      ];
      for (final k in normals) {
        final row = [k.dot(u), k.dot(v), -k.dot(n)];
        for (var i = 0; i < 2; i++) {
          for (var j = 0; j < 3; j++) {
            m[i][j] += row[i] * row[j];
          }
        }
      }
      final t = _solve(m);
      if (t == null) return null;
      axis = (n + u * t[0] + v * t[1]).normalized();
    }
    return axis;
  }

  /// Solves equations given as rows with their right side last. Null when
  /// they don't have one answer.
  static List<double>? _solve(List<List<double>> m) {
    final n = m.length;
    // Of like size, so that one limit does for all.
    final scale = [for (var i = 0; i < n; i++) math.sqrt(m[i][i].abs())];
    if (scale.any((s) => s == 0 || !s.isFinite)) return null;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        m[i][j] /= scale[i] * scale[j];
      }
      m[i][n] /= scale[i];
    }
    for (var c = 0; c < n; c++) {
      var p = c;
      for (var r = c + 1; r < n; r++) {
        if (m[r][c].abs() > m[p][c].abs()) p = r;
      }
      if (m[p][c].abs() < 1e-13) return null;
      final row = m[p];
      m[p] = m[c];
      m[c] = row;
      for (var r = 0; r < n; r++) {
        if (r == c) continue;
        final f = m[r][c] / row[c];
        for (var j = c; j <= n; j++) {
          m[r][j] -= f * row[j];
        }
      }
    }
    return [for (var i = 0; i < n; i++) m[i][n] / m[i][i] / scale[i]];
  }

  (List<PartFeature>, List<PartFeature>) _edges() {
    final around = <int, List<int>>{};
    final lines = mesh.creases();
    for (final (a, b) in lines) {
      (around[a] ??= []).add(b);
      (around[b] ??= []).add(a);
    }
    CadVec3 way(int a, int b) => (mesh.points[b] - mesh.points[a]).normalized();
    // Where an edge goes on after [b], coming from [a].
    int? onward(int a, int b) {
      final next = around[b]!;
      if (next.length != 2) return null;
      final c = next[0] == a ? next[1] : next[0];
      return way(a, b).dot(way(b, c)) > 0.7 ? c : null;
    }

    final used = <(int, int)>{};
    final edges = <PartFeature>[];
    final corners = <int>{};
    for (final (a, b) in lines) {
      if (used.contains((a, b))) continue;
      var chain = [a, b];
      var closed = false;
      for (int? c = onward(a, b); c != null;) {
        chain.add(c);
        if (c == a) {
          closed = true;
          break;
        }
        c = onward(chain[chain.length - 2], c);
      }
      if (!closed) {
        final back = <int>[];
        for (int? c = onward(b, a), from = a; c != null;) {
          back.add(c);
          final last = c;
          c = onward(from!, last);
          from = last;
        }
        chain = [...back.reversed, ...chain];
      }
      for (var i = 0; i + 1 < chain.length; i++) {
        final p = chain[i], q = chain[i + 1];
        used.add(p < q ? (p, q) : (q, p));
      }
      if (closed) {
        // Start it at a corner if it has one: with its longest piece.
        chain.removeLast();
        var from = 0, longest = 0.0;
        for (var i = 0; i < chain.length; i++) {
          final l =
              (mesh.points[chain[(i + 1) % chain.length]] -
                      mesh.points[chain[i]])
                  .length;
          if (l > longest + near) {
            longest = l;
            from = i;
          }
        }
        chain = [...chain.skip(from), ...chain.take(from), chain[from]];
      }
      final pieces = [..._pieces(chain)];
      edges.addAll(pieces);
      // A round edge on its own has no ends.
      if (closed && pieces.length == 1) continue;
      for (final p in pieces) {
        corners.addAll([p.edges.first.$1, p.edges.last.$2]);
      }
    }
    return (
      edges,
      [for (final c in corners) PartFeature(MateAnchor.point(mesh.points[c]))],
    );
  }

  /// The straight and round pieces of a chain of points.
  Iterable<PartFeature> _pieces(List<int> chain) sync* {
    final points = [for (final i in chain) mesh.points[i]];
    List<(int, int)> run(int from, int to) => [
      for (var i = from; i < to; i++) (chain[i], chain[i + 1]),
    ];
    var at = 0;
    while (at + 1 < points.length) {
      final a = points[at];
      // As far as it goes straight.
      final along = (points[at + 1] - a).normalized();
      var straight = at + 1;
      bool inLine(CadVec3 p) {
        final d = p - a;
        return (d - along * d.dot(along)).length <= near;
      }

      while (straight + 1 < points.length && inLine(points[straight + 1])) {
        straight++;
      }
      // As far as it goes round.
      final circle = at + 4 <= points.length
          ? _circle(a, points[at + 1], points[at + 2])
          : null;
      var round = at + 2;
      if (circle != null) {
        final (center, axis, radius) = circle;
        bool onIt(CadVec3 p) {
          final d = p - center;
          return d.dot(axis).abs() <= 2 * near &&
              (d.length - radius).abs() <= 2 * near;
        }

        while (round + 1 < points.length && onIt(points[round + 1])) {
          round++;
        }
        if (round >= at + 3) {
          yield PartFeature(
            MateAnchor.axis(center, axis, radius: radius),
            edges: run(at, round),
          );
          at = round;
          continue;
        }
      }
      yield PartFeature(
        MateAnchor.axis((a + points[straight]) * 0.5, along),
        edges: run(at, straight),
      );
      at = straight;
    }
  }

  /// Centre, axis and radius of the circle through three points.
  static (CadVec3, CadVec3, double)? _circle(CadVec3 a, CadVec3 b, CadVec3 c) {
    final u = b - a, v = c - a, n = u.cross(v);
    final l = n.dot(n);
    if (n.length <= 1e-9 * u.length * v.length || l == 0) return null;
    final to = (n.cross(u) * v.dot(v) + v.cross(n) * u.dot(u)) * (1 / (2 * l));
    return (a + to, n.normalized(), to.length);
  }
}
