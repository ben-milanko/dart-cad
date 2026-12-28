import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'loft_sides.dart';
import 'outline.dart';
import 'profile.dart';
import 'solid.dart';
import 'surface.dart';

/// An outline at a height above the XY plane. A single point, for the first
/// or last section, makes a tip.
typedef LoftSection = ({Loop outline, double height});

/// The solid through [sections], from the lowest to the highest, on the
/// [frame]'s XY plane, with straight lines from each to the next.
///
/// Corners are joined to the corners nearest to them once the outlines have
/// the same size and middle. Where one outline has more of them, the sides
/// of the other are divided; a circle is divided evenly. For a duct,
/// subtract the loft of its inside.
///
/// A [smooth] one runs through all of them in one sweep instead, without
/// edges at those in the middle. With [upright] it starts, or ends, straight
/// up from the first or last outline. Neither can have a tip.
Solid loft(
  List<LoftSection> sections, {
  bool smooth = false,
  (bool, bool) upright = (false, false),
  Frame3 frame = Frame3.world,
}) {
  if (sections.length < 2) {
    throw const SolidException('A loft needs two outlines or more.');
  }
  for (var i = 0; i < sections.length; i++) {
    final h = sections[i].height;
    if (!h.isFinite || i > 0 && h <= sections[i - 1].height) {
      throw const SolidException(
        'Each outline of a loft must be above the one before.',
      );
    }
  }
  final last = sections.length - 1;
  bool isTip(int i) => (i == 0 || i == last) && sections[i].outline.length == 1;
  if (last == 1 && isTip(0) && isTip(1)) {
    throw const SolidException('A loft needs an outline between its points.');
  }
  // From two outlines there is only one way straight on.
  final free = smooth && (last > 1 || upright.$1 || upright.$2);
  if (free && (isTip(0) || isTip(last))) {
    throw const SolidException('A smooth loft can\'t come to a tip.');
  }
  final loops = _matched([
    for (final (i, s) in sections.indexed)
      if (!isTip(i)) _smoothSides(checkedOutlines(s.outline, const []).single),
  ]);
  final n = loops.first.length;
  if (isTip(0)) loops.insert(0, List.filled(n, sections.first.outline.single));
  if (isTip(last)) loops.add(List.filled(n, sections.last.outline.single));

  final corners = [
    for (final (i, l) in loops.indexed)
      if (isTip(i))
        List.filled(
          n,
          SolidVertex(frame.at(l[0].x, l[0].y, sections[i].height)),
        )
      else
        [
          for (final v in l)
            SolidVertex(frame.at(v.x, v.y, sections[i].height)),
        ],
  ];
  final rings = [
    for (final (i, l) in loops.indexed)
      if (isTip(i))
        const <SolidEdge>[]
      else
        [
          for (var k = 0; k < n; k++)
            outlineEdge(
              frame,
              sections[i].height,
              l[k],
              l[(k + 1) % n],
              corners[i][k],
              corners[i][(k + 1) % n],
            ),
        ],
  ];
  final faces = <SolidFace>[];
  if (free) {
    faces.addAll(
      _freeSides(
        frame,
        loops,
        [for (final s in sections) s.height],
        upright,
        rings.first,
        rings.last,
        corners.first,
        corners.last,
      ),
    );
  }
  for (var i = 0; i < (free ? 0 : last); i++) {
    final base = Frame3(
      frame.at(0, 0, sections[i].height),
      frame.x,
      frame.y,
      frame.z,
    );
    final height = sections[i + 1].height - sections[i].height;
    final sides = [
      for (var k = 0; k < n; k++) (_side(loops[i], k), _side(loops[i + 1], k)),
    ];
    if (hasSplines(loops[i]) || hasSplines(loops[i + 1])) {
      _checkFree(loops[i], loops[i + 1]);
    } else {
      _checkBetween(sides);
    }
    final rails = [
      for (var k = 0; k < n; k++)
        SolidEdge.line(corners[i][k], corners[i + 1][k]),
    ];
    for (var k = 0; k < n; k++) {
      final (low, high) = sides[k];
      final a = loops[i][k], b = loops[i + 1][k];
      if (a is SplineVertex || b is SplineVertex) {
        if (isTip(i) || isTip(i + 1)) throw _noTip;
      }
      final (surface, reversed) = a is SplineVertex || b is SplineVertex
          ? (
              surfaceThrough(
                base,
                [
                  sideCurve(a, loops[i][(k + 1) % n]),
                  sideCurve(b, loops[i + 1][(k + 1) % n]),
                ],
                [0, height],
                smooth: false,
              ),
              false,
            )
          : _between(base, height, low, high);
      faces.add(
        SolidFace(surface, [
          [
            if (!isTip(i)) EdgeUse(rings[i][k]),
            EdgeUse(rails[(k + 1) % n]),
            if (!isTip(i + 1)) EdgeUse(rings[i + 1][k], reversed: true),
            EdgeUse(rails[k], reversed: true),
          ],
        ], reversed: reversed),
      );
    }
  }
  final solid = Solid([
    SolidLump(
      SolidShell([
        if (!isTip(0))
          SolidFace(
            PlaneSurface(
              Frame3(
                frame.at(0, 0, sections.first.height),
                frame.x,
                frame.y * -1,
                frame.z * -1,
              ),
            ),
            [
              [
                for (final e in rings.first.reversed)
                  EdgeUse(e, reversed: true),
              ],
            ],
          ),
        if (!isTip(last))
          SolidFace(
            PlaneSurface(
              Frame3(
                frame.at(0, 0, sections.last.height),
                frame.x,
                frame.y,
                frame.z,
              ),
            ),
            [
              [for (final e in rings.last) EdgeUse(e)],
            ],
          ),
        ...faces,
      ]),
    ),
  ]);
  if (solid.problems().isNotEmpty) throw _tangled;
  return solid;
}

