import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'boolean.dart';
import 'curve.dart';
import 'frame.dart';
import 'outline.dart';
import 'plane_motion.dart';
import 'profile.dart';
import 'solid.dart';
import 'solid_tidy.dart';
import 'surface.dart';

/// One stretch of the path of a sweep: a straight line, an arc of a circle, a
/// free curve or a helix, between two of the curve's parameters.
typedef PathPiece = ({Curve3 curve, double from, double to});

/// The path straight from point to point.
List<PathPiece> linePath(List<CadVec3> points, {bool closed = false}) => [
  for (var i = 0; i + (closed ? 0 : 1) < points.length; i++)
    if (points[(i + 1) % points.length] - points[i] case final d
        when d.length > 1e-9)
      (curve: LineCurve(points[i], d.normalized()), from: 0, to: d.length),
];

/// The path along [outline] in the [frame]'s XY plane. Unless it is
/// [closed], it ends at the last point.
List<PathPiece> outlinePath(
  Loop outline, {
  bool closed = false,
  Frame3 frame = Frame3.world,
}) {
  final out = <PathPiece>[];
  for (var i = 0; i + (closed ? 0 : 1) < outline.length; i++) {
    final a = outline[i], b = outline[(i + 1) % outline.length];
    if (a is SplineVertex) {
      out.addAll(splinePath(a.curve.map((p) => frame.at(p.x, p.y))));
      continue;
    }
    if (a.bulge == 0) {
      out.addAll(linePath([frame.at(a.x, a.y), frame.at(b.x, b.y)]));
      continue;
    }
    final arc = OutlineArc(a, b), d = arc.direction(0);
    out.add((
      curve: EllipseCurve.circle(
        frame.at(arc.center.x, arc.center.y),
        frame.moveVector(d),
        frame.moveVector(CadVec3(-d.y, d.x) * arc.sweep.sign),
        arc.radius,
      ),
      from: 0,
      to: arc.sweep.abs(),
    ));
  }
  return out;
}

/// The path along [spline], which can go anywhere in space.
List<PathPiece> splinePath(BSpline spline) => [
  (curve: SplineCurve(spline), from: spline.from, to: spline.to),
];

/// The path along the whole of [helix].
List<PathPiece> helixPath(HelixCurve helix) => [
  (curve: helix, from: helix.spline.from, to: helix.spline.to),
];

/// The plane an outline is swept in at the start of [path]: its origin is
/// on the path, Z runs along it, and X is as near [side] as it can be.
Frame3 sweepFrame(List<PathPiece> path, [CadVec3? side]) {
  if (path.isEmpty) {
    throw const SolidException('A sweep needs a path.');
  }
  final p = path.first;
  return frameAt(p.curve.at(p.from), p.curve.derivative(p.from), side);
}

/// The solid swept by taking [outer], less its [holes], along [path].
///
/// Outlines are drawn in the plane of [sweepFrame], with the path through
/// the origin, and stay square to the path without twisting about it. Along a
/// helix they turn with it, so that they always look the same from its axis.
/// Straight pieces can meet at an angle, where the sides are mitred; arcs and
/// free curves have to run on smoothly. A path that ends where it begins gives a solid
/// without ends.
///
/// Throws a [SolidException] when the outline is too wide for a bend, or the
/// result would run into itself.
Solid sweep(
  Loop outer,
  List<PathPiece> path, {
  List<Loop> holes = const [],
  CadVec3? side,
}) {
  final whole = sweepInPieces(outer, path, holes: holes, side: side);
  final result = tidySolid(whole, 1e-7 * whole.bounds.diagonal);
  if (result.problems().isNotEmpty) throw _itself;
  return result;
}

const _wide = SolidException('The outline is too wide for a bend in the path.');

const _itself = SolidException('The sweep would run into itself.');

