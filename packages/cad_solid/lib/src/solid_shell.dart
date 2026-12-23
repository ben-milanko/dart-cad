import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'boolean.dart';
import 'curve.dart';
import 'face_graph.dart';
import 'frame.dart';
import 'self_crossing.dart';
import 'solid.dart';
import 'surface.dart';
import 'surface_crossing.dart';

/// [solid] hollowed out, with walls as thick as [thickness] and without a wall
/// at the faces in [open].
///
/// The walls are inside of the solid, or outside of it, around a hollow of
/// its shape, when [thickness] is below zero. Without open faces the hollow is
/// closed all round. Corners stay sharp on both sides, and the two sides of a
/// rounding have the same centre.
///
/// Handles planes, cylinders, cones, spheres and rings. Throws a
/// [SolidException] for other faces, and when the walls don't fit: every face
/// must still be there on the other side of its wall.
Solid shellSolid(
  Solid solid,
  double thickness, {
  Iterable<SolidFace> open = const [],
}) {
  if (thickness == 0 || !thickness.isFinite) {
    throw const SolidException('A wall needs a thickness other than zero.');
  }
  final offset = _Offset(solid, thickness, wholeFaces(solid, open));
  final other = offset.run();
  return thickness > 0
      ? subtractSolids(solid, other)
      : subtractSolids(other, solid);
}

/// [faces] with those that they are only pieces of: the halves of a hole.
Set<SolidFace> wholeFaces(Solid solid, Iterable<SolidFace> faces) {
  final near = 1e-7 * solid.bounds.diagonal;
  final out = {...faces};
  final beside = <SolidEdge, List<SolidFace>>{};
  for (final f in solid.faces) {
    for (final u in f.uses) {
      if (solid.seams.contains(u.edge)) (beside[u.edge] ??= []).add(f);
    }
  }
  final next = [...out];
  while (next.isNotEmpty) {
    final f = next.removeLast();
    for (final u in f.uses) {
      for (final g in beside[u.edge] ?? const <SolidFace>[]) {
        if (sameSurface(f, g, near) && out.add(g)) next.add(g);
      }
    }
  }
  return out;
}

const _tooThick = SolidException(
  'The wall is too thick for the smallest faces or roundings here. Make it '
  'thinner, or hollow the solid out before its edges are rounded or cut off.',
);

/// Moves the faces of a solid and lets them meet again.
class _Offset {
  _Offset(this.solid, this.thickness, this.open)
    : size = solid.bounds.diagonal,
      near = 1e-7 * solid.bounds.diagonal;

  final Solid solid;

  /// How far each face moves into the solid.
  final double thickness;

  /// Faces that stay where they are.
  final Set<SolidFace> open;

  final double size, near;

  late final _surfaces = {for (final f in solid.faces) f: _moved(f)};
  final _corners = <SolidVertex, SolidVertex>{};

  /// The new edge for each, and whether it runs the other way.
  final _edges = <SolidEdge, (SolidEdge, bool)>{};

  Solid run() {
    final around = <SolidVertex, Set<SolidFace>>{};
    final beside = <SolidEdge, List<SolidFace>>{};
    for (final f in solid.faces) {
      for (final u in f.uses) {
        (beside[u.edge] ??= []).add(f);
        (around[u.start] ??= {}).add(f);
      }
    }
    for (final e in solid.seams) {
      final [a, b] = beside[e]!;
      if (_way(a).abs() != _way(b).abs()) {
        throw const SolidException(
          'A face that runs on smoothly into another can\'t be left open '
          'without it. Hollow the solid out before its edges are rounded.',
        );
      }
    }
    for (final MapEntry(key: v, value: faces) in around.entries) {
      _corners[v] = SolidVertex(_corner(v.point, faces));
    }
    for (final MapEntry(key: e, value: [a, b]) in beside.entries) {
      _edges[e] = _edge(e, a, b);
    }
    SolidShell shell(SolidShell s) => SolidShell([
      for (final f in s.faces)
        SolidFace(_surfaces[f]!, [
          for (final l in f.loops)
            [
              for (final u in l)
                if (_edges[u.edge]! case (final e, final turned))
                  EdgeUse(e, reversed: u.reversed != turned),
            ],
        ], reversed: f.reversed),
    ]);
    final out = Solid([
      for (final l in solid.lumps)
        SolidLump(shell(l.outer), [for (final v in l.voids) shell(v)]),
    ]);
    if (out.problems().isNotEmpty ||
        selfCrossing(out) != null ||
        !_isClear(out)) {
      throw _tooThick;
    }
    return out;
  }

