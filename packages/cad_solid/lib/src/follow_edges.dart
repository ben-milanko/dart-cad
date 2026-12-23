import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'part_edges.dart';

/// Finds points of a part again after it was changed, by its edges before
/// and after. For what is drawn on a part and should stay on it, such as a
/// dimension.
///
/// The edges come in another order once sizes change, because that changes
/// how the faces are cut into triangles. So corners are told apart by which
/// ways the edges leave them, and by the corners those lead to. Where that
/// is alike, as for the holes in a row, they keep their places among each
/// other.
class EdgeFollower {
  EdgeFollower(this.was, this.now)
    : _near = _slack(was),
      _a = _Net(was, _slack(was)),
      _b = _Net(now, _slack(now)) {
    final names = <Object, int>{};
    for (var i = 0; i < 8; i++) {
      _a.refine(names);
      _b.refine(names);
      names.clear();
    }
  }

  final List<PartEdge> was, now;
  final double _near;
  final _Net _a, _b;

  /// Where the point [p] is now, both in the coordinates of the part: the
  /// same corner, centre or place along an edge, or where it was when there
  /// still is one of those. Null when it was on no edge or can't be told for
  /// certain any more: a dimension with a wrong size does more harm than one
  /// that says it has none.
  CadVec3? follow(CadVec3 p) {
    final corner = _a.cornerAt(p);
    if (corner != null) {
      final to = _corners[corner];
      if (to == null && _corners.containsKey(corner)) return null;
      return to == null
          ? _b.cornerAt(p) == null
                ? null
                : p
          : _b.corners[to];
    }
    final on = [
      for (final e in was)
        if (_placeOn(e, p, _near) case final s?) (e, s),
    ];
    if (on.isEmpty) return null;
    // A centre is more than an edge that happens to pass there.
    on.sort((a, b) => a.$2.index - b.$2.index);
    for (final (e, at) in on) {
      if (at != on.first.$2) break;
      final round = _a.circles.indexWhere((c) => identical(c, e));
      if (_circles.containsKey(round) && _circles[round] == null) return null;
      final to = _edge(e);
      final q = to == null ? null : _onSame(e, to, at, p);
      if (q != null) return q;
    }
    return now.any((e) => _placeOn(e, p, _near) == on.first.$2) ? p : null;
  }

  CadVec3? _onSame(PartEdge e, PartEdge to, _Place at, CadVec3 p) {
    switch ((e, to)) {
      case (final RoundEdge a, final RoundEdge b):
        if (at == _Place.center) return b.frame.origin;
        final way = p - a.frame.origin;
        return way.dot(b.frame.z).abs() > 1e-6 * way.length + 1e-9
            ? null
            : b.frame.origin + way.normalized() * b.radius;
      case (final StraightEdge a, StraightEdge()):
        // By its corners, as it can run the other way now.
        final from = _b.corners[_corners[_a.cornerAt(a.start)]!];
        final to = _b.corners[_corners[_a.cornerAt(a.end)]!];
        return from + (to - from) * (_along(a.start, a.end, p, _near) ?? 0);
      default:
        // Nothing says where it is on another curve.
        return null;
    }
  }

  /// What [e] is now.
  PartEdge? _edge(PartEdge e) {
    if (e is RoundEdge && e.full) {
      final i = _circles[_a.circles.indexOf(e)];
      return i == null ? null : _b.circles[i];
    }
    final a = _corners[_a.cornerAt(e.points.first)];
    final b = _corners[_a.cornerAt(e.points.last)];
    if (a == null || b == null) return null;
    final between = [
      for (final o in _b.edges)
        if (o.edge.runtimeType == e.runtimeType &&
            (o.from == a && o.to == b || o.from == b && o.to == a))
          o.edge,
    ];
    return between.length == 1 ? between.single : null;
  }

  late final Map<int, int?> _corners = _pairs(
    _a.corners,
    _a.names,
    _b.corners,
    _b.names,
  );