/// The volume of what [sweep] makes, without making it: how far each bit of
/// the outline travels, which its middle tells for all of them.
double sweepVolume(
  Loop outer,
  List<PathPiece> path, {
  List<Loop> holes = const [],
  CadVec3? side,
}) {
  final s = _Sweeping(outer, path, holes, side);
  var area = 0.0, mx = 0.0, my = 0.0;
  // Holes run the other way round.
  for (final l in s.loops) {
    final (x, y) = loopMoments(l);
    area += loopArea(l);
    mx += x;
    my += y;
  }
  return [
    for (final (i, p) in s.pieces.indexed)
      p.volume((area, mx, my), s.cuts[i], s.cuts[(i + 1) % s.cuts.length]),
  ].reduce((a, b) => a + b);
}

/// As [sweep], with a face of its own for each side of the outline along
/// each piece of the path.
Solid sweepInPieces(
  Loop outer,
  List<PathPiece> path, {
  List<Loop> holes = const [],
  CadVec3? side,
}) {
  final _Sweeping(:loops, :pieces, :closed, :cuts, :extent, :near) = _Sweeping(
    outer,
    path,
    holes,
    side,
  );
  final reach = [
    for (final v in flattenLoop(loops.first, tolerance: 1e-3 * extent))
      CadVec3(v.x, v.y).length,
  ].reduce(math.max);
  final sides = [
    for (final (i, p) in pieces.indexed)
      p.sides(loops, cuts[i], cuts[(i + 1) % cuts.length]),
  ];
  final bodies = [
    for (final (i, s) in sides.indexed)
      Solid([
        SolidLump(
          SolidShell([
            cuts[i].cap(facingBack: true),
            cuts[(i + 1) % cuts.length].cap(facingBack: false),
            ...s,
          ]),
        ),
      ]),
  ];
  // Pieces next to each other are on either side of the cut between them. All
  // turns of an even helix are alike, so that looking at the first will do.
  final alike = path.length == 1 && _isEven(path.single.curve);
  for (var i = 0; i < (alike ? 1 : bodies.length); i++) {
    for (var j = i + 2; j < bodies.length; j++) {
      if (closed && i == 0 && j == bodies.length - 1) continue;
      if (!bodies[i].bounds.touches(bodies[j].bounds, -near)) continue;
      if (_apart(pieces[i], pieces[j], 2.01 * reach)) continue;
      if (!intersectSolids(bodies[i], bodies[j]).isEmpty) throw _itself;
    }
  }
  if (closed) return assembleSolid([for (final s in sides) ...s]);
  return Solid([
    SolidLump(
      SolidShell([
        cuts.first.cap(facingBack: true),
        cuts.last.cap(facingBack: false),
        for (final s in sides) ...s,
      ]),
    ),
  ]);
}

/// An outline and a path that fit together, before any faces are made.
class _Sweeping {
  _Sweeping._(
    this.loops,
    this.pieces,
    this.cuts, {
    required this.closed,
    required this.extent,
    required this.near,
  });