const _tangled = SolidException(
  'The sides of the loft would run into each other. An outline in between '
  'may help.',
);

const _noTip = SolidException(
  'A loft can only come to a tip from straight sides, or from arcs whose '
  'centre it is above.',
);

/// The sides that run smoothly through all of [loops], from the edges [low]
/// between the corners [from] up to the edges [high] between [to].
List<SolidFace> _freeSides(
  Frame3 frame,
  List<Loop> loops,
  List<double> heights,
  (bool, bool) upright,
  List<SolidEdge> low,
  List<SolidEdge> high,
  List<SolidVertex> from,
  List<SolidVertex> to,
) {
  final n = low.length;
  final surfaces = [
    for (var k = 0; k < n; k++)
      surfaceThrough(
        frame,
        [for (final l in loops) sideCurve(l[k], l[(k + 1) % n])],
        heights,
        upright: upright,
      ),
  ];
  // Levels on the way may not cross themselves.
  for (var i = 0; i + 1 < heights.length; i++) {
    for (var j = 0; j < 12; j++) {
      final v = heights[i] + (heights[i + 1] - heights[i]) * j / 12;
      _checkLevel([
        for (final s in surfaces)
          for (var t = 0.0; t < 1; t += s.degreeU == 1 ? 1 : 0.0625)
            if (frame.local(s.at(t, v).p) case final p) CadVec3(p.x, p.y),
      ]);
    }
  }
  final rails = [
    for (final (k, s) in surfaces.indexed)
      () {
        final c = BSpline(
          s.degreeV,
          s.knotsV,
          s.poles.first,
        ).between(from[k].point, to[k].point);
        return c.isStraight(1e-12 * c.length)
            ? SolidEdge.line(from[k], to[k])
            : SolidEdge(SplineCurve(c), c.from, c.to, from[k], to[k]);
      }(),
  ];
  return [
    for (final (k, s) in surfaces.indexed)
      SolidFace(_flat(s) ?? s, [
        [
          EdgeUse(low[k]),
          EdgeUse(rails[(k + 1) % n]),
          EdgeUse(high[k], reversed: true),
          EdgeUse(rails[k], reversed: true),
        ],
      ]),
  ];
}

/// The plane that [s] is in, if it is flat.
PlaneSurface? _flat(SplineSurface s) {
  if (s.degreeU > 1) return null;
  final [a, b] = s.poles;
  final d = b.first - a.first, e = b.last - a.last;
  final x = (d.length > e.length ? d : e).normalized();
  final z = x.cross(a.last - a.first).normalized();
  final size = (b.last - a.first).length + d.length;
  if ([...a, ...b].any((p) => (p - a.first).dot(z).abs() > 1e-10 * size)) {
    return null;
  }
  return PlaneSurface(Frame3(a.first, x, z.cross(x), z));
}

