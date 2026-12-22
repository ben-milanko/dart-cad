import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'profile.dart';
import 'solid.dart';
import 'surface.dart';

/// A box with a corner at the [frame]'s origin and its sides along the axes.
Solid boxSolid(
  double length,
  double width,
  double height, {
  Frame3 frame = Frame3.world,
}) {
  _positive({'length': length, 'width': width, 'height': height});
  return extrude(rectangleLoop(0, 0, length, width), height, frame: frame);
}

/// A right-angled wedge on the [frame]'s XY plane: [height] tall over the Y
/// axis, sloping down to nothing at [length] along X.
Solid wedgeSolid(
  double length,
  double width,
  double height, {
  Frame3 frame = Frame3.world,
}) {
  _positive({'length': length, 'width': width, 'height': height});
  // Drawn in the XZ plane and extruded along Y.
  return extrude(
    const [CadPolylineVertex(0, 0)] +
        [CadPolylineVertex(0, length), CadPolylineVertex(height, 0)],
    width,
    frame: Frame3(frame.origin, frame.z, frame.x, frame.y),
  );
}

/// A cylinder standing on the [frame]'s XY plane, centred on its origin.
Solid cylinderSolid(
  double radius,
  double height, {
  Frame3 frame = Frame3.world,
}) {
  _positive({'radius': radius, 'height': height});
  return extrude(circleLoop(0, 0, radius), height, frame: frame);
}

/// A cone standing on the [frame]'s XY plane, centred on its origin. With a
/// [topRadius] it is cut off flat.
Solid coneSolid(
  double radius,
  double height, {
  double topRadius = 0,
  Frame3 frame = Frame3.world,
}) {
  _positive({'height': height});
  if (radius < 0 || topRadius < 0 || radius + topRadius <= 0) {
    throw const SolidException('A cone needs a radius above zero.');
  }
  return revolve(
    [
      const CadPolylineVertex(0, 0),
      if (radius > 0) CadPolylineVertex(radius, 0),
      if (topRadius > 0) CadPolylineVertex(topRadius, height),
      CadPolylineVertex(0, height),
    ],
    axisFrom: CadVec3.zero,
    axisTo: const CadVec3(0, 1),
    frame: _upright(frame),
  );
}

/// A sphere centred on the [frame]'s origin.
Solid sphereSolid(double radius, {Frame3 frame = Frame3.world}) {
  _positive({'radius': radius});
  return revolve(
    [CadPolylineVertex(0, -radius, bulge: 1), CadPolylineVertex(0, radius)],
    axisFrom: CadVec3.zero,
    axisTo: const CadVec3(0, 1),
    frame: _upright(frame),
  );
}

/// A ring around the [frame]'s Z axis: [radius] to the middle of the tube,
/// [tube] the tube's own radius.
Solid torusSolid(double radius, double tube, {Frame3 frame = Frame3.world}) {
  _positive({'radius': radius, 'tube radius': tube});
  if (tube >= radius) {
    throw const SolidException(
      'A ring needs a tube radius smaller than its radius.',
    );
  }
  return revolve(
    circleLoop(radius, 0, tube),
    axisFrom: CadVec3.zero,
    axisTo: const CadVec3(0, 1),
    frame: _upright(frame),
  );
}

/// [frame] with its XZ plane as the outline plane.
Frame3 _upright(Frame3 frame) =>
    Frame3(frame.origin, frame.x, frame.z, frame.y * -1);

void _positive(Map<String, double> sizes) {
  for (final MapEntry(:key, :value) in sizes.entries) {
    if (!(value > 0) || !value.isFinite) {
      throw SolidException('The $key must be above zero.');
    }
  }
}