  factory _Sweeping(
    Loop outer,
    List<PathPiece> path,
    List<Loop> holes,
    CadVec3? side,
  ) {
    final loops = checkedOutlines(outer, holes);
    final first = sweepFrame(path, side);
    final pieces = <_Piece>[];
    for (final p in path) {
      final turn = p.to - p.from;
      if (!(turn > 0) || !turn.isFinite) {
        throw const SolidException('A piece of the path has no length.');
      }
      switch (p.curve) {
        case LineCurve():
          pieces.add(_Piece(p));
        case EllipseCurve(isCircle: true):
          if (turn > 2 * math.pi + 1e-9) {
            throw const SolidException('An arc of the path goes round twice.');
          }
          final n = turn > math.pi + 1e-9 ? 2 : 1;
          for (var i = 0; i < n; i++) {
            pieces.add(
              _Piece((
                curve: p.curve,
                from: p.from + turn * i / n,
                to: p.from + turn * (i + 1) / n,
              )),
            );
          }
        case SplineCurve(:final spline):
          for (final c in bendsOf(spline.part(p.from, p.to))) {
            pieces.add(
              _FreePiece((
                curve: switch (p.curve) {
                  HelixCurve(:final axis) => HelixCurve(c, axis),
                  _ => SplineCurve(c),
                },
                from: c.from,
                to: c.to,
              )),
            );
          }
        case EllipseCurve() || CrossingCurve():
          throw const SolidException(
            'A path can only have straight lines, arcs of circles, free curves '
            'and helixes.',
          );
      }
    }
    var extent = 0.0;
    for (final p in pieces) {
      extent = math.max(extent, (p.end - first.origin).length);
      extent = math.max(extent, (p.start - first.origin).length);
    }
    for (final v in loops.first) {
      extent = math.max(extent, CadVec3(v.x, v.y).length);
    }
    final near = 1e-7 * extent;
    for (var i = 0; i + 1 < pieces.length; i++) {
      if ((pieces[i].end - pieces[i + 1].start).length > near) {
        throw const SolidException('The path has a gap.');
      }
    }
    final closed = (pieces.last.end - first.origin).length <= near;

    // The outline's plane at the start and end of every piece.
    var f = first;
    for (final (i, p) in pieces.indexed) {
      if (i > 0) f = _turned(f, pieces[i - 1].endDirection, p.startDirection);
      p.first = Frame3(p.start, f.x, f.y, p.startDirection);
      f = p.last = p.carry(p.first);
    }
    if (closed) {
      final back = _turned(
        f,
        pieces.last.endDirection,
        pieces.first.startDirection,
      );
      if ((back.x - first.x).length > 1e-6) {
        throw const SolidException(
          'The path comes back to its start with the outline turned.',
        );
      }
    }

    // The cuts across the path: square at the ends and where it runs on
    // smoothly, and halfway where it bends.
    _Cut cut(int i) {
      final before = i > 0
          ? pieces[i - 1]
          : closed
          ? pieces.last
          : null;
      final after = i < pieces.length
          ? pieces[i]
          : closed
          ? pieces.first
          : null;
      if (before == null) return _Cut(loops, after!.first, null);
      if (after == null) return _Cut(loops, before.last, null);
      final d = before.endDirection, e = after.startDirection;
      if ((d - e).length < 1e-6) return _Cut(loops, after.first, null);
      if (before.curved || after.curved) {
        throw const SolidException(
          'A curve in the path has to run on smoothly from what is next to it.',
        );
      }
      if ((d + e).length < 1e-3) {
        throw const SolidException('The path turns back on itself.');
      }
      return _Cut(loops, before.last, (d + e).normalized());
    }

    final cuts = [
      for (var i = 0; i < pieces.length; i++) cut(i),
      if (!closed) cut(pieces.length),
    ];
    return _Sweeping._(
      loops,
      pieces,
      cuts,
      closed: closed,
      extent: extent,
      near: near,
    );
  }

  /// The outline and its holes.
  final List<Loop> loops;

  final List<_Piece> pieces;

  /// Before each piece, and after the last one unless it is [closed].
  final List<_Cut> cuts;

  final bool closed;

  /// How far it reaches from the start, and what counts as nothing there.
  final double extent, near;
}

/// Whether [c] is a helix that is as wide at the top as at the bottom.
bool _isEven(Curve3 c) {
  if (c is! HelixCurve) return false;
  double wide(CadVec3 p) {
    final l = c.axis.local(p);
    return CadVec3(l.x, l.y).length;
  }

  final a = wide(c.spline.start), b = wide(c.spline.end);
  return (a - b).abs() < 1e-9 * a;
}

/// Whether all of [a] is certainly more than [far] away from all of [b].
bool _apart(_Piece a, _Piece b, double far) {
  // Half the longest step is as far as any point can be from these.
  final slack = (a.step + b.step) / 2;
  return a.points.every(
    (p) => b.points.every((q) => (p - q).length > far + slack),
  );
}

/// [f] turned the short way that takes the direction [d] to [e].
Frame3 _turned(Frame3 f, CadVec3 d, CadVec3 e) {
  final axis = d.cross(e), s = axis.length, c = d.dot(e);
  if (s < 1e-12) return f;
  final k = axis * (1 / s);
  CadVec3 turn(CadVec3 v) => v * c + k.cross(v) * s + k * (k.dot(v) * (1 - c));
  return Frame3(f.origin, turn(f.x), turn(f.y), e);
}

