import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';

/// An edge of a part as a drafter sees it: one line or one arc, however many
/// triangles run along it.
sealed class PartEdge {
  const PartEdge({required this.points, required this.tangent});

  /// The ends of its straight steps in the mesh. An edge that runs all the
  /// way round has the first point again at the end.
  final List<CadVec3> points;

  /// Where a flat face runs smoothly into a bend or a rounding, as opposed
  /// to a sharp edge.
  final bool tangent;
}

class StraightEdge extends PartEdge {
  const StraightEdge({required super.points, required super.tangent});

  CadVec3 get start => points.first;
  CadVec3 get end => points.last;
}

/// A circle, or part of one.
class RoundEdge extends PartEdge {
  const RoundEdge({
    required super.points,
    required super.tangent,
    required this.frame,
    required this.radius,
    required this.sweep,
  });

  /// At the centre, with X towards the first point and Z the axis, which the
  /// edge goes round counter-clockwise.
  final Frame3 frame;
  final double radius;

  /// Radians, up to a full turn.
  final double sweep;

  bool get full => sweep > 2 * math.pi - 1e-9;

  /// The angle from the start of a point on one of the straight steps.
  double angleOf(CadVec3 p) {
    final q = frame.local(p);
    return math.atan2(q.y, q.x);
  }
}

/// Any other curve, as its straight steps.
class FreeEdge extends PartEdge {
  const FreeEdge({required super.points, required super.tangent});
}

/// The edges of [mesh] worth drawing, as lines and arcs, in an order that
/// stays the same when only the sizes of the part change. Edges where a flat
/// face runs into a curved one are [PartEdge.tangent].
///
/// [drawn] has the true edges when they are known apart from the mesh, which
/// can be too coarse to tell that something is round.
List<PartEdge> partEdges(TriMesh mesh, {List<CadEntity> drawn = const []}) {
  final sharp = mesh.sharpEdges;
  List<PartEdge> edges(List<(int, int)> all, {required bool tangent}) {
    final (round, rest) = _roundOnes(mesh.points, all, drawn, tangent: tangent);
    return [...round, ..._edges(mesh.points, rest, tangent: tangent)];
  }

  return [
    ...edges(_inOrder(mesh, sharp), tangent: false),
    ...edges(_inOrder(mesh, _tangents(mesh, sharp)), tangent: true),
  ];
}

