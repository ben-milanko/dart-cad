import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'profile.dart';
import 'solid.dart';
import 'surface.dart';

/// The arc from one outline point to the next.
class OutlineArc {
  OutlineArc(CadPolylineVertex a, CadPolylineVertex b)
    : sweep = 4 * math.atan(a.bulge) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final k = (1 - a.bulge * a.bulge) / (4 * a.bulge);
    center = CadVec3((a.x + b.x) / 2 - dy * k, (a.y + b.y) / 2 + dx * k);
    final r = CadVec3(a.x, a.y) - center;
    radius = r.length;
    _start = math.atan2(r.y, r.x);
  }

  /// Radians, positive counter-clockwise.
  final double sweep;
  late final CadVec3 center;
  late final double radius, _start;

  /// Unit vector from the centre to a [fraction] of the way along.
  CadVec3 direction(double fraction) {
    final t = _start + sweep * fraction;
    return CadVec3(math.cos(t), math.sin(t));
  }
}

/// The outlines cleaned, checked and oriented: [outer] counter-clockwise,
/// [holes] clockwise, no arc over half a turn and curves in [splineSides].
List<Loop> checkedOutlines(Loop outer, List<Loop> holes) {
  final loops = <Loop>[];
  var extent = 0.0;
  for (final (i, raw) in [outer, ...holes].indexed) {
    if (raw.any(
      (v) =>
          !v.x.isFinite ||
          !v.y.isFinite ||
          !v.bulge.isFinite ||
          v is SplineVertex &&
              v.curve.poles.any((p) => !p.x.isFinite || !p.y.isFinite),
    )) {
      throw const SolidException('An outline has a point that is no number.');
    }
    var loop = cleanLoop([
      for (final v in raw)
        if (v is SplineVertex) ...splineSides(v.curve) else v,
    ]);
    for (final (i, v) in loop.indexed) {
      final to = loop[(i + 1) % loop.length];
      if (v is SplineVertex &&
          (v.curve.end - CadVec3(to.x, to.y)).length > 1e-6 * v.curve.length) {
        throw const SolidException(
          'A curve in the outline has a gap after it.',
        );
      }
    }
    final area = loop.length < 2 ? 0.0 : loopArea(loop);
    var size = 0.0;
    for (final v in loop) {
      final d = CadVec3(v.x - loop[0].x, v.y - loop[0].y).length;
      size = math.max(size, d);
    }
    if (area.abs() <= 1e-9 * size * size) {
      throw const SolidException('An outline encloses no area.');
    }
    extent = math.max(extent, size);
    if ((area > 0) != (i == 0)) loop = reverseLoop(loop);
    loops.add(halfTurns(loop));
  }
  final flat = [
    for (final l in loops) flattenLoop(l, tolerance: 1e-5 * extent),
  ];
  for (var i = 0; i < flat.length; i++) {
    if (loopsCross(flat[i])) {
      throw const SolidException('An outline crosses itself.');
    }
    for (var j = i + 1; j < flat.length; j++) {
      if (loopsCross(flat[i], flat[j])) {
        throw const SolidException('Two outlines cross.');
      }
      final p = _within(flat[j]);
      if (i == 0 && !loopContains(flat[0], p.x, p.y)) {
        throw const SolidException('A hole is outside the outline.');
      }
      final q = _within(flat[i]);
      if (i > 0 &&
          (loopContains(flat[i], p.x, p.y) ||
              loopContains(flat[j], q.x, q.y))) {
        throw const SolidException('A hole is inside another hole.');
      }
    }
  }
  return loops;
}

/// A point just inside a straight-sided loop, next to its first side.
CadVec3 _within(Loop loop) {
  final a = loop[0], b = loop[1];
  final dx = b.x - a.x, dy = b.y - a.y;
  final s = loopArea(loop) > 0 ? 1e-5 : -1e-5;
  return CadVec3((a.x + b.x) / 2 - dy * s, (a.y + b.y) / 2 + dx * s);
}

/// [loop] with arcs over half a turn cut in two.
Loop halfTurns(Loop loop) => _halved(loop, 1 + 1e-12);

/// [loop], from [halfTurns], with arcs over a third of a turn cut in two.
Loop thirdTurns(Loop loop) => _halved(loop, math.tan(math.pi / 6) + 1e-9);

/// [loop] with arcs of a higher bulge than [most] cut in two.
Loop _halved(Loop loop, double most) => [
  for (var i = 0; i < loop.length; i++)
    if (loop[i].bulge.abs() <= most)
      loop[i]
    else
      ...() {
        final arc = OutlineArc(loop[i], loop[(i + 1) % loop.length]);
        final m = arc.center + arc.direction(0.5) * arc.radius;
        final half = math.tan(arc.sweep / 8);
        return [
          CadPolylineVertex(loop[i].x, loop[i].y, bulge: half),
          CadPolylineVertex(m.x, m.y, bulge: half),
        ];
      }(),
];