/// The outline where the path is cut across.
class _Cut {
  /// Square to [frame]'s Z axis, or with [normal] at a slant.
  _Cut(List<Loop> loops, this.frame, this.normal) {
    for (final loop in loops) {
      final v = [for (final p in loop) SolidVertex(place(p.x, p.y))];
      corners.add(v);
      edges.add([
        for (var i = 0; i < loop.length; i++)
          _edge(
            loop[i],
            loop[(i + 1) % loop.length],
            v[i],
            v[(i + 1) % v.length],
          ),
      ]);
    }
  }

  final Frame3 frame;
  final CadVec3? normal;

  final corners = <List<SolidVertex>>[];
  final edges = <List<SolidEdge>>[];

  /// How far along the path the point at [x], [y] is moved by the slant.
  double lead(double x, double y) {
    final n = normal;
    if (n == null) return 0;
    return -(frame.x * x + frame.y * y).dot(n) / frame.z.dot(n);
  }

  CadVec3 place(double x, double y) => frame.at(x, y, lead(x, y));

  SolidEdge _edge(
    CadPolylineVertex a,
    CadPolylineVertex b,
    SolidVertex from,
    SolidVertex to,
  ) {
    if (a is SplineVertex) {
      return splineEdge(a.curve, (p) => place(p.x, p.y), from, to);
    }
    if (a.bulge == 0) return SolidEdge.line(from, to);
    final arc = OutlineArc(a, b), c = arc.center, r = arc.radius;
    final d = arc.direction(0), sign = arc.sweep.sign;
    final n = normal;
    if (n == null) {
      return SolidEdge(
        EllipseCurve.circle(
          frame.at(c.x, c.y),
          frame.moveVector(d),
          frame.moveVector(CadVec3(-d.y, d.x) * sign),
          r,
        ),
        0,
        arc.sweep.abs(),
        from,
        to,
      );
    }
    // A slanted cut stretches the circle in the direction of the slant.
    final cos = frame.z.dot(n);
    final up = (n - frame.z * cos).normalized();
    final level = frame.z.cross(up);
    final e = frame.moveVector(d);
    final t = math.atan2(e.dot(level), e.dot(up)) * sign;
    return SolidEdge(
      EllipseCurve(
        place(c.x, c.y),
        (up - frame.z * (up.dot(n) / cos)).normalized(),
        level * sign,
        r / cos,
        r,
      ),
      t,
      t + arc.sweep.abs(),
      from,
      to,
    );
  }

  SolidFace cap({required bool facingBack}) {
    final z = normal ?? frame.z;
    return SolidFace(
      PlaneSurface(frameAt(frame.origin, facingBack ? z * -1 : z, frame.x)),
      [
        for (final l in edges)
          if (facingBack)
            [for (final e in l.reversed) EdgeUse(e, reversed: true)]
          else
            [for (final e in l) EdgeUse(e)],
      ],
    );
  }
}

/// A straight piece of the path, or an arc of at most half a turn.
class _Piece {
  _Piece(this.path);

  final PathPiece path;

  Curve3 get curve => path.curve;

  bool get curved => axis != null;

  /// Points along it, and the longest way from one to the next.
  late final List<CadVec3> points = [
    for (var i = 0; i <= 64; i++)
      curve.at(path.from + (path.to - path.from) * i / 64),
  ];
  late final double step = [
    for (var i = 1; i < points.length; i++)
      // Up to a quarter of a turn from end to end hardly adds to it.
      1.1 * (points[i] - points[i - 1]).length,
  ].reduce(math.max);

  late final CadVec3 start = curve.at(path.from), end = curve.at(path.to);
  late final CadVec3 startDirection = curve.derivative(path.from).normalized();
  late final CadVec3 endDirection = curve.derivative(path.to).normalized();

