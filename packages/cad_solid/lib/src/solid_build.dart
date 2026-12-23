import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'outline.dart';
import 'profile.dart';
import 'solid.dart';
import 'solid_taper.dart';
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
/// Outlines are in the frame's XY plane and can run either way round. With
/// a [taper], in radians, the sides lean inwards by that angle as they go,
/// and outwards for a negative one; holes get wider as the outside gets
/// narrower.
///
/// With a [lean] it goes sideways as well, by that much of the frame's X and
/// Y for each step up. It can't have a taper too.
///
/// Throws a [SolidException] when outlines cross themselves or each other,
/// or would on the way to the far end.
Solid extrude(
  Loop outer,
  double height, {
  List<Loop> holes = const [],
  double taper = 0,
  CadVec3 lean = CadVec3.zero,
  Frame3 frame = Frame3.world,
}) {
  if (height == 0 || !height.isFinite) {
    throw const SolidException('The height must not be zero.');
  }
  final leans = lean.x != 0 || lean.y != 0;
  if (leans) {
    if (taper != 0) {
      throw const SolidException(
        'An extrusion can be slanted or have a taper, but not both.',
      );
    }
    // At a grazing angle the sides are too thin to tell apart.
    if (!(CadVec3(lean.x, lean.y).length < 100)) {
      throw const SolidException('The extrusion is too close to flat.');
    }
  }
  final loops = [
    for (final l in checkedOutlines(outer, holes)) leans ? thirdTurns(l) : l,
  ];
  final base = height > 0
      ? frame
      : Frame3(frame.at(0, 0, height), frame.x, frame.y, frame.z);
  final h = height.abs();
  if (taper != 0) {
    // Going down, the frame is at the far end.
    return height > 0
        ? taperedSolid(loops, h, taper, frame)
        : taperedSolid(
            [for (final l in loops) mirroredLoop(l)],
            h,
            taper,
            Frame3(frame.origin, frame.x, frame.y * -1, frame.z * -1),
          );
  }
  if (leans) {
    // Drawn on the frame's own plane, which is the top when it goes down.
    final start = lean * math.min(height, 0);
    return _slanted(
      [
        for (final l in loops)
          mapLoop(l, (p) => CadVec3(p.x + start.x, p.y + start.y)),
      ],
      CadVec3(lean.x * h, lean.y * h, h),
      base,
    );
  }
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
      if (a is SplineVertex) {
        under = outlineEdge(base, 0, a, b, low[i], low[j]);
        over = outlineEdge(base, h, a, b, high[i], high[j]);
        surface = ExtrudedSurface(base, a.curve);
      } else if (a.bulge == 0) {
        under = SolidEdge.line(low[i], low[j]);
        over = SolidEdge.line(high[i], high[j]);
        final d = (low[j].point - low[i].point).normalized();
        surface = PlaneSurface(
          Frame3(low[i].point, d, base.z, d.cross(base.z)),
        );
      } else {
        final arc = OutlineArc(a, b);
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
  return _between(base, h, bottoms, tops, sides);
}

/// The solid with [sides] from the [frame]'s XY plane to [height] above it.
Solid _between(
  Frame3 frame,
  double height,
  List<EdgeLoop> bottoms,
  List<EdgeLoop> tops,
  List<SolidFace> sides,
) => Solid([
  SolidLump(
    SolidShell([
      SolidFace(
        PlaneSurface(Frame3(frame.origin, frame.x, frame.y * -1, frame.z * -1)),
        bottoms,
      ),
      SolidFace(
        PlaneSurface(Frame3(frame.at(0, 0, height), frame.x, frame.y, frame.z)),
        tops,
      ),
      ...sides,
    ]),
  ),
]);

/// [loops] on the [frame]'s XY plane, moved up along [way].
Solid _slanted(List<Loop> loops, CadVec3 way, Frame3 frame) {
  // Square to the way, where round sides have an ellipse.
  final square = frameAt(frame.origin, frame.moveVector(way), frame.x);
  CadVec3 seen(CadVec3 p) {
    final q = square.local(frame.at(p.x, p.y));
    return CadVec3(q.x, q.y);
  }

  final sides = <SolidFace>[];
  final bottoms = <EdgeLoop>[], tops = <EdgeLoop>[];
  for (final loop in loops) {
    final n = loop.length;
    final far = mapLoop(loop, (p) => CadVec3(p.x + way.x, p.y + way.y));
    final low = [for (final v in loop) SolidVertex(frame.at(v.x, v.y))];
    final high = [for (final v in far) SolidVertex(frame.at(v.x, v.y, way.z))];
    final up = [for (var i = 0; i < n; i++) SolidEdge.line(low[i], high[i])];
    final bottom = <EdgeUse>[], top = <EdgeUse>[];
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final under = outlineEdge(frame, 0, loop[i], loop[j], low[i], low[j]);
      final over = outlineEdge(frame, way.z, far[i], far[j], high[i], high[j]);
      final d = (low[j].point - low[i].point).normalized();
      final z = d.cross(square.z).normalized();
      bottom.add(EdgeUse(under));
      top.add(EdgeUse(over));
      sides.add(
        SolidFace(
          loop[i] is! SplineVertex && loop[i].bulge == 0
              ? PlaneSurface(Frame3(low[i].point, d, z.cross(d), z))
              : ExtrudedSurface(square, sideCurve(loop[i], loop[j]).map(seen)),
          [
            [
              EdgeUse(under),
              EdgeUse(up[j]),
              EdgeUse(over, reversed: true),
              EdgeUse(up[i], reversed: true),
            ],
          ],
        ),
      );
    }
    bottoms.add([for (final u in bottom.reversed) u.opposite]);
    tops.add(top);
  }
  return _between(frame, way.z, bottoms, tops, sides);
}

