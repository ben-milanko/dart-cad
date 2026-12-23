import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';

/// A closed outline: straight and arc segments, the last joining the first.
/// Arcs are bulges, as in [CadPolyline].
///
/// The outlines of solids can have free curves too, as [SplineVertex]es.
/// Sheet metal can't.
typedef Loop = List<CadPolylineVertex>;

/// A corner of an outline that is joined to the next one by a [curve], which
/// starts here and ends there. Its [bulge] is 0.
class SplineVertex extends CadPolylineVertex {
  SplineVertex(this.curve) : super(curve.start.x, curve.start.y);

  final BSpline curve;
}

/// Whether any side of [loop] is a free curve.
bool hasSplines(Loop loop) => loop.any((v) => v is SplineVertex);

/// The sides of an outline that [curve] makes: pieces that turn well under
/// half a turn, without corners in them. Throws a [SolidException] when it
/// jumps or stands still.
List<CadPolylineVertex> splineSides(BSpline curve) => [
  for (final p in curve.pieces)
    if (p.isStraight(1e-9 * p.length))
      CadPolylineVertex(p.start.x, p.start.y)
    else
      SplineVertex(p),
];

/// [loop] with [move] done to it, which may turn, shift, scale and, if it is
/// said to [flip], mirror. The corners stay in the same order.
Loop mapLoop(Loop loop, CadVec3 Function(CadVec3) move, {bool flip = false}) =>
    [
      for (final v in loop)
        if (v is SplineVertex)
          SplineVertex(v.curve.map(move))
        else
          switch (move(CadVec3(v.x, v.y))) {
            final p => CadPolylineVertex(
              p.x,
              p.y,
              bulge: flip ? 0 - v.bulge : v.bulge,
            ),
          },
    ];

/// The closed outline [e] draws, or null when it isn't a flat closed curve
/// in a plane parallel to XY. Handles closed polylines and circles.
Loop? loopFromEntity(CadEntity e) {
  switch (e) {
    case CadCircle(:final center, :final radius, :final normal)
        when normal.isUnitZ && radius > 0:
      return circleLoop(center.x, center.y, radius);
    case CadPolyline(:final vertices, :final normal, :final is3d)
        when !is3d && normal.isUnitZ:
      final first = vertices.firstOrNull;
      if (first == null) return null;
      final last = vertices.last;
      final joined =
          vertices.length > 1 && first.x == last.x && first.y == last.y;
      if (!e.closed && !joined) return null;
      final loop = cleanLoop(vertices);
      return loop.length < 2 || loopArea(loop).abs() < 1e-12 ? null : loop;
    default:
      return null;
  }
}

/// A circle as two half-turn arcs, counter-clockwise.
Loop circleLoop(double x, double y, double radius) => [
  CadPolylineVertex(x - radius, y, bulge: 1),
  CadPolylineVertex(x + radius, y, bulge: 1),
];

/// An axis-aligned rectangle, counter-clockwise from its lower-left corner.
Loop rectangleLoop(double x, double y, double width, double height) => [
  CadPolylineVertex(x, y),
  CadPolylineVertex(x + width, y),
  CadPolylineVertex(x + width, y + height),
  CadPolylineVertex(x, y + height),
];

/// [loop] without repeated points, including a last one on top of the first.
Loop cleanLoop(Loop loop) {
  bool same(CadPolylineVertex a, CadPolylineVertex b) =>
      (a.x - b.x).abs() < 1e-9 && (a.y - b.y).abs() < 1e-9;
  final out = <CadPolylineVertex>[];
  for (final v in loop) {
    // The later of two equal points has the bulge of the segment that goes
    // somewhere.
    if (out.isNotEmpty && same(out.last, v)) out.removeLast();
    out.add(
      v is SplineVertex ? v : CadPolylineVertex(v.x, v.y, bulge: v.bulge),
    );
  }
  if (out.length > 1 && same(out.first, out.last)) out.removeLast();
  return out;
}

/// [loop] traversed the other way.
Loop reverseLoop(Loop loop) => [
  for (var i = loop.length - 1; i >= 0; i--)
    switch (loop[(i - 1 + loop.length) % loop.length]) {
      SplineVertex(:final curve) => SplineVertex(curve.reversed),
      CadPolylineVertex(:final bulge) => CadPolylineVertex(
        loop[i].x,
        loop[i].y,
        bulge: -bulge,
      ),
    },
];

/// The outline [loop] with left and right swapped. It starts at the same
/// corner and goes round the same way as before.
Loop mirrorLoop(Loop loop) {
  final back = reverseLoop(
    mapLoop(loop, (p) => CadVec3(0 - p.x, p.y), flip: true),
  );
  return back.isEmpty ? back : [back.last, ...back..removeLast()];
}

/// Signed area, arcs and curves included: positive when counter-clockwise.
double loopArea(Loop loop) {
  var area = 0.0;
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    if (a is SplineVertex) {
      area += a.curve.sum((p, v) => p.x * v.y - p.y * v.x) / 2;
      continue;
    }
    area += (a.x * b.y - b.x * a.y) / 2;
    if (a.bulge != 0) {
      final sweep = 4 * math.atan(a.bulge);
      final chord = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
      final radius = chord / (2 * math.sin(sweep / 2));
      area += radius * radius / 2 * (sweep - math.sin(sweep));
    }
  }
  return area;
}