  /// The axis an arc turns about.
  late final CadVec3? axis = switch (curve) {
    EllipseCurve(:final x, :final y) => x.cross(y),
    _ => null,
  };

  /// The outline's plane at both ends.
  late final Frame3 first, last;

  /// [f] taken from the start to the end.
  Frame3 carry(Frame3 f) {
    final k = axis;
    if (k == null) return Frame3(end, f.x, f.y, f.z);
    final a = path.to - path.from, c = math.cos(a), s = math.sin(a);
    CadVec3 turn(CadVec3 v) =>
        v * c + k.cross(v) * s + k * (k.dot(v) * (1 - c));
    return Frame3(end, turn(f.x), turn(f.y), endDirection);
  }

  List<SolidFace> sides(List<Loop> loops, _Cut from, _Cut to) {
    final k = axis;
    final out = <SolidFace>[];
    if (k == null) {
      final length = (end - start).length;
      for (final v in flattenLoop(loops.first, tolerance: double.infinity)) {
        final a = _lead(from, v), b = _lead(to, v);
        if (length + b - a <= 1e-6 * length) throw _wide;
      }
    }
    final c = k == null ? null : (curve as EllipseCurve).center;
    final radius = c == null ? 0.0 : (start - c).length;
    CadVec3 away(double t) {
      final e = curve as EllipseCurve;
      return e.x * math.cos(t) + e.y * math.sin(t);
    }

    final near = 1e-7 * radius;
    for (final (l, loop) in loops.indexed) {
      final n = loop.length;
      // Outlines of an arc by distance from the axis and height along it.
      final Loop turned;
      if (k == null) {
        turned = const [];
      } else {
        final r = away(path.from);
        for (final v in flattenLoop(loop, tolerance: double.infinity)) {
          if (radius + (first.at(v.x, v.y) - start).dot(r) <= near) throw _wide;
        }
        turned = mapLoop(loop, (v) {
          final p = first.at(v.x, v.y) - c!;
          return CadVec3(p.dot(r), p.dot(k));
        });
      }
      final low = from.corners[l], high = to.corners[l];
      final rails = [
        for (var i = 0; i < n; i++)
          k == null
              ? SolidEdge.line(low[i], high[i])
              : SolidEdge(
                  EllipseCurve.circle(
                    c! + k * turned[i].y,
                    away(path.from),
                    k.cross(away(path.from)),
                    turned[i].x,
                  ),
                  0,
                  path.to - path.from,
                  low[i],
                  high[i],
                ),
      ];
      for (var i = 0; i < n; i++) {
        final j = (i + 1) % n;
        final (surface, reversed) = k == null
            ? _straight(loop[i], loop[j])
            : turnedSurface(
                Frame3(c!, away(path.from), k.cross(away(path.from)), k),
                away((path.from + path.to) / 2),
                // Seen from the axis the outline runs the other way round.
                switch (turned[i]) {
                  SplineVertex(:final curve) => SplineVertex(curve.reversed),
                  _ => CadPolylineVertex(
                    turned[j].x,
                    turned[j].y,
                    bulge: loop[i].bulge,
                  ),
                },
                turned[i],
              );
        out.add(
          SolidFace(surface, [
            [
              EdgeUse(from.edges[l][i]),
              EdgeUse(rails[j]),
              EdgeUse(to.edges[l][i], reversed: true),
              EdgeUse(rails[i], reversed: true),
            ],
          ], reversed: reversed),
        );
      }
    }
    return out;
  }

  /// The volume of an outline, given by its area and first moments, between
  /// two cuts.
  double volume((double, double, double) outline, _Cut from, _Cut to) {
    final (area, mx, my) = outline;
    final k = axis;
    if (k == null) {
      final middle = CadPolylineVertex(mx / area, my / area);
      return area *
          ((end - start).length + _lead(to, middle) - _lead(from, middle));
    }
    final out = start - (curve as EllipseCurve).center;
    return (path.to - path.from) *
        (area * out.length +
            (first.x * mx + first.y * my).dot(out.normalized()));
  }