  late final Map<int, int?> _circles = _pairs(
    [for (final c in _a.circles) c.frame.origin],
    [for (final c in _a.circles) _wayOf(c.frame.z, sided: false)],
    [for (final c in _b.circles) c.frame.origin],
    [for (final c in _b.circles) _wayOf(c.frame.z, sided: false)],
  );

  /// Which of [b] each of [a] is, by index, among those of the same name:
  /// null for one that could be either of two.
  Map<int, int?> _pairs(
    List<CadVec3> a,
    List<Object> aNames,
    List<CadVec3> b,
    List<Object> bNames,
  ) {
    final left = <Object, List<int>>{}, right = <Object, List<int>>{};
    for (var i = 0; i < a.length; i++) {
      (left[aNames[i]] ??= []).add(i);
    }
    for (var i = 0; i < b.length; i++) {
      (right[bNames[i]] ??= []).add(i);
    }
    final out = <int, int?>{};
    for (final MapEntry(key: name, value: from) in left.entries) {
      final to = right[name];
      if (to == null) continue;
      final still = {
        for (final i in from)
          i: ?to.where((j) => (a[i] - b[j]).length <= _near).firstOrNull,
      };
      final placed = _inPlace(a, from, b, to);
      if (placed.length == from.length) {
        // Two that changed places can't be told from two that moved on.
        for (final MapEntry(key: i, value: j) in placed.entries) {
          final doubtful =
              (still[i] ?? j) != j ||
              still.entries.any((s) => s.value == j && s.key != i);
          out[i] = doubtful ? null : j;
        }
        continue;
      }
      // Some came or went: the rest is what didn't stay where it was.
      out
        ..addAll(still)
        ..addAll(
          _inPlace(
            a,
            [
              for (final i in from)
                if (!still.containsKey(i)) i,
            ],
            b,
            [
              for (final j in to)
                if (!still.containsValue(j)) j,
            ],
          ),
        );
    }
    return out;
  }

  /// Which of [to] each of [from] is by its place among the others. Empty
  /// when there aren't as many, and without those it can't tell.
  Map<int, int> _inPlace(
    List<CadVec3> a,
    List<int> from,
    List<CadVec3> b,
    List<int> to,
  ) {
    if (from.length != to.length) return const {};
    final old = _ranks([for (final i in from) a[i]], _near);
    final ranks = <Object, List<int>>{};
    for (final (n, r) in _ranks([for (final j in to) b[j]], _near).indexed) {
      (ranks[r] ??= []).add(to[n]);
    }
    return {
      for (final (k, r) in old.indexed)
        if (ranks[r] case [final j]) from[k]: j,
    };
  }
}

/// For each of [points] which it is along X, Y and Z, of how many different
/// ones.
List<(int, int, int, int)> _ranks(List<CadVec3> points, double near) {
  (List<int>, int) along(double Function(CadVec3) of) {
    final order = [for (var i = 0; i < points.length; i++) i]
      ..sort((a, b) => of(points[a]).compareTo(of(points[b])));
    final out = List.filled(points.length, 0);
    var rank = 0;
    for (var k = 1; k < order.length; k++) {
      if (of(points[order[k]]) - of(points[order[k - 1]]) > near) rank++;
      out[order[k]] = rank;
    }
    return (out, rank);
  }

  final (x, nx) = along((p) => p.x);
  final (y, ny) = along((p) => p.y);
  final (z, nz) = along((p) => p.z);
  return [
    for (var i = 0; i < points.length; i++)
      (x[i], y[i], z[i], Object.hash(nx, ny, nz)),
  ];
}

/// How far off an edge a point may be and still count as on it.
double _slack(List<PartEdge> edges) {
  var most = 0.0;
  for (final e in edges) {
    for (final p in e.points) {
      most = math.max(most, (p - edges.first.points.first).length);
    }
  }
  return 1e-5 + 1e-6 * most;
}

/// Which way [v] goes, roughly: it stays the same when sizes change.
int _wayOf(CadVec3 v, {bool sided = true}) {
  final n = v.normalized();
  int sign(double c) => c.abs() < 1e-3 ? 1 : (c > 0 ? 2 : 0);
  final way = sign(n.x) * 9 + sign(n.y) * 3 + sign(n.z);
  return sided ? way : math.max(way, 26 - way);
}