/// Those of [edges] that are along the circles and arcs of [drawn], and the
/// others.
(List<PartEdge>, List<(int, int)>) _roundOnes(
  List<CadVec3> points,
  List<(int, int)> edges,
  List<CadEntity> drawn, {
  required bool tangent,
}) {
  final circles = [
    for (final e in drawn)
      if (e is CadCircle && e.radius > 1e-6)
        _circle(ocsToWcs(e.normal, e.center), e.radius, e.normal)
      else if (e is CadArc && e.radius > 1e-6)
        _circle(ocsToWcs(e.normal, e.center), e.radius, e.normal),
  ];
  if (circles.isEmpty) return (const [], edges);
  final left = {...edges};
  final at = <int, List<(int, int)>>{};
  for (final e in edges) {
    (at[e.$1] ??= []).add(e);
    (at[e.$2] ??= []).add(e);
  }
  final byX = at.keys.toList()
    ..sort((a, b) => points[a].x.compareTo(points[b].x));
  final out = <PartEdge>[];
  for (final (frame, radius) in circles) {
    final near = 1e-5 * (1 + radius);
    // The first point that isn't left of the circle.
    var low = 0, high = byX.length;
    while (low < high) {
      final middle = (low + high) >> 1;
      if (points[byX[middle]].x < frame.origin.x - radius - near) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    final angles = <int, double>{};
    for (var i = low; i < byX.length; i++) {
      final p = points[byX[i]];
      if (p.x > frame.origin.x + radius + near) break;
      if ((p - frame.origin).length > radius + near) continue;
      final q = frame.local(p);
      if (q.z.abs() > near) continue;
      if ((math.sqrt(q.x * q.x + q.y * q.y) - radius).abs() > near) continue;
      angles[byX[i]] = math.atan2(q.y, q.x);
    }
    // From each point the step that goes on round, an eighth of a turn
    // at most: longer ones go straight across.
    final next = <int, int>{};
    for (final a in angles.keys) {
      for (final e in at[a]!) {
        final b = e.$1 == a ? e.$2 : e.$1;
        if (!angles.containsKey(b) || !left.contains(e)) continue;
        final by = (angles[b]! - angles[a]!) % (2 * math.pi);
        if (by > 1e-9 && by < math.pi / 4 + 1e-6) next[a] = b;
      }
    }
    final ends = next.values.toSet();
    final starts = [...next.keys.where((a) => !ends.contains(a)), ...next.keys];
    for (final start in starts) {
      final chain = [start];
      for (var b = next.remove(start); b != null; b = next.remove(b)) {
        chain.add(b);
      }
      if (chain.length < 2) continue;
      var sweep = 0.0;
      for (var i = 1; i < chain.length; i++) {
        final a = chain[i - 1], b = chain[i];
        sweep += (angles[b]! - angles[a]!) % (2 * math.pi);
        left.remove(a < b ? (a, b) : (b, a));
        left.remove(a < b ? (b, a) : (a, b));
      }
      final x = (points[start] - frame.origin).normalized();
      out.add(
        RoundEdge(
          points: [for (final p in chain) points[p]],
          tangent: tangent,
          frame: Frame3(frame.origin, x, frame.z.cross(x), frame.z),
          radius: radius,
          sweep: math.min(sweep, 2 * math.pi),
        ),
      );
    }
  }
  return (
    out,
    [
      for (final e in edges)
        if (left.contains(e)) e,
    ],
  );
}

(Frame3, double) _circle(CadVec3 center, double radius, CadVec3 normal) {
  final z = normal.normalized();
  final x = (z.x.abs() < 0.9 ? const CadVec3(1, 0) : const CadVec3(0, 1))
      .cross(z)
      .normalized();
  return (Frame3(center, x, z.cross(x), z), radius);
}

/// [edges] moved from the world's axes to those of [to].
List<PartEdge> moveEdges(List<PartEdge> edges, Frame3 to) => [
  for (final e in edges)
    () {
      final points = [for (final p in e.points) to.movePoint(p)];
      return switch (e) {
        StraightEdge() => StraightEdge(points: points, tangent: e.tangent),
        FreeEdge() => FreeEdge(points: points, tangent: e.tangent),
        RoundEdge() => RoundEdge(
          points: points,
          tangent: e.tangent,
          frame: to.moveFrame(e.frame),
          radius: e.radius,
          sweep: e.sweep,
        ),
      };
    }(),
];

/// Edges of [mesh], as in [TriMesh.creases], that aren't [sharp] and are
/// between a flat face and a curved one.
List<(int, int)> _tangents(TriMesh mesh, Set<(int, int)> sharp) {
  final first = <int, CadVec3>{};
  final curved = <int>{};
  final normals = mesh.normals;
  for (final (i, face) in mesh.faces.indexed) {
    if ((first[face] ??= normals[i]).dot(normals[i]) < 1 - 1e-9) {
      curved.add(face);
    }
  }
  return [
    for (final MapEntry(:key, :value) in mesh.edgeTriangles.entries)
      if (value.length == 2 && !sharp.contains(key))
        if ((mesh.faces[value[0]], mesh.faces[value[1]]) case (final a, final b)
            when a != b && curved.contains(a) != curved.contains(b))
          // Two walls in one plane don't meet in an edge.
          if (normals[value[0]].dot(normals[value[1]]) < 1 - 1e-7) key,
  ];
}

/// [edges] in the order of the faces they are between, and along the lower
/// one of those as it is seen from outside. How a face is cut into triangles
/// can change with any size, so nothing here goes by that.
List<(int, int)> _inOrder(TriMesh mesh, Iterable<(int, int)> edges) {
  int across(CadVec3 p, CadVec3 q) {
    // Points that are level can differ in their last digits.
    final dx = p.x - q.x;
    if (dx > 1e-6) return 1;
    if (dx < -1e-6) return -1;
    final dy = p.y - q.y;
    if (dy > 1e-6) return 1;
    if (dy < -1e-6) return -1;
    final dz = p.z - q.z;
    if (dz > 1e-6) return 1;
    if (dz < -1e-6) return -1;
    return 0;
  }

  final edgeTriangles = mesh.edgeTriangles;
  final faces = mesh.faces;
  final points = mesh.points;
  final triangles = mesh.triangles;
  final keyed = [
    for (final e in edges)
      () {
        final on = edgeTriangles[e]!;
        var low = on[0];
        var lowFace = faces[low];
        var high = lowFace;
        for (var i = 1; i < on.length; i++) {
          final t = on[i];
          final f = faces[t];
          if (f < lowFace) {
            low = t;
            lowFace = f;
          }
          if (f > high) high = f;
        }
        final (a, b) = e;
        final p = points[a], q = points[b];
        final dir = across(p, q);
        final bool turn;
        if (lowFace == high && on.length > 1) {
          turn = dir > 0;
        } else {
          final base = low * 3;
          final t0 = triangles[base],
              t1 = triangles[base + 1],
              t2 = triangles[base + 2];
          final next = t0 == a ? t1 : (t1 == a ? t2 : t0);
          turn = next != b;
        }
        return (
          low: lowFace,
          high: high,
          at: dir < 0 ? p : q,
          to: dir < 0 ? q : p,
          edge: turn ? (b, a) : e,
        );
      }(),
  ];
  keyed.sort((x, y) {
    if (x.low != y.low) return x.low.compareTo(y.low);
    if (x.high != y.high) return x.high.compareTo(y.high);
    final by = across(x.at, y.at);
    return by != 0 ? by : across(x.to, y.to);
  });
  return [for (final k in keyed) k.edge];
}

Iterable<PartEdge> _edges(
  List<CadVec3> corners,
  Iterable<(int, int)> edges, {
  required bool tangent,
}) sync* {
  final pairs = edges.toList();
  final at = <int, List<int>>{};
  for (final (i, (a, b)) in pairs.indexed) {
    (at[a] ??= []).add(i);
    (at[b] ??= []).add(i);
  }
  final used = List.filled(pairs.length, false);
  for (var i = 0; i < pairs.length; i++) {
    if (used[i]) continue;
    used[i] = true;
    final (a, b) = pairs[i];
    final chain = [a, b];
    // On from one end until a corner where the way isn't clear.
    void follow() {
      while (true) {
        final next = at[chain.last]!;
        if (next.length != 2) return;
        final j = used[next[0]] ? next[1] : next[0];
        if (used[j]) return;
        used[j] = true;
        final (c, d) = pairs[j];
        chain.add(c == chain.last ? d : c);
      }
    }

    follow();
    if (chain.first != chain.last) {
      final turned = chain.reversed.toList();
      chain
        ..clear()
        ..addAll(turned);
      follow();
    }
    yield* _split(_steps([for (final p in chain) corners[p]]), tangent);
  }
}

/// [chain] without the points it goes straight on through.
List<CadVec3> _steps(List<CadVec3> chain) {
  final out = [chain.first];
  for (var i = 1; i < chain.length - 1; i++) {
    if (_angle(chain[i] - out.last, chain[i + 1] - chain[i]) > 1e-6) {
      out.add(chain[i]);
    }
  }
  out.add(chain.last);
  if (out.length > 3 &&
      out.first == out.last &&
      _angle(out.last - out[out.length - 2], out[1] - out.first) < 1e-6) {
    out
      ..removeLast()
      ..[0] = out.last;
  }
  return out;
}

double _angle(CadVec3 a, CadVec3 b) => math.atan2(a.cross(b).length, a.dot(b));

/// The most a round edge turns from one straight step to the next: 10
/// degrees, as in `flattenLoop`.
const _mostTurn = math.pi / 18 + 1e-6;

/// Cuts a chain of points into lines and arcs.
Iterable<PartEdge> _split(List<CadVec3> chain, bool tangent) sync* {
  var points = chain;
  final n = points.length - 1;
  CadVec3 step(int i) => points[i + 1] - points[i];
  bool alike(CadVec3 a, CadVec3 b) =>
      (a.length - b.length).abs() < 1e-6 * (a.length + b.length);

  if (n > 2 && points.first == points.last) {
    // Start a closed chain where one of its edges starts.
    for (var i = 0; i < n; i++) {
      final before = step((i + n - 1) % n), after = step(i);
      if (_angle(before, after) > _mostTurn || !alike(before, after)) {
        points = [...points.sublist(i, n), ...points.sublist(0, i + 1)];
        break;
      }
    }
  }

  // What is between the arcs: a line, or some other curve where the steps
  // follow each other with gentle bends.
  final run = <CadVec3>[];
  Iterable<PartEdge> flush() sync* {
    if (run.length == 2) {
      yield StraightEdge(points: [...run], tangent: tangent);
    } else if (run.length > 2) {
      yield FreeEdge(points: [...run], tangent: tangent);
    }
    run.clear();
  }

  var i = 0;
  while (i < n) {
    final arc = _arcFrom(points, i, tangent);
    if (arc != null) {
      yield* flush();
      yield arc;
      i += arc.points.length - 1;
      continue;
    }
    if (run.length > 1 &&
        _angle(run.last - run[run.length - 2], step(i)) > math.pi / 9) {
      yield* flush();
    }
    if (run.isEmpty) run.add(points[i]);
    run.add(points[++i]);
  }
  yield* flush();
}

/// The arc that starts at [points] [i] and takes in as many steps as it can,
/// or null when there is none. All its steps are as long as each other and
/// turn as much, except that the first and the last can be cut short.
RoundEdge? _arcFrom(List<CadVec3> points, int i, bool tangent) {
  final n = points.length - 1;
  CadVec3 step(int k) => points[k + 1] - points[k];
  // Whether the full step from [k] is followed by another like it.
  (CadVec3, double)? turn(int k) {
    if (k + 2 > n) return null;
    final a = step(k), b = step(k + 1);
    final t = _angle(a, b);
    if (t < 1e-5 || t > _mostTurn) return null;
    if ((a.length - b.length).abs() > 1e-6 * (a.length + b.length)) return null;
    return (a.cross(b).normalized(), t);
  }

  for (final first in [i, i + 1]) {
    final found = turn(first);
    if (found == null) continue;
    final (axis, t) = found;
    final chord = step(first);
    final radius = chord.length / (2 * math.sin(t / 2));
    final inward = axis.cross(chord.normalized());
    final center =
        (points[first] + points[first + 1]) * 0.5 +
        inward * (radius * math.cos(t / 2));
    bool on(CadVec3 p) {
      final d = p - center;
      return (d.length - radius).abs() < 1e-6 * radius &&
          d.dot(axis).abs() < 1e-6 * radius;
    }

    // Whether [d] runs along a step that would come next after [from].
    bool part(CadVec3 d, CadVec3 from, double by) {
      final f = Frame3(CadVec3.zero, from, axis.cross(from), axis);
      final way = f.moveVector(CadVec3(math.cos(by), math.sin(by)));
      return d.length < chord.length * (1 + 1e-6) && _angle(d, way) < 1e-6;
    }

    if (first > i && !part(step(i), chord.normalized(), -t)) continue;
    var last = first + 2;
    while (last < n &&
        (last - first + 1) * t < 2 * math.pi + 1e-6 &&
        on(points[last + 1]) &&
        (step(last).length - chord.length).abs() < 1e-6 * chord.length) {
      last++;
    }
    var end = last;
    if (last < n &&
        (last - first + 1) * t < 2 * math.pi &&
        part(step(last), step(last - 1).normalized(), t)) {
      end++;
    }
    final x = (points[i] - center).normalized();
    final frame = Frame3(center, x, axis.cross(x), axis);
    var sweep = (last - first) * t;
    if (first > i) {
      sweep += _angle(points[i] - center, points[first] - center);
    }
    if (end > last) {
      sweep += _angle(points[last] - center, points[end] - center);
    }
    return RoundEdge(
      points: points.sublist(i, end + 1),
      tangent: tangent,
      frame: frame,
      radius: radius,
      sweep: math.min(sweep, 2 * math.pi),
    );
  }
  return null;
}

/// The edges that [block] draws of the part it is, like [partEdges] without
/// the tangent ones. Null for a block that is no part, which has neither
/// faces nor surfaces.
List<PartEdge>? drawnEdges(CadBlock block) {
  if (!block.hasSurfaces && !block.entities.any((e) => e is CadFace)) {
    return null;
  }
  final rounds = <PartEdge>[];
  void round(
    CadVec3 center,
    double radius,
    CadVec3 normal,
    double from,
    double sweep,
  ) {
    if (radius < 1e-6 || sweep < 1e-9) return;
    final z = normal.normalized(), at = ocsToWcs(z, center);
    final x = ocsToWcs(z, CadVec3(math.cos(from), math.sin(from)));
    final frame = Frame3(at, x, z.cross(x), z);
    // In steps like those of a mesh.
    final n = (sweep / _mostTurn).ceil();
    rounds.add(
      RoundEdge(
        points: [
          for (var i = 0; i <= n; i++)
            frame.movePoint(
              CadVec3(
                radius * math.cos(sweep * i / n),
                radius * math.sin(sweep * i / n),
              ),
            ),
        ],
        tangent: false,
        frame: frame,
        radius: radius,
        sweep: sweep,
      ),
    );
  }

  final points = <CadVec3>[];
  final index = <(int, int, int), int>{};
  final pairs = <(int, int)>{};
  int at(CadVec3 p) {
    // Programs that draw parts from a picture round each point on its own.
    int cell(double v) => (v * 1e5).round();
    return index.putIfAbsent((cell(p.x), cell(p.y), cell(p.z)), () {
      points.add(p);
      return points.length - 1;
    });
  }

  void line(CadVec3 p, CadVec3 q) {
    final a = at(p), b = at(q);
    if (a != b) pairs.add(a < b ? (a, b) : (b, a));
  }

  for (final e in block.entities) {
    switch (e) {
      case CadFace(:final corners, :final hiddenEdges):
        for (var i = 0; i < 4; i++) {
          if (hiddenEdges & (1 << i) == 0) {
            line(corners[i], corners[(i + 1) % 4]);
          }
        }
      case CadLine(:final start, :final end):
        line(start, end);
      case CadPolyline(is3d: true, :final vertices, :final closed):
        for (var i = closed ? 0 : 1; i < vertices.length; i++) {
          final a = vertices[(i + vertices.length - 1) % vertices.length];
          final b = vertices[i];
          line(CadVec3(a.x, a.y, a.z), CadVec3(b.x, b.y, b.z));
        }
      case CadCircle():
        round(e.center, e.radius, e.normal, 0, 2 * math.pi);
      case CadArc(:final startAngle, :final endAngle):
        final sweep = (endAngle - startAngle) % (2 * math.pi);
        round(e.center, e.radius, e.normal, startAngle, sweep);
      default:
    }
  }
  return [...rounds, ..._edges(points, pairs, tangent: false)];
}