  /// How far the surface of [f] moves along its normal.
  double _way(SolidFace f) => open.contains(f)
      ? 0
      : f.reversed
      ? thickness
      : -thickness;

  Surface _moved(SolidFace f) {
    final by = _way(f), s = f.surface;
    if (by == 0) return s;
    double size(double radius) =>
        radius + by > near ? radius + by : throw _tooThick;
    switch (s) {
      case PlaneSurface(
        frame: Frame3(:final origin, :final x, :final y, :final z),
      ):
        return PlaneSurface(Frame3(origin + z * by, x, y, z));
      case CylinderSurface(:final frame, :final radius):
        return CylinderSurface(frame, size(radius));
      case SphereSurface(:final frame, :final radius):
        return SphereSurface(frame, size(radius));
      case TorusSurface(
        :final frame,
        :final radius,
        :final tube,
        :final midTube,
      ):
        return TorusSurface(frame, radius, size(tube), midTube);
      case ConeSurface(:final frame, :final radius, :final slope):
        final now = radius + by / math.cos(slope);
        if (now > radius / 4) return ConeSurface(frame, now, slope);
        // Kept clear of the tip.
        return ConeSurface(
          Frame3(
            frame.at(0, 0, -by / math.sin(slope)),
            frame.x,
            frame.y,
            frame.z,
          ),
          radius,
          slope,
        );
      case ExtrudedSurface() ||
          TurnedSurface() ||
          LoftSurface() ||
          BendEndSurface() ||
          SplineSurface():
        throw const SolidException(
          'A solid with free curves or twisted sides can\'t be hollowed out.',
        );
    }
  }

  /// Where the moved [faces] meet that met at [p].
  CadVec3 _corner(CadVec3 p, Set<SolidFace> faces) {
    final all = [for (final f in faces) _surfaces[f]!];
    bool fits(CadVec3 q) => all.every((s) => s.distance(q).abs() < near);
    for (final f in faces) {
      if (f.surface.tip case final tip? when (tip - p).length < near) {
        final q = _surfaces[f]!.tip!;
        return fits(q) ? q : throw _tooThick;
      }
    }
    // The shortest way to all of them, again until it is there: faces that
    // run on smoothly there count as one.
    var q = p;
    for (var i = 0; i < 40; i++) {
      final left = [for (final s in all) (s.normal(q), -s.distance(q))];
      final axes = <CadVec3>[];
      var step = CadVec3.zero;
      while (axes.length < 3) {
        (CadVec3, double)? best;
        var most = 1e-4;
        for (final (n, d) in left) {
          final rest = axes.fold(n, (r, a) => r - a * r.dot(a));
          if (rest.length <= most) continue;
          most = rest.length;
          best = (rest * (1 / most), (d - n.dot(step)) / most);
        }
        if (best == null) break;
        axes.add(best.$1);
        step = step + best.$1 * best.$2;
      }
      q = q + step;
      if (step.length < 1e-13 * size) break;
    }
    if (fits(q)) return q;
    throw const SolidException(
      'More than three faces meet at a corner, and with walls there they '
      'would no longer meet in one point.',
    );
  }

  (SolidEdge, bool) _edge(SolidEdge e, SolidFace f, SolidFace g) {
    final from = _corners[e.start]!, to = _corners[e.end]!;
    final a = _surfaces[f]!, b = _surfaces[g]!;
    if ((from.point - to.point).length < near) throw _tooThick;
    final curve = solid.seams.contains(e)
        ? _along(e, f, from.point, to.point)
        : _crossing(e, a, b, from.point, to.point);
    final now = curve == null ? null : _between(e, curve, from, to);
    if (now == null ||
        [0.0, 0.25, 0.5, 0.75, 1.0].any(
          (t) =>
              a.distance(now.$1.at(t)).abs() > near ||
              b.distance(now.$1.at(t)).abs() > near,
        )) {
      throw _tooThick;
    }
    return now;
  }

