import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'display_list.dart';
import 'scene.dart';

/// A whole face of a part, of which the scene only has triangles.
sealed class CadSceneFace {
  const CadSceneFace(this.triangles);

  /// Its triangles, in the coordinates of the drawing.
  final List<(CadVec3, CadVec3, CadVec3)> triangles;
}

class CadSceneFlat extends CadSceneFace {
  const CadSceneFlat(super.triangles, this.point, this.normal);

  /// A point on it.
  final CadVec3 point;

  /// A unit vector, to either side.
  final CadVec3 normal;
}

/// The wall of a round hole, the outside of a pipe or the round of a bend.
class CadSceneCylinder extends CadSceneFace {
  const CadSceneCylinder(
    super.triangles,
    this.center,
    this.axis,
    this.radius, {
    required this.length,
    required this.sweep,
  });

  /// On the axis, half way along the face.
  final CadVec3 center;

  /// A unit vector.
  final CadVec3 axis;
  final double radius;

  /// How long it is along [axis].
  final double length;

  /// How far round it goes, in radians. Parts often have a round hole or a
  /// pipe as two halves.
  final double sweep;
}

typedef _Triangle = (CadVec3, CadVec3, CadVec3);

typedef _Cylinder = ({
  CadVec3 center,
  CadVec3 axis,
  double radius,
  double length,
  double sweep,

  /// The least turn between two corners.
  double step,
});

/// The face of a part that triangle [face] of [scene] (an index as in
/// `CadSceneHit.face`), one of [item], is a piece of. Null when it is curved
/// in another way than round, or the triangle has no size.
CadSceneFace? sceneFaceOf(CadScene scene, CadSceneItem item, int face) {
  final o = scene.origin, moved = item.moved;
  CadVec3 shown(CadVec3 p) => (moved == null ? p : moved.map(p)) + o;
  CadVec3 turned(CadVec3 v) =>
      moved == null ? v : moved.mapVector(v).normalized();
  List<_Triangle> all(List<_Triangle> ts) => [
    for (final (a, b, c) in ts) (shown(a), shown(b), shown(c)),
  ];

  CadVec3 corner(int k) {
    final i = scene.faces[k] * 3;
    final c = scene.corners;
    return CadVec3(c[i], c[i + 1], c[i + 2]);
  }

  _Triangle at(int f) => (corner(f * 3), corner(f * 3 + 1), corner(f * 3 + 2));
  final seed = at(face);
  final n = _normalOf(seed);
  if (n == null) return null;

  CadSceneCylinder round(List<_Triangle> ts, _Cylinder c) => CadSceneCylinder(
    all(ts),
    shown(c.center),
    turned(c.axis),
    c.radius,
    length: c.length,
    sweep: c.sweep,
  );

  // Some parts have each face by itself, however it is curved.
  if (item.primitive case CadSkin(whole: true)) {
    final own = [for (var f = item.faces.$1; f < item.faces.$2; f++) at(f)];
    if (_isFlat(own, seed.$1, n)) {
      return CadSceneFlat(all(own), shown(seed.$1), turned(n));
    }
    final c = _cylinderOf(own);
    return c == null ? null : round(own, c);
  }

  // Others have flat pieces only, and those of a curved face aren't told
  // apart from the rest.
  final mesh = _Mesh([
    for (final i in scene.items)
      if (identical(i.place, item.place) && i.faces.$1 < i.faces.$2)
        // In model space itself nothing says what belongs together.
        if (item.place != null || identical(i.source, item.source))
          for (var f = i.faces.$1; f < i.faces.$2; f++) at(f),
  ]);
  final flat = mesh.flatAround(seed, n);
  if (mesh.roundAround(flat, n) case (final ts, final c)) return round(ts, c);
  return CadSceneFlat(all(flat), shown(seed.$1), turned(n));
}

CadVec3? _normalOf(_Triangle t) {
  final u = t.$2 - t.$1, v = t.$3 - t.$1, n = u.cross(v);
  return n.length <= 1e-9 * u.length * v.length || n.length == 0
      ? null
      : n.normalized();
}

double _sizeOf(Iterable<_Triangle> ts) {
  final from = ts.first.$1;
  var most = 0.0;
  for (final (a, b, c) in ts) {
    for (final p in [a, b, c]) {
      most = math.max(most, (p - from).length);
    }
  }
  return most;
}