/// Throws when [level], a section on the way, folds back or crosses itself.
void _checkLevel(List<CadVec3> level) {
  final outline = [for (final p in level) CadPolylineVertex(p.x, p.y)];
  if (loopsCross(outline) || loopArea(outline) <= 0) throw _tangled;
}

LoftSide _side(Loop l, int k) {
  final a = l[k], b = l[(k + 1) % l.length];
  return LoftSide(CadVec3(a.x, a.y), CadVec3(b.x, b.y), a.bulge);
}

/// The surface between two sides, and whether its normal points into the
/// solid.
(Surface, bool) _between(
  Frame3 base,
  double height,
  LoftSide low,
  LoftSide high,
) {
  final d = low.b - low.a, e = high.b - high.a;
  final a = d.length, b = e.length;
  if (low.bulge == 0 &&
      high.bulge == 0 &&
      (d.x * e.y - d.y * e.x).abs() <= 1e-10 * a * b) {
    final x = (a > b ? d : e).normalized(), up = high.a - low.a;
    final z = x.cross(CadVec3(up.x, up.y, height)).normalized();
    return (
      PlaneSurface(
        Frame3(
          base.at(low.a.x, low.a.y),
          base.moveVector(x),
          base.moveVector(z.cross(x)),
          base.moveVector(z),
        ),
      ),
      false,
    );
  }
  // Two arcs about one axis, or one and a tip on its axis.
  final round = a > 0 ? low : high, other = a > 0 ? high : low;
  final arc = _arc(round);
  final far = a > 0 && b > 0 ? _arc(other) : null;
  if (arc != null) {
    final near = 1e-9 * (a + b);
    final r = a > 0 ? arc.radius : 0.0;
    final double? s;
    if (far == null) {
      s = math.min(a, b) == 0 && (other.a - arc.center).length <= near
          ? arc.radius - r
          : null;
    } else {
      s =
          (far.center - arc.center).length <= near &&
              (far.sweep - arc.sweep).abs() <= 1e-9 &&
              (far.direction(0) - arc.direction(0)).length <= 1e-9
          ? far.radius
          : null;
    }
    if (s != null) {
      final f = frameAt(
        base.at(arc.center.x, arc.center.y),
        base.z,
        base.moveVector(arc.direction(0.5)),
      );
      final inward = round.bulge < 0;
      if ((r - s).abs() <= near) return (CylinderSurface(f, r), inward);
      if (r > 0) {
        return (ConeSurface(f, r, math.atan((s - r) / height)), inward);
      }
      // Measured from the wide end, as the tip has no size to go by.
      return (
        ConeSurface(
          Frame3(f.at(0, 0, height), f.x, f.y, f.z),
          s,
          math.atan(s / height),
        ),
        inward,
      );
    }
  }
  if (a == 0 || b == 0) {
    throw _noTip;
  }
  return (LoftSurface(base, height, low, high), false);
}

OutlineArc? _arc(LoftSide s) => s.bulge == 0
    ? null
    : OutlineArc(
        CadPolylineVertex(s.a.x, s.a.y, bulge: s.bulge),
        CadPolylineVertex(s.b.x, s.b.y),
      );

/// Throws when sections on the way from one outline to the next fold over
/// or cross themselves.
void _checkBetween(List<(LoftSide, LoftSide)> sides) {
  const levels = 16, steps = 8;
  for (var i = 1; i < levels; i++) {
    final t = i / levels;
    final outline = <CadPolylineVertex>[];
    for (final (low, high) in sides) {
      final chord = (low.b - low.a) * (1 - t) + (high.b - high.a) * t;
      final straight = low.bulge == 0 && high.bulge == 0;
      // Half circles only occur in cones and cylinders.
      if (low.bulge.abs() > 0.9 || high.bulge.abs() > 0.9) return;
      for (var k = 0; k < (straight ? 1 : steps); k++) {
        final (p, v, _) = low.at(k / steps);
        final (q, w, _) = high.at(k / steps);
        final m = p + (q - p) * t;
        final d = v + (w - v) * t;
        if (d.dot(chord) <= 0.05 * d.length * chord.length) throw _tangled;
        outline.add(CadPolylineVertex(m.x, m.y));
      }
    }
    if (loopsCross(outline) || loopArea(outline) <= 0) throw _tangled;
  }
}