/// The side of an outline from [a] to [b] as a free curve.
BSpline sideCurve(CadPolylineVertex a, CadPolylineVertex b) {
  if (a is SplineVertex) return a.curve;
  final from = CadVec3(a.x, a.y), to = CadVec3(b.x, b.y);
  if (a.bulge == 0) return BSpline(1, const [0, 0, 1, 1], [from, to]);
  final arc = OutlineArc(a, b), w = math.cos(arc.sweep / 4);
  CadVec3 at(double k, double r) => arc.center + arc.direction(k) * r;
  if (arc.sweep.abs() < 0.7 * math.pi) {
    final w = math.cos(arc.sweep / 2);
    return BSpline.conic(from, at(0.5, arc.radius / w), to, w);
  }
  // In two halves, as one can't go half way round.
  return BSpline(
    2,
    const [0, 0, 0, 0.5, 0.5, 1, 1, 1],
    [
      from,
      at(0.25, arc.radius / w),
      at(0.5, arc.radius),
      at(0.75, arc.radius / w),
      to,
    ],
    [1, w, 1, w, 1],
  );
}

/// The edge along [curve] once [place] has put it in space, from corner to
/// corner.
SolidEdge splineEdge(
  BSpline curve,
  CadVec3 Function(CadVec3) place,
  SolidVertex from,
  SolidVertex to,
) {
  final c = curve.map(place).between(from.point, to.point);
  return SolidEdge(SplineCurve(c), c.from, c.to, from, to);
}

/// The surface an outline segment sweeps, and whether its normal points into
/// the solid. The outline has distances from the [axes]' Z axis as x and
/// heights along it as y. [middle] is the direction of the middle of the face.
(Surface, bool) turnedSurface(
  Frame3 axes,
  CadVec3 middle,
  CadPolylineVertex a,
  CadPolylineVertex b,
) {
  Frame3 at(double h) =>
      Frame3(axes.at(0, 0, h), middle, axes.z.cross(middle), axes.z);
  if (a is SplineVertex) {
    return (
      TurnedSurface(
        Frame3(axes.origin, middle, axes.z.cross(middle), axes.z),
        a.curve,
      ),
      false,
    );
  }
  if (a.bulge != 0) {
    final arc = OutlineArc(a, b);
    final r = arc.radius, c = arc.center;
    if (c.x.abs() < 1e-9 * r) {
      return (SphereSurface(at(c.y), r), a.bulge < 0);
    }
    // The full circle may cross the axis as long as the arc stays clear of
    // it, on the same side as its centre.
    if (c.x < 0 || c.x < r * (1 + 1e-9) && math.min(a.x, b.x) <= 0) {
      throw const SolidException(
        'An arc that reaches the axis can only be turned when its centre is '
        'on the axis.',
      );
    }
    final m = arc.direction(0.5);
    return (TorusSurface(at(c.y), c.x, r, math.atan2(m.y, m.x)), a.bulge < 0);
  }
  final dr = b.x - a.x, dh = b.y - a.y;
  final near = 1e-10 * (dr.abs() + dh.abs());
  if (dh.abs() <= near) {
    // Outwards is down for an outline running away from the axis.
    final f = at(a.y);
    return (
      PlaneSurface(dr > 0 ? Frame3(f.origin, f.x, f.y * -1, f.z * -1) : f),
      false,
    );
  }
  if (dr.abs() <= near) return (CylinderSurface(at(a.y), a.x), dh < 0);
  return (ConeSurface(at(a.y), a.x, math.atan(dr / dh)), dh < 0);
}

/// The edge from [a] to the next outline point, [b], at a [height] above
/// [frame]'s XY plane.
SolidEdge outlineEdge(
  Frame3 frame,
  double height,
  CadPolylineVertex a,
  CadPolylineVertex b,
  SolidVertex from,
  SolidVertex to,
) {
  if (a is SplineVertex) {
    return splineEdge(a.curve, (p) => frame.at(p.x, p.y, height), from, to);
  }
  if (a.bulge == 0) return SolidEdge.line(from, to);
  final arc = OutlineArc(a, b), x = arc.direction(0);
  final y = CadVec3(-x.y, x.x) * a.bulge.sign;
  return SolidEdge(
    EllipseCurve.circle(
      frame.at(arc.center.x, arc.center.y, height),
      frame.moveVector(x),
      frame.moveVector(y),
      arc.radius,
    ),
    0,
    arc.sweep.abs(),
    from,
    to,
  );
}