bool _isFlat(List<_Triangle> ts, CadVec3 at, CadVec3 n) {
  final slack = 1e-4 * _sizeOf(ts);
  return ts.every(
    (t) => [t.$1, t.$2, t.$3].every((p) => (p - at).dot(n).abs() <= slack),
  );
}

/// The cylinder that all of [ts] is on.
_Cylinder? _cylinderOf(List<_Triangle> ts) {
  final normals = [for (final t in ts) ?_normalOf(t)];
  if (normals.isEmpty) return null;
  // Everything on it faces away from the axis: the two directions furthest
  // from being the same tell it.
  var axis = CadVec3.zero;
  for (final n in normals) {
    final c = normals.first.cross(n);
    if (c.length > axis.length) axis = c;
  }
  if (axis.length < 1e-3) return null;
  axis = axis.normalized();
  if (normals.any((n) => n.dot(axis).abs() > 5e-3)) return null;

  // Seen along the axis its corners are on a circle.
  final (x, y, _) = ocsAxes(axis);
  final from = ts.first.$1;
  final points = <(double, double)>[];
  var low = double.infinity, high = double.negativeInfinity;
  for (final (a, b, c) in ts) {
    for (final p in [a, b, c]) {
      final d = p - from;
      points.add((d.dot(x), d.dot(y)));
      low = math.min(low, d.dot(axis));
      high = math.max(high, d.dot(axis));
    }
  }
  final circle = _circleOn(points);
  if (circle == null) return null;
  final (cx, cy, r) = circle;
  // All the way round but for the widest gap between two corners.
  final turns = [for (final (px, py) in points) math.atan2(py - cy, px - cx)]
    ..sort();
  var gap = turns.first + 2 * math.pi - turns.last, step = 2 * math.pi;
  for (var i = 1; i < turns.length; i++) {
    final d = turns[i] - turns[i - 1];
    gap = math.max(gap, d);
    if (d > 1e-3) step = math.min(step, d);
  }
  return (
    center: from + x * cx + y * cy + axis * ((low + high) / 2),
    axis: axis,
    radius: r,
    length: high - low,
    // Of a whole one that gap is only another piece.
    sweep: gap < step * 1.5 ? 2 * math.pi : 2 * math.pi - gap,
    step: step,
  );
}

/// The circle that all of [points] are on.
(double, double, double)? _circleOn(List<(double, double)> points) {
  double far((double, double) a, (double, double) b) =>
      math.sqrt(math.pow(a.$1 - b.$1, 2) + math.pow(a.$2 - b.$2, 2));
  // Three of them, well apart.
  final a = points.first;
  var b = a, c = a;
  for (final p in points) {
    if (far(a, p) > far(a, b)) b = p;
  }
  double off((double, double) p) =>
      ((b.$1 - a.$1) * (p.$2 - a.$2) - (b.$2 - a.$2) * (p.$1 - a.$1)).abs();
  for (final p in points) {
    if (off(p) > off(c)) c = p;
  }
  final (ux, uy) = (b.$1 - a.$1, b.$2 - a.$2);
  final (vx, vy) = (c.$1 - a.$1, c.$2 - a.$2);
  final det = 2 * (ux * vy - uy * vx);
  if (det.abs() < 1e-6 * (ux * ux + uy * uy)) return null;
  final u2 = ux * ux + uy * uy, v2 = vx * vx + vy * vy;
  final mx = (vy * u2 - uy * v2) / det, my = (ux * v2 - vx * u2) / det;
  final r = math.sqrt(mx * mx + my * my);
  final m = (a.$1 + mx, a.$2 + my);
  if (points.any((p) => (far(p, m) - r).abs() > 3e-3 * r)) return null;
  return (m.$1, m.$2, r);
}

/// Triangles, by the corners they share.
class _Mesh {
  _Mesh(this.triangles) {
    final size = _sizeOf(triangles);
    // Coordinates that ought to be the same differ by less than this.
    _step = size == 0 ? 1 : size * 1e-6;
    for (final (i, t) in triangles.indexed) {
      for (final (a, b) in _sides(t)) {
        (_at[_side(a, b)] ??= []).add(i);
      }
    }
  }

  final List<_Triangle> triangles;
  final _at = <(int, int), List<int>>{};
  final _ids = <(int, int, int), int>{};
  late final double _step;

  static List<(CadVec3, CadVec3)> _sides(_Triangle t) => [
    (t.$1, t.$2),
    (t.$2, t.$3),
    (t.$3, t.$1),
  ];