/// As [_checkBetween] for outlines with free curves in them.
void _checkFree(Loop low, Loop high) {
  final n = low.length;
  final sides = [
    for (var k = 0; k < n; k++)
      (
        sideCurve(low[k], low[(k + 1) % n]),
        sideCurve(high[k], high[(k + 1) % n]),
      ),
  ];
  CadVec3 at(BSpline c, double t) => c.at(c.from + (c.to - c.from) * t).$1;
  for (var i = 1; i < 16; i++) {
    _checkLevel([
      for (final (a, b) in sides)
        for (var t = 0.0; t < 1; t += 0.0625)
          at(a, t) + (at(b, t) - at(a, t)) * (i / 16),
    ]);
  }
}

/// [loops] with as many corners each, the ones that belong together at the
/// same index.
List<Loop> _matched(List<Loop> loops) {
  final circles = [for (final l in loops) _circle(l)];
  final first = circles.indexWhere((c) => c == null);
  if (first < 0) {
    final c = circles.first!.$1;
    final coaxial = circles.every(
      (o) => (o!.$1 - c).length <= 1e-9 * circles.first!.$2,
    );
    return [for (final o in circles) _cut(o!, coaxial ? 2 : 4, 0)];
  }
  final out = List<Loop?>.filled(loops.length, null);
  out[first] = _thirds(loops[first]);

  /// Divides side [k] of everything so far at [fractions].
  void divide(List<List<double>> fractions) {
    for (var i = 0; i < out.length; i++) {
      if (out[i] != null) out[i] = _divided(out[i]!, fractions);
    }
  }

  if (out[first]!.length < 3) {
    divide(List.filled(out[first]!.length, const [0.5]));
  }
  for (final (i, from) in [
    for (var i = first + 1; i < loops.length; i++) (i, i - 1),
    for (var i = first - 1; i >= 0; i--) (i, i + 1),
  ]) {
    if (circles[i] case final c?) {
      out[i] = _cut(c, out[from]!.length, _heading(out[from]!));
      continue;
    }
    final next = _thirds(loops[i]), here = out[from]!;
    if (next.length >= here.length) {
      final to = _pairs(here, next);
      divide(_gaps(next, to));
      out[i] = _from(next, to.first);
    } else {
      final to = _pairs(next, here);
      final more = _divided(next, _gaps(here, to));
      out[i] = _from(more, (here.length - to.first) % here.length);
    }
  }
  return [for (final l in out) l!];
}

/// Centre and radius when [l] is a full circle.
(CadVec3, double)? _circle(Loop l) {
  OutlineArc? first;
  for (var i = 0; i < l.length; i++) {
    if (l[i].bulge <= 0) return null;
    final arc = OutlineArc(l[i], l[(i + 1) % l.length]);
    first ??= arc;
    if ((arc.center - first.center).length > 1e-9 * first.radius ||
        (arc.radius - first.radius).abs() > 1e-9 * first.radius) {
      return null;
    }
  }
  return (first!.center, first.radius);
}

/// A circle as [n] equal arcs, the first starting at the angle [start].
Loop _cut((CadVec3, double) circle, int n, double start) {
  final (c, r) = circle;
  return [
    for (var i = 0; i < n; i++)
      CadPolylineVertex(
        c.x + r * math.cos(start + 2 * math.pi * i / n),
        c.y + r * math.sin(start + 2 * math.pi * i / n),
        bulge: math.tan(math.pi / 2 / n),
      ),
  ];
}

/// The angle to start a circle at so that its even parts are closest to the
/// corners of [l].
double _heading(Loop l) {
  var x = 0.0, y = 0.0;
  for (final (i, p) in _placed(l).indexed) {
    final t = math.atan2(p.y, p.x) - 2 * math.pi * i / l.length;
    x += math.cos(t) * p.length;
    y += math.sin(t) * p.length;
  }
  return math.atan2(y, x);
}

/// [l] with its free curves cut where one stretch meets the next only in
/// direction, not in pace. Between two outlines there would be an edge there.
Loop _smoothSides(Loop l) => _divided(l, [
  for (final v in l)
    if (v is SplineVertex)
      [
        for (final t in v.curve.stops.skip(1).take(v.curve.stops.length - 2))
          if (!v.curve.isEven(t))
            (t - v.curve.from) / (v.curve.to - v.curve.from),
      ]
    else
      const [],
]);