/// The first moments of [loop]'s area about the Y and X axes, arcs
/// included: its centre times [loopArea].
(double, double) loopMoments(Loop loop) {
  var mx = 0.0, my = 0.0;
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    if (a is SplineVertex) {
      mx += a.curve.sum((p, v) => p.x * (p.x * v.y - p.y * v.x)) / 3;
      my += a.curve.sum((p, v) => p.y * (p.x * v.y - p.y * v.x)) / 3;
      continue;
    }
    final cross = (a.x * b.y - b.x * a.y) / 6;
    mx += (a.x + b.x) * cross;
    my += (a.y + b.y) * cross;
    if (a.bulge.abs() > 1e-9) {
      // What the arc adds beside its chord: centred on the arc's centre,
      // less chord^3 / 12 towards it.
      final sweep = 4 * math.atan(a.bulge);
      final dx = b.x - a.x, dy = b.y - a.y;
      final chord2 = dx * dx + dy * dy;
      final radius = math.sqrt(chord2) / (2 * math.sin(sweep / 2));
      final area = radius * radius / 2 * (sweep - math.sin(sweep));
      final k = (1 - a.bulge * a.bulge) / (4 * a.bulge);
      mx += area * ((a.x + b.x) / 2 - dy * k) + dy * chord2 / 12;
      my += area * ((a.y + b.y) / 2 + dx * k) - dx * chord2 / 12;
    }
  }
  return (mx, my);
}

/// [loop] as straight segments within [tolerance] of its arcs, which also
/// turn at most 10 degrees a step so that they look round. Points are
/// plain vertices; the original ones are kept exactly.
Loop flattenLoop(Loop loop, {double tolerance = 0.05}) {
  final out = <CadPolylineVertex>[];
  for (var i = 0; i < loop.length; i++) {
    final a = loop[i], b = loop[(i + 1) % loop.length];
    out.add(CadPolylineVertex(a.x, a.y));
    if (a is SplineVertex) {
      for (final t in a.curve.steps(tolerance, math.pi / 18).skip(1)) {
        final p = a.curve.at(t).$1;
        out.add(CadPolylineVertex(p.x, p.y));
      }
      continue;
    }
    if (a.bulge == 0) continue;
    final sweep = 4 * math.atan(a.bulge);
    final dx = b.x - a.x, dy = b.y - a.y;
    // Centre: from the chord's middle along its left normal.
    final k = (1 - a.bulge * a.bulge) / (4 * a.bulge);
    final cx = (a.x + b.x) / 2 - dy * k, cy = (a.y + b.y) / 2 + dx * k;
    final rx = a.x - cx, ry = a.y - cy;
    final n = arcSteps(math.sqrt(rx * rx + ry * ry), sweep, tolerance);
    for (var j = 1; j < n; j++) {
      final t = sweep * j / n;
      final c = math.cos(t), s = math.sin(t);
      out.add(CadPolylineVertex(cx + rx * c - ry * s, cy + rx * s + ry * c));
    }
  }
  return out;
}

/// [loop] as lines, arcs and splines one after another, or as a single circle when
/// that is what it is.
List<CadEntity> loopEntities(Loop loop, CadEntityProps props) {
  final out = <CadEntity>[];
  for (final (i, a) in loop.indexed) {
    final b = loop[(i + 1) % loop.length];
    final from = CadVec3(a.x, a.y), to = CadVec3(b.x, b.y);
    final d = to - from;
    if (a case SplineVertex(:final curve)) {
      out.add(
        CadSpline(
          props,
          degree: curve.degree,
          knots: curve.knots,
          controlPoints: curve.poles,
          weights: curve.weights ?? const [],
        ),
      );
      continue;
    }
    if (d.length < 1e-9) continue;
    if (a.bulge.abs() < 1e-9) {
      out.add(CadLine(props, start: from, end: to));
      continue;
    }
    // Centre: from the chord's middle along its left normal.
    final k = (1 - a.bulge * a.bulge) / (4 * a.bulge);
    final center = (from + to) * 0.5 + CadVec3(-d.y, d.x) * k;
    // Arcs go counter-clockwise.
    final (p, q) = a.bulge > 0 ? (from, to) : (to, from);
    out.add(
      CadArc(
        props,
        center: center,
        radius: (from - center).length,
        startAngle: math.atan2(p.y - center.y, p.x - center.x),
        endAngle: math.atan2(q.y - center.y, q.x - center.x),
      ),
    );
  }
  if (out.firstOrNull case CadArc(:final center, :final radius)
      when out.length > 1 &&
          out.every(
            (e) =>
                e is CadArc &&
                (e.center - center).length < 1e-6 * radius &&
                (e.radius - radius).abs() < 1e-6 * radius,
          )) {
    return [CadCircle(props, center: center, radius: radius)];
  }
  return out;
}