/// The solid swept by moving [outer], less its [holes], [height] along the
/// [frame]'s Z axis. A negative height goes the other way.
///
/// Outlines are in the frame's XY plane and can run either way round.
/// Throws a [SolidException] when they cross themselves or each other.
Solid extrude(
  Loop outer,
  double height, {
  List<Loop> holes = const [],
  Frame3 frame = Frame3.world,
}) {
  if (height == 0 || !height.isFinite) {
    throw const SolidException('The height must not be zero.');
  }
  final loops = _checked(outer, holes);
  final base = height > 0
      ? frame
      : Frame3(frame.at(0, 0, height), frame.x, frame.y, frame.z);
  final h = height.abs();
  final sides = <SolidFace>[];
  final bottoms = <EdgeLoop>[], tops = <EdgeLoop>[];
  for (final loop in loops) {
    final n = loop.length;
    final low = [for (final v in loop) SolidVertex(base.at(v.x, v.y))];
    final high = [for (final v in loop) SolidVertex(base.at(v.x, v.y, h))];
    final up = [for (var i = 0; i < n; i++) SolidEdge.line(low[i], high[i])];
    final bottom = <EdgeUse>[], top = <EdgeUse>[];
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final a = loop[i], b = loop[j];
      final SolidEdge under, over;
      final Surface surface;
      if (a.bulge == 0) {
        under = SolidEdge.line(low[i], low[j]);
        over = SolidEdge.line(high[i], high[j]);
        final d = (low[j].point - low[i].point).normalized();
        surface = PlaneSurface(
          Frame3(low[i].point, d, base.z, d.cross(base.z)),
        );
      } else {
        final arc = _Arc(a, b);
        final x = base.moveVector(arc.direction(0));
        final y = base.moveVector(
          CadVec3(-arc.direction(0).y, arc.direction(0).x) * arc.sweep.sign,
        );
        SolidEdge edge(double z, SolidVertex from, SolidVertex to) => SolidEdge(
          EllipseCurve.circle(
            base.at(arc.center.x, arc.center.y, z),
            x,
            y,
            arc.radius,
          ),
          0,
          arc.sweep.abs(),
          from,
          to,
        );
        under = edge(0, low[i], low[j]);
        over = edge(h, high[i], high[j]);
        surface = CylinderSurface(
          frameAt(
            base.at(arc.center.x, arc.center.y),
            base.z,
            base.moveVector(arc.direction(0.5)),
          ),
          arc.radius,
        );
      }
      bottom.add(EdgeUse(under));
      top.add(EdgeUse(over));
      sides.add(
        SolidFace(surface, [
          [
            EdgeUse(under),
            EdgeUse(up[j]),
            EdgeUse(over, reversed: true),
            EdgeUse(up[i], reversed: true),
          ],
        ], reversed: a.bulge < 0),
      );
    }
    bottoms.add([for (final u in bottom.reversed) u.opposite]);
    tops.add(top);
  }
  return Solid([
    SolidLump(
      SolidShell([
        SolidFace(
          PlaneSurface(Frame3(base.origin, base.x, base.y * -1, base.z * -1)),
          bottoms,
        ),
        SolidFace(
          PlaneSurface(Frame3(base.at(0, 0, h), base.x, base.y, base.z)),
          tops,
        ),
        ...sides,
      ]),
    ),
  ]);
}