/// [l] with arcs over a third of a turn cut in two.
Loop _thirds(Loop l) => _divided(l, [
  for (final v in l)
    if (4 * math.atan(v.bulge.abs()) > 2 * math.pi / 3 + 1e-9)
      const [0.5]
    else
      const [],
]);

/// [l] with new corners on each side, at [fractions] of its length.
Loop _divided(Loop l, List<List<double>> fractions) => [
  for (var i = 0; i < l.length; i++)
    ...() {
      final a = l[i], b = l[(i + 1) % l.length];
      final stops = [0.0, ...fractions[i], 1.0];
      if (a is SplineVertex) {
        final c = a.curve;
        double at(double f) => f == 1 ? c.to : c.from + (c.to - c.from) * f;
        return [
          for (var k = 0; k + 1 < stops.length; k++)
            SplineVertex(c.part(at(stops[k]), at(stops[k + 1]))),
        ];
      }
      final arc = a.bulge == 0 ? null : OutlineArc(a, b);
      return [
        for (var k = 0; k + 1 < stops.length; k++)
          () {
            final f = stops[k];
            final p = switch (arc) {
              _ when k == 0 => CadVec3(a.x, a.y),
              null => CadVec3(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f),
              final c => c.center + c.direction(f) * c.radius,
            };
            return CadPolylineVertex(
              p.x,
              p.y,
              bulge: arc == null
                  ? 0
                  : math.tan(arc.sweep * (stops[k + 1] - f) / 4),
            );
          }(),
      ];
    }(),
];

Loop _from(Loop l, int start) => [
  for (var i = 0; i < l.length; i++) l[(i + start) % l.length],
];

/// The corners of [l] about its middle, as if it had an area of 1.
List<CadVec3> _placed(Loop l) {
  final area = loopArea(l);
  final (mx, my) = loopMoments(l);
  final k = 1 / math.sqrt(area);
  return [
    for (final v in l) CadVec3((v.x - mx / area) * k, (v.y - my / area) * k),
  ];
}

/// For each corner of [few], in order, the corner of [many] it belongs to.
List<int> _pairs(Loop few, Loop many) {
  final p = _placed(few), q = _placed(many);
  final n = p.length, m = q.length;
  double cost(int i, int j) {
    final d = q[j % m] - p[i];
    return d.dot(d);
  }

  var least = double.infinity;
  var best = const <int>[];
  for (var s = 0; s < m; s++) {
    // The first corner goes to s, and the others follow within one round.
    // costs[i][j] is the least for corners up to i with i at s + j.
    final costs = [List.filled(m, double.infinity)..[0] = cost(0, s)];
    final came = [List.filled(m, 0)];
    for (var i = 1; i < n; i++) {
      final row = List.filled(m, double.infinity), back = List.filled(m, 0);
      var low = double.infinity, at = 0;
      for (var j = i; j <= m - n + i; j++) {
        if (costs[i - 1][j - 1] < low) {
          low = costs[i - 1][j - 1];
          at = j - 1;
        }
        row[j] = low + cost(i, s + j);
        back[j] = at;
      }
      costs.add(row);
      came.add(back);
    }
    var end = n - 1;
    for (var j = n - 1; j < m; j++) {
      if (costs[n - 1][j] < costs[n - 1][end]) end = j;
    }
    if (costs[n - 1][end] < least - 1e-9) {
      least = costs[n - 1][end];
      final path = [end];
      for (var i = n - 1; i > 0; i--) {
        path.add(came[i][path.last]);
      }
      best = [for (final j in path.reversed) (s + j) % m];
    }
  }
  return best;
}

/// Where the corners of [many] that [to] leaves out lie between the ones it
/// names, as fractions of the way.
List<List<double>> _gaps(Loop many, List<int> to) {
  final m = many.length;
  double length(int i) {
    final a = many[i % m], b = many[(i + 1) % m];
    if (a is SplineVertex) return a.curve.length;
    if (a.bulge == 0) return CadVec3(b.x - a.x, b.y - a.y).length;
    final arc = OutlineArc(a, b);
    return arc.radius * arc.sweep.abs();
  }

  return [
    for (var k = 0; k < to.length; k++)
      () {
        final from = to[k];
        var steps = (to[(k + 1) % to.length] - from) % m;
        if (steps == 0) steps = m;
        var sum = 0.0;
        final stops = [for (var i = 0; i < steps; i++) sum += length(from + i)];
        return [for (final s in stops.take(steps - 1)) s / sum];
      }(),
  ];
}