  /// [e], over which [f] runs on smoothly, moved along with it.
  Curve3? _along(SolidEdge e, SolidFace f, CadVec3 from, CadVec3 to) {
    switch (e.curve) {
      case LineCurve():
        return LineCurve(from, (to - from).normalized());
      case EllipseCurve(
        isCircle: true,
        :final center,
        :final x,
        :final y,
        :final a,
      ):
        final by = f.surface.normal(e.middle) * _way(f);
        final out = (e.middle - center).normalized(), up = x.cross(y);
        final radius = a + by.dot(out);
        return radius > near
            ? EllipseCurve.circle(center + up * by.dot(up), x, y, radius)
            : null;
      default:
        throw const SolidException(
          'Faces that run on smoothly over an edge that is no line or arc '
          'can\'t be hollowed out.',
        );
    }
  }

  /// Where [a] and [b] cross, next to where [e] was.
  Curve3? _crossing(
    SolidEdge e,
    Surface a,
    Surface b,
    CadVec3 from,
    CadVec3 to,
  ) {
    final u = from - e.start.point, v = to - e.end.point;
    CadVec3? at(double t) => ontoBoth(a, b, e.at(t) + u * (1 - t) + v * t);
    final middle = at(0.5);
    double off(Curve3 c, CadVec3 p) => (c.at(c.nearest(p)) - p).length;
    if (middle != null) {
      for (final c
          in exactCrossing(a, b, size, near)?.curves ?? const <Curve3>[]) {
        if ([from, middle, to].every((p) => off(c, p) < near)) return c;
      }
    }
    const pieces = 32;
    final points = [from];
    for (var i = 1; i < pieces; i++) {
      final p = at(i / pieces);
      if (p == null) return null;
      points.add(p);
    }
    points.add(to);
    for (var i = 0; i < pieces; i++) {
      final was = e.at((i + 1) / pieces) - e.at(i / pieces);
      if ((points[i + 1] - points[i]).dot(was) <= 0) return null;
    }
    return CrossingCurve(a, b, points, closed: false);
  }

  /// The piece of [curve] that goes the way [e] does. Null when its ends have
  /// changed places.
  (SolidEdge, bool)? _between(
    SolidEdge e,
    Curve3 curve,
    SolidVertex from,
    SolidVertex to,
  ) {
    final way = e.curve.derivative((e.from + e.to) / 2);
    final by = from.point - e.start.point + to.point - e.end.point;
    final middle = e.middle + by * 0.5;
    (SolidEdge, bool)? best;
    var least = double.infinity;
    // Both ways round a circle lead from one end to the other.
    for (final turned in [false, true]) {
      final (a, b) = turned ? (to, from) : (from, to);
      final start = curve.nearest(a.point);
      var end = curve.nearest(b.point);
      if (curve.period case final period?) {
        while (end <= start) {
          end += period;
        }
      }
      if (end <= start) continue;
      final now = SolidEdge(curve, start, end, a, b);
      final off = (now.middle - middle).length;
      if (off < least) (best, least) = ((now, turned), off);
    }
    if (best == null) return null;
    final (now, turned) = best;
    final along = curve.derivative((now.from + now.to) / 2).dot(way);
    return (turned ? along < 0 : along > 0) ? best : null;
  }

  /// Whether the edges of [moved] are as far from the faces of the solid as
  /// the wall is thick: with less, two walls run into each other.
  bool _isClear(Solid moved) {
    final far = thickness.abs() - 10 * near;
    for (final e in moved.edges) {
      for (final t in e.fractions(e.curve is LineCurve ? 6 : 12)) {
        final p = e.at(t);
        for (final f in solid.faces) {
          if (open.contains(f)) continue;
          final d = f.surface.distance(p);
          if (d.abs() < far &&
              f.locate(f.surface.project(p), near) != Containment.outside) {
            return false;
          }
        }
      }
    }
    return true;
  }
}
