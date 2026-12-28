import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'scene.dart';

/// A round edge of a part, or a circle or arc by itself, which in a scene
/// are only short straight lines.
class CadSceneCircle {
  const CadSceneCircle(this.center, this.radius, this.normal, this.ends);

  final CadVec3 center;
  final double radius;

  /// A unit vector.
  final CadVec3 normal;

  /// Where an arc begins and ends; empty for a whole circle.
  final List<CadVec3> ends;
}

/// The circle or arc that the line from [a] to [b], one of [item] in the
/// coordinates of the drawing, is a piece of. Null when it is on none.
CadSceneCircle? sceneCircleOf(
  CadScene scene,
  CadSceneItem item,
  CadVec3 a,
  CadVec3 b,
) {
  final o = scene.origin, moved = item.moved;
  final back = moved?.inverted();
  CadVec3 local(CadVec3 p) => back == null ? p - o : back.map(p - o);
  CadVec3 shown(CadVec3 p) => (moved == null ? p : moved.map(p)) + o;
  final p = local(a), q = local(b);
  final long = (q - p).length;
  if (long == 0) return null;
  // A part has its edges one by one, or those of each face together.
  final near = !item.ofPart
      ? [item]
      : [
          for (final i in scene.items)
            if (i.ofPart &&
                identical(i.place, item.place) &&
                i.lines.$1 < i.lines.$2)
              i,
        ];
  final l = scene.lines;
  CadVec3 at(int k) => CadVec3(l[k * 3], l[k * 3 + 1], l[k * 3 + 2]);
  // Coordinates are kept to about this.
  final slack = 1e-3 * long;

  bool touches(CadSceneItem i, CadVec3 v, double by) =>
      v.x >= i.low.x - by &&
      v.y >= i.low.y - by &&
      v.z >= i.low.z - by &&
      v.x <= i.high.x + by &&
      v.y <= i.high.y + by &&
      v.z <= i.high.z + by;

  // Lines that go on from an end at a slight angle say which circle.
  final tried = <CadVec3>[];
  for (final (from, end) in [(p, q), (q, p)]) {
    for (final i in near) {
      if (!touches(i, end, slack)) continue;
      for (var k = i.lines.$1; k < i.lines.$2; k++) {
        final s = at(k * 2), e = at(k * 2 + 1);
        final CadVec3 next;
        if ((s - end).length <= slack) {
          next = e;
        } else if ((e - end).length <= slack) {
          next = s;
        } else {
          continue;
        }
        final u = end - from, v = next - end;
        final turn = math.atan2(u.cross(v).length, u.dot(v));
        if (turn < 0.004 || turn > _mostTurn) continue;
        final c = _center(from, end, next);
        final r = (c - from).length;
        if (tried.any((t) => (t - c).length < 0.01 * r)) continue;
        tried.add(c);
        final n = u.cross(v).normalized();
        final found = _round(near, at, touches, c, r, n);
        if (found == null) continue;
        final normal = moved == null ? n : moved.mapVector(n).normalized();
        return CadSceneCircle(shown(c), r, normal, [
          for (final e in found) shown(e),
        ]);
      }
    }
  }
  return null;
}

/// More than this between two lines is a corner: a circle has at least ten
/// of them.
const _mostTurn = 0.64;

/// The middle of the circle through three points.
CadVec3 _center(CadVec3 a, CadVec3 b, CadVec3 c) {
  final u = b - a, v = c - a, n = u.cross(v);
  return a + (n.cross(u) * v.dot(v) + v.cross(n) * u.dot(u)) * (0.5 / n.dot(n));
}

/// The ends of what there is of a circle, none for all of it, or null when
/// there is too little to go by.
List<CadVec3>? _round(
  List<CadSceneItem> items,
  CadVec3 Function(int) at,
  bool Function(CadSceneItem, CadVec3, double) touches,
  CadVec3 c,
  double r,
  CadVec3 n,
) {
  final slack = 2e-3 * r;
  bool on(CadVec3 p) {
    final d = p - c;
    return (d.length - r).abs() <= slack && d.dot(n).abs() <= slack;
  }

  // Which way round each line starts and how far it goes. Two faces that
  // meet there both have it.
  CadVec3? zero;
  final starts = <(double, double, CadVec3, CadVec3)>[];
  for (final i in items) {
    if (!touches(i, c, r + slack)) continue;
    for (var k = i.lines.$1; k < i.lines.$2; k++) {
      var s = at(k * 2), e = at(k * 2 + 1);
      if (!on(s) || !on(e)) continue;
      double turn(CadVec3 from, CadVec3 to) =>
          math.atan2(from.cross(to).dot(n), from.dot(to));
      var by = turn(s - c, e - c);
      if (by < 0) (s, e, by) = (e, s, -by);
      if (by == 0 || by > _mostTurn) continue;
      zero ??= s - c;
      final a = turn(zero, s - c);
      starts.add((a < -1e-3 ? a + 2 * math.pi : a, by, s, e));
    }
  }
  if (starts.length < 3) return null;
  starts.sort((a, b) => a.$1.compareTo(b.$1));
  var sum = 0.0;
  final ends = <CadVec3>[];
  final kept = <(double, double, CadVec3, CadVec3)>[];
  for (final s in starts) {
    if (kept.isEmpty || s.$1 - kept.last.$1 > 1e-3) kept.add(s);
  }
  for (final (k, s) in kept.indexed) {
    sum += s.$2;
    final next = kept[(k + 1) % kept.length];
    if ((next.$3 - s.$4).length > 2 * slack) ends.addAll([s.$4, next.$3]);
  }
  // Of an arc, a sixth of a circle at the least.
  return kept.length < 3 || sum < math.pi / 3 - 0.01 ? null : ends;
}