/// The corners of a part and how its edges join them.
class _Net {
  _Net(List<PartEdge> all, this.near) {
    int at(CadVec3 p) {
      final known = cornerAt(p);
      if (known != null) return known;
      corners.add(p);
      final i = corners.length - 1;
      (_cells[_cell(p)] ??= []).add(i);
      return i;
    }

    for (final e in all) {
      if (e is RoundEdge && e.full) {
        circles.add(e);
      } else if (e.points.first != e.points.last) {
        edges.add((edge: e, from: at(e.points.first), to: at(e.points.last)));
      }
    }
    names = List.filled(corners.length, 0);
  }

  final double near;
  final corners = <CadVec3>[];
  final edges = <({PartEdge edge, int from, int to})>[];
  final circles = <RoundEdge>[];

  /// What tells each corner from the others.
  late List<int> names;

  final _cells = <(int, int, int), List<int>>{};
  (int, int, int) _cell(CadVec3 p) => (
    (p.x / near / 4).floor(),
    (p.y / near / 4).floor(),
    (p.z / near / 4).floor(),
  );

  int? cornerAt(CadVec3 p) {
    final (x, y, z) = _cell(p);
    for (var i = -1; i <= 1; i++) {
      for (var j = -1; j <= 1; j++) {
        for (var k = -1; k <= 1; k++) {
          for (final c in _cells[(x + i, y + j, z + k)] ?? const <int>[]) {
            if ((corners[c] - p).length <= near) return c;
          }
        }
      }
    }
    return null;
  }

  /// Gives each corner a name from its own, the ways its edges leave it and
  /// the names of the corners they lead to. [names] has those given so far.
  void refine(Map<Object, int> given) {
    final around = [for (final _ in corners) <String>[]];
    for (final (:edge, :from, :to) in edges) {
      final kind = switch (edge) {
        StraightEdge() => 's',
        RoundEdge() => 'r',
        FreeEdge() => 'f',
      };
      final p = edge.points, last = p.length - 1;
      around[from].add('$kind${_wayOf(p[1] - p[0])}>${names[to]}');
      around[to].add('$kind${_wayOf(p[last - 1] - p[last])}>${names[from]}');
    }
    names = [
      for (final (i, list) in around.indexed)
        given.putIfAbsent(
          '${names[i]} ${(list..sort()).join(' ')}',
          () => given.length,
        ),
    ];
  }
}

/// Where on an edge, other than its ends, in the order that counts.
enum _Place { center, along }

_Place? _placeOn(PartEdge e, CadVec3 p, double near) {
  switch (e) {
    case StraightEdge(:final start, :final end):
      return _along(start, end, p, near) == null ? null : _Place.along;
    case RoundEdge(:final frame, :final radius, :final sweep):
      if ((p - frame.origin).length <= near) return _Place.center;
      final q = frame.inverse.movePoint(p);
      final r = math.sqrt(q.x * q.x + q.y * q.y);
      // On the curve, or on the straight steps drawn for it.
      final steps = math.max(1, e.points.length - 1);
      final sag = radius * (1 - math.cos(sweep / steps / 2));
      final turn = e.angleOf(p) % (2 * math.pi);
      return q.z.abs() > near ||
              r > radius + near ||
              r < radius - sag - near ||
              !e.full && turn > sweep + 1e-9
          ? null
          : _Place.along;
    case FreeEdge(:final points):
      for (var i = 0; i + 1 < points.length; i++) {
        if (_along(points[i], points[i + 1], p, near) != null) {
          return _Place.along;
        }
      }
      return null;
  }
}

/// How much of the line from [a] to [b] comes before [p], when it is on it.
double? _along(CadVec3 a, CadVec3 b, CadVec3 p, double near) {
  final d = b - a, l = d.dot(d);
  if (l == 0) return null;
  final f = ((p - a).dot(d) / l).clamp(0.0, 1.0);
  return (a + d * f - p).length <= near ? f : null;
}