double _extent(Loop loop) {
  final b = CadBounds();
  for (final v in flattenLoop(loop, tolerance: double.infinity)) {
    b.add(v.x, v.y);
  }
  return b.width + b.height;
}

/// [curve], drawn beside the Y axis, in pieces that only reach the axis at one
/// end each.
List<SplineVertex> _besideAxis(BSpline curve, double near) {
  final times = curve.steps(1e-3 * curve.length, math.pi / 18);
  for (var i = 1; i < times.length; i++) {
    // Where it is nearest between these two, if that isn't at either end.
    var a = times[i - 1], b = times[i];
    final dips = curve.at(a).$2.x < 0 && curve.at(b).$2.x > 0;
    for (var k = 0; dips && k < 50; k++) {
      final m = (a + b) / 2;
      curve.at(m).$2.x < 0 ? a = m : b = m;
    }
    if ((dips || i + 1 < times.length) && curve.at(b).$1.x <= near) {
      throw const SolidException(
        'A curve in the outline touches the axis between its ends.',
      );
    }
  }
  if (curve.start.x > 0 || curve.end.x > 0) return [SplineVertex(curve)];
  final middle = times[times.length ~/ 2];
  return [
    SplineVertex(curve.part(curve.from, middle)),
    SplineVertex(curve.part(middle, curve.to)),
  ];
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

  final flat = checkedOutlines(outer, holes);
  var reach = 0.0, low = 0.0, high = 0.0;
  // Arcs and curves can reach across the axis between corners that don't.
  for (final v in flattenLoop(
    flat.first,
    tolerance: hasSplines(flat.first) ? 1e-6 * _extent(flat.first) : 1e300,
  )) {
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
  CadVec3 aside(CadVec3 p) {
    final d = CadVec3(p.x - axisFrom.x, p.y - axisFrom.y);
    return CadVec3(d.dot(out), d.dot(k));
  }

  // Ends within reach of the axis are on it. The points that shape a curve
  // stay where they are: they may be across the axis when the curve isn't.
  CadVec3 snapped(CadVec3 p) => p.x < near ? CadVec3(0, p.y) : p;

  Loop turned(Loop loop) => [
    for (final v in mapLoop(loop, aside, flip: side < 0))
      if (v is SplineVertex)
        ..._besideAxis(
          v.curve.between(snapped(v.curve.start), snapped(v.curve.end)),
          near,
        )
      else
        CadPolylineVertex(v.x < near ? 0 : v.x, v.y, bulge: v.bulge),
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
            if (loop[i] case SplineVertex(:final curve)) {
              return splineEdge(curve, (p) => place(t, p.x, p.y), a, b);
            }
            if (loop[i].bulge == 0) {
              return onAxis[i] && onAxis[j] && s > 0
                  ? outlines.first[i]
                  : SolidEdge.line(a, b);
            }
            final arc = OutlineArc(loop[i], loop[j]);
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
        final (surface, reversed) = turnedSurface(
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