  /// How far a cut's slant moves an outline point along this piece.
  double _lead(_Cut cut, CadPolylineVertex v) {
    final n = cut.normal;
    if (n == null) return 0;
    final p = first.x * v.x + first.y * v.y;
    return -p.dot(n) / startDirection.dot(n);
  }

  (Surface, bool) _straight(CadPolylineVertex a, CadPolylineVertex b) {
    final z = startDirection;
    if (a is SplineVertex) {
      return (
        ExtrudedSurface(Frame3(start, first.x, first.y, z), a.curve),
        false,
      );
    }
    if (a.bulge == 0) {
      final x = first.moveVector(CadVec3(b.x - a.x, b.y - a.y).normalized());
      return (
        PlaneSurface(Frame3(first.at(a.x, a.y), x, z, x.cross(z))),
        false,
      );
    }
    final arc = OutlineArc(a, b);
    return (
      CylinderSurface(
        frameAt(
          first.at(arc.center.x, arc.center.y),
          z,
          first.moveVector(arc.direction(0.5)),
        ),
        arc.radius,
      ),
      a.bulge < 0,
    );
  }
}

/// A piece of a path along a free curve, of about a quarter turn at most.
class _FreePiece extends _Piece {
  _FreePiece(super.path);

  @override
  bool get curved => true;

  BSpline get spline => (curve as SplineCurve).spline;

  /// Where the outline's plane goes.
  late final PlaneMotion motion;

  @override
  Frame3 carry(Frame3 f) {
    motion = PlaneMotion.along(spline, f, switch (curve) {
      HelixCurve(:final axis) => axis,
      _ => null,
    });
    return Frame3(end, motion.x.end, motion.y.end, endDirection);
  }

  @override
  double volume((double, double, double) outline, _Cut from, _Cut to) {
    final (area, mx, my) = outline;
    final PlaneMotion(:origin, :x, :y) = motion;
    return origin.over((t) {
      final (e, f) = (x.at(t), y.at(t));
      return e.$1
          .cross(f.$1)
          .dot(origin.at(t).$2 * area + e.$2 * mx + f.$2 * my);
    });
  }

  @override
  List<SolidFace> sides(List<Loop> loops, _Cut from, _Cut to) {
    // Everywhere forwards, so that nothing folds over inside a bend.
    final PlaneMotion(:origin, :x, :y) = motion;
    final edge = flattenLoop(loops.first, tolerance: 1e-3 * _span(loops.first));
    for (final t in origin.samples(origin.from, origin.to, least: 32)) {
      final d = spline.at(t).$2.normalized();
      final a = origin.at(t).$2.dot(d);
      final b = x.at(t).$2.dot(d), c = y.at(t).$2.dot(d);
      if (edge.any((v) => a + b * v.x + c * v.y < 0.01 * a)) throw _wide;
    }
    final out = <SolidFace>[];
    for (final (l, loop) in loops.indexed) {
      final n = loop.length;
      final low = from.corners[l], high = to.corners[l];
      final rails = [
        for (final (i, v) in loop.indexed)
          () {
            final c = BSpline(origin.degree, origin.knots, [
              for (final (j, o) in origin.poles.indexed)
                o + x.poles[j] * v.x + y.poles[j] * v.y,
            ]).between(low[i].point, high[i].point);
            return SolidEdge(SplineCurve(c), c.from, c.to, low[i], high[i]);
          }(),
      ];
      for (var i = 0; i < n; i++) {
        final side = sideCurve(loop[i], loop[(i + 1) % n]);
        out.add(
          SolidFace(SplineSurface.swept(side, origin, x, y), [
            [
              EdgeUse(from.edges[l][i]),
              EdgeUse(rails[(i + 1) % n]),
              EdgeUse(to.edges[l][i], reversed: true),
              EdgeUse(rails[i], reversed: true),
            ],
          ]),
        );
      }
    }
    return out;
  }
}

double _span(Loop l) =>
    [for (final v in l) CadVec3(v.x - l.first.x, v.y - l.first.y).length]
        .reduce(math.max);