/// Straight steps that draw an arc of [sweep] radians within [tolerance],
/// at most 10 degrees each.
int arcSteps(double radius, double sweep, double tolerance) {
  var step = math.pi / 18;
  if (radius > tolerance) {
    step = math.min(step, 2 * math.acos(1 - tolerance / radius));
  }
  return math.max(1, (sweep.abs() / step - 1e-9).ceil());
}

/// True when ([x], [y]) is inside the straight-sided [loop].
bool loopContains(Loop loop, double x, double y) {
  var inside = false;
  for (var i = 0, j = loop.length - 1; i < loop.length; j = i++) {
    final a = loop[i], b = loop[j];
    if ((a.y > y) != (b.y > y) &&
        x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x) {
      inside = !inside;
    }
  }
  return inside;
}

/// A closed outline and the holes in it.
typedef Outline = ({Loop outline, List<Loop> holes});

/// [loops] as outlines with the holes in them, the largest first. What is
/// inside a hole is an outline again.
List<Outline> nestLoops(Iterable<Loop> loops) {
  final sorted = [...loops]
    ..sort((a, b) => loopArea(b).abs().compareTo(loopArea(a).abs()));
  final flat = [for (final l in sorted) flattenLoop(l)];
  final found = <int, Outline>{};
  final depths = <int>[];
  for (final (i, l) in sorted.indexed) {
    // The larger loops around this one: every second level is a hole in the
    // one just outside it.
    final around = [
      for (var j = 0; j < i; j++)
        if (loopContains(flat[j], l.first.x, l.first.y)) j,
    ];
    depths.add(around.length);
    if (around.length.isEven) {
      found[i] = (outline: l, holes: []);
    } else {
      found[around.firstWhere((j) => depths[j] == around.length - 1)]!.holes
          .add(l);
    }
  }
  return [...found.values];
}

/// True when the straight-sided loop [inner] reaches outside [outer].
/// Touching from the inside doesn't count.
bool loopReachesOutside(Loop inner, Loop outer) {
  bool onEdge(CadPolylineVertex v) {
    for (var i = 0; i < outer.length; i++) {
      final a = outer[i], b = outer[(i + 1) % outer.length];
      final dx = b.x - a.x, dy = b.y - a.y;
      final l = dx * dx + dy * dy;
      final t = l == 0
          ? 0.0
          : (((v.x - a.x) * dx + (v.y - a.y) * dy) / l).clamp(0.0, 1.0);
      final ex = a.x + t * dx - v.x, ey = a.y + t * dy - v.y;
      if (ex * ex + ey * ey < 1e-14) return true;
    }
    return false;
  }

  // Every corner is looked at, as a loop can leave through corners that lie
  // exactly on the edge, where no two segments cross.
  return loopsCross(inner, outer) ||
      inner.any((v) => !loopContains(outer, v.x, v.y) && !onEdge(v));
}

/// True when two segments of the straight-sided loops [a] and [b] cross.
/// With one argument, whether [a] crosses itself. Touching doesn't count.
bool loopsCross(Loop a, [Loop? b]) {
  double side(CadPolylineVertex p, CadPolylineVertex q, CadPolylineVertex r) {
    final l = math.sqrt(math.pow(q.x - p.x, 2) + math.pow(q.y - p.y, 2));
    if (l == 0) return 0;
    final d = ((q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x)) / l;
    return d.abs() < 1e-7 ? 0 : d;
  }

  final other = b ?? a;
  for (var i = 0; i < a.length; i++) {
    final p = a[i], q = a[(i + 1) % a.length];
    for (var j = b == null ? i + 1 : 0; j < other.length; j++) {
      final r = other[j], s = other[(j + 1) % other.length];
      if (math.max(p.x, q.x) < math.min(r.x, s.x) ||
          math.max(r.x, s.x) < math.min(p.x, q.x) ||
          math.max(p.y, q.y) < math.min(r.y, s.y) ||
          math.max(r.y, s.y) < math.min(p.y, q.y)) {
        continue;
      }
      if (side(p, q, r) * side(p, q, s) < 0 &&
          side(r, s, p) * side(r, s, q) < 0) {
        return true;
      }
    }
  }
  return false;
}

/// [loop] as numbers for `jsonEncode`: X, Y and, for an arc, its bulge, or
/// for a free curve what [BSpline.toJson] gives.
List<List<Object>> loopToJson(Loop loop) => [
  for (final v in loop)
    [
      v.x,
      v.y,
      if (v is SplineVertex) v.curve.toJson() else if (v.bulge != 0) v.bulge,
    ],
];

/// Reads what [loopToJson] wrote. Throws a [TypeError] or an
/// [ArgumentError] for anything else.
Loop loopFromJson(Object? json) => [
  for (final v in (json as List).cast<List<Object?>>())
    if (v.length > 2 && v[2] is Map)
      SplineVertex(BSpline.fromJson(v[2]))
    else
      CadPolylineVertex(
        (v[0] as num).toDouble(),
        (v[1] as num).toDouble(),
        bulge: v.length > 2 ? (v[2] as num).toDouble() : 0,
      ),
];