/// The solid swept by turning [outer], less its [holes], about the line from
/// [axisFrom] to [axisTo] by [angle] radians (a full turn unless given),
/// right-handed about that direction.
///
/// Outlines and axis are in the [frame]'s XY plane. The outlines may touch
/// the axis but not cross it. Throws a [SolidException] for outlines that
/// can't be turned into a solid.
Solid revolve(
  Loop outer, {
  List<Loop> holes = const [],
  required CadVec3 axisFrom,
  required CadVec3 axisTo,
  double angle = 2 * math.pi,
  Frame3 frame = Frame3.world,
}) {
  final line = CadVec3(axisTo.x - axisFrom.x, axisTo.y - axisFrom.y);
  if (line.length < 1e-12) {
    throw const SolidException('The axis needs two different points.');
  }
  if (angle == 0 || !angle.isFinite) {
    throw const SolidException('The angle must not be zero.');
  }
  // Turning backwards is turning forwards about the reversed axis.
  final k = line.normalized() * angle.sign;
  final full = angle.abs() >= 2 * math.pi - 1e-9;
  final turn = full ? 2 * math.pi : angle.abs();

  final flat = _checked(outer, holes);
  var reach = 0.0, low = 0.0, high = 0.0;
  // Arcs can reach across the axis between corners that don't.
  for (final v in flattenLoop(flat.first, tolerance: double.infinity)) {
    final d = CadVec3(v.x - axisFrom.x, v.y - axisFrom.y);
    final side = k.y * d.x - k.x * d.y;
    low = math.min(low, side);
    high = math.max(high, side);
    reach = math.max(reach, d.length);
  }
  final near = 1e-9 * reach;
  if (low < -near && high > near) {
    throw const SolidException('The outline crosses the axis.');
  }
  // The outline as distance from the axis (x) and height along it (y).
  final side = high > near ? 1.0 : -1.0;
  final out = CadVec3(k.y, -k.x) * side;
  Loop turned(Loop loop) => [
    for (final v in loop)
      () {
        final d = CadVec3(v.x - axisFrom.x, v.y - axisFrom.y);
        final r = d.dot(out);
        return CadPolylineVertex(
          r < near ? 0 : r,
          d.dot(k),
          bulge: v.bulge * side,
        );
      }(),
  ];
  final loops = [
    for (final (i, l) in flat.indexed)
      () {
        final t = turned(l);
        return (loopArea(t) > 0) == (i == 0) ? t : reverseLoop(t);
      }(),
  ];

  final z = frame.moveVector(k);
  final x = frame.moveVector(out);
  final axes = Frame3(frame.at(axisFrom.x, axisFrom.y), x, z.cross(x), z);

  CadVec3 radial(double t) => axes.x * math.cos(t) + axes.y * math.sin(t);
  CadVec3 place(double t, double r, double h) =>
      axes.origin + radial(t) * r + axes.z * h;

  final parts = turn > math.pi + 1e-9 ? 2 : 1;
  final stops = [for (var i = 0; i <= parts; i++) turn * i / parts];
  final faces = <SolidFace>[];
  final starts = <EdgeLoop>[], ends = <EdgeLoop>[];

  for (final loop in loops) {
    final n = loop.length;
    // Corners and outline edges at each stop; a full turn ends where it
    // starts, and points on the axis stay where they are.
    final onAxis = [for (final v in loop) v.x == 0];
    final corners = <List<SolidVertex>>[];
    final outlines = <List<SolidEdge>>[];
    for (final (s, t) in stops.indexed) {
      if (full && s == parts) {
        corners.add(corners.first);
        outlines.add(outlines.first);
        break;
      }
      corners.add([
        for (var i = 0; i < n; i++)
          onAxis[i] && s > 0
              ? corners.first[i]
              : SolidVertex(place(t, loop[i].x, loop[i].y)),
      ]);
      outlines.add([
        for (var i = 0; i < n; i++)
          () {
            final j = (i + 1) % n;
            final a = corners.last[i], b = corners.last[j];
            if (loop[i].bulge == 0) {
              return onAxis[i] && onAxis[j] && s > 0
                  ? outlines.first[i]
                  : SolidEdge.line(a, b);
            }
            final arc = _Arc(loop[i], loop[j]);
            final d = arc.direction(0);
            final e = CadVec3(-d.y, d.x) * arc.sweep.sign;
            return SolidEdge(
              EllipseCurve.circle(
                place(t, arc.center.x, arc.center.y),
                radial(t) * d.x + axes.z * d.y,
                radial(t) * e.x + axes.z * e.y,
                arc.radius,
              ),
              0,
              arc.sweep.abs(),
              a,
              b,
            );
          }(),
      ]);
    }
    for (var p = 0; p < parts; p++) {
      final from = stops[p], to = stops[p + 1];
      final x = radial(from), y = axes.z.cross(x);
      final rings = [
        for (var i = 0; i < n; i++)
          onAxis[i]
              ? null
              : SolidEdge(
                  EllipseCurve.circle(
                    axes.at(0, 0, loop[i].y),
                    x,
                    y,
                    loop[i].x,
                  ),
                  0,
                  to - from,
                  corners[p][i],
                  corners[p + 1][i],
                ),
      ];
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final a = loop[i], b = loop[j];
        if (a.bulge == 0 && onAxis[i] && onAxis[j]) continue;
        final (surface, reversed) = _turnedSurface(
          axes,
          radial((from + to) / 2),
          a,
          b,
        );
        faces.add(
          SolidFace(surface, [
            [
              if (rings[i] case final r?) EdgeUse(r),
              EdgeUse(outlines[p + 1][i]),
              if (rings[j] case final r?) EdgeUse(r, reversed: true),
              EdgeUse(outlines[p][i], reversed: true),
            ],
          ], reversed: reversed),
        );
      }
    }
    if (!full) {
      starts.add([for (final e in outlines.first) EdgeUse(e)]);
      ends.add([
        for (final e in outlines.last.reversed) EdgeUse(e, reversed: true),
      ]);
    }
  }
  if (!full) {
    faces
      ..add(
        SolidFace(
          PlaneSurface(Frame3(axes.origin, axes.x, axes.z, axes.y * -1)),
          starts,
        ),
      )
      ..add(
        SolidFace(
          PlaneSurface(
            Frame3(
              axes.origin,
              axes.z,
              radial(turn),
              axes.z.cross(radial(turn)),
            ),
          ),
          ends,
        ),
      );
  }
  return Solid([SolidLump(SolidShell(faces))]);
}

/// The surface an outline segment sweeps, and whether its normal points into
/// the solid. [middle] is the direction of the middle of the face.
(Surface, bool) _turnedSurface(
  Frame3 axes,
  CadVec3 middle,
  CadPolylineVertex a,
  CadPolylineVertex b,
) {
  Frame3 at(double h) =>
      Frame3(axes.at(0, 0, h), middle, axes.z.cross(middle), axes.z);
  if (a.bulge != 0) {
    final arc = _Arc(a, b);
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

/// The arc from one outline point to the next.
class _Arc {
  _Arc(CadPolylineVertex a, CadPolylineVertex b)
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
/// [holes] clockwise, no arc over half a turn.
List<Loop> _checked(Loop outer, List<Loop> holes) {
  final loops = <Loop>[];
  var extent = 0.0;
  for (final (i, raw) in [outer, ...holes].indexed) {
    if (raw.any((v) => !v.x.isFinite || !v.y.isFinite || !v.bulge.isFinite)) {
      throw const SolidException('An outline has a point that is no number.');
    }
    var loop = cleanLoop(raw);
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
    loops.add(_halfTurns(loop));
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
Loop _halfTurns(Loop loop) => [
  for (var i = 0; i < loop.length; i++)
    if (loop[i].bulge.abs() <= 1 + 1e-12)
      loop[i]
    else
      ...() {
        final arc = _Arc(loop[i], loop[(i + 1) % loop.length]);
        final m = arc.center + arc.direction(0.5) * arc.radius;
        final half = math.tan(arc.sweep / 8);
        return [
          CadPolylineVertex(loop[i].x, loop[i].y, bulge: half),
          CadPolylineVertex(m.x, m.y, bulge: half),
        ];
      }(),
];