  /// A number for the place of [p]. Its neighbours in the grid count too,
  /// for a place on the border between two.
  int _id(CadVec3 p) {
    final x = (p.x / _step).round();
    final y = (p.y / _step).round();
    final z = (p.z / _step).round();
    for (var i = -1; i <= 1; i++) {
      for (var j = -1; j <= 1; j++) {
        for (var k = -1; k <= 1; k++) {
          final id = _ids[(x + i, y + j, z + k)];
          if (id != null) return id;
        }
      }
    }
    return _ids[(x, y, z)] = _ids.length;
  }

  (int, int) _side(CadVec3 a, CadVec3 b) {
    final i = _id(a), j = _id(b);
    return i < j ? (i, j) : (j, i);
  }

  /// [seed] and all that is on the same plane, side by side with it.
  List<_Triangle> flatAround(_Triangle seed, CadVec3 n) {
    final found = <_Triangle>[seed];
    final seen = <int>{};
    final slack = 1e-4 * _sizeOf([seed]);
    for (var i = 0; i < found.length; i++) {
      for (final (a, b) in _sides(found[i])) {
        for (final k in _at[_side(a, b)] ?? const <int>[]) {
          if (seen.contains(k)) continue;
          final t = triangles[k];
          final m = _normalOf(t);
          if (m != null && m.cross(n).length > 1e-3) continue;
          if ([t.$1, t.$2, t.$3].any((p) {
            final d = p - seed.$1;
            return d.dot(n).abs() > slack + 1e-5 * d.length;
          })) {
            continue;
          }
          seen.add(k);
          if (!identical(t, seed) && t != seed) found.add(t);
        }
      }
    }
    return found;
  }

  /// The round face that [strip], which faces [n], is one flat piece of,
  /// and its cylinder. Null when it is a face by itself.
  (List<_Triangle>, _Cylinder)? roundAround(List<_Triangle> strip, CadVec3 n) {
    for (final (next, m) in _beside(strip, n)) {
      final two = [...strip, ...next];
      final c = _cylinderOf(two);
      if (c == null) continue;
      final (:center, :axis, radius: r, length: _, sweep: _, :step) = c;
      // A wide flat face and the first piece of a bend beside it are on a
      // large cylinder, which the next piece leaves by little.
      final slack = math.min(3e-3, 0.01 * step) * r;
      bool on(_Triangle t) => [t.$1, t.$2, t.$3].every((p) {
        final d = p - center;
        final off = (d - axis * d.dot(axis)).length;
        return (off - r).abs() <= slack;
      });

      final found = [...two];
      var pieces = 2;
      final queue = [(strip, n), (next, m)];
      final have = {...two};
      while (queue.isNotEmpty) {
        final (s, k) = queue.removeLast();
        for (final (t, l) in _beside(s, k)) {
          if (have.contains(t.first) || !t.every(on)) continue;
          if (l.dot(axis).abs() > 5e-3) continue;
          have.addAll(t);
          found.addAll(t);
          pieces++;
          queue.add((t, l));
        }
      }
      // Two of any size are on some cylinder, three aren't.
      if (pieces < 3) continue;
      final all = _cylinderOf(found);
      if (all != null) return (found, all);
    }
    return null;
  }

  /// The flat pieces beside [strip] that turn a little from it.
  Iterable<(List<_Triangle>, CadVec3)> _beside(
    List<_Triangle> strip,
    CadVec3 n,
  ) sync* {
    final seen = {...strip};
    for (final s in strip) {
      for (final (a, b) in _sides(s)) {
        for (final k in _at[_side(a, b)] ?? const <int>[]) {
          final t = triangles[k];
          if (seen.contains(t)) continue;
          final m = _normalOf(t);
          if (m == null) continue;
          final turn = math.asin(math.min(1, m.cross(n).length));
          if (turn < 1e-3 || turn > 0.64 || _isFold(s, t, a, b)) continue;
          final flat = flatAround(t, m);
          seen.addAll(flat);
          yield (flat, m);
        }
      }
    }
  }

  /// Whether [s] and [t] lie on the same side of the line from [a] to [b]
  /// they share, folded back on each other.
  static bool _isFold(_Triangle s, _Triangle t, CadVec3 a, CadVec3 b) {
    final d = (b - a).normalized();
    CadVec3 out(_Triangle q) {
      final c = (q.$1 + q.$2 + q.$3) * (1 / 3) - a;
      return c - d * c.dot(d);
    }

    return out(s).dot(out(t)) > 0;
  }
}
