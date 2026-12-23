import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'solid.dart';
import 'surface.dart';

/// A line that shows in a view because a round face turns away there, though
/// no edge of the solid does.
class FaceOutline {
  const FaceOutline(this.face, this.curve, this.from, this.to, this.points);

  final SolidFace face;

  /// The exact line or circle, between [from] and [to]. Null where it is
  /// neither, as on a torus seen at a slant.
  final Curve3? curve;
  final double from, to;

  /// Points along it in order, both ends included, close enough together to
  /// be joined by straight lines. Just the ends for a line.
  final List<CadVec3> points;
}

/// Where the round faces of [solid] turn away from a viewer who looks along
/// [direction]: the lines to draw besides its edges. An edge between two
/// parts of one round face is among them when it is such a line, and with
/// [edges] so is any other edge.
List<FaceOutline> faceOutlines(
  Solid solid,
  CadVec3 direction, {
  bool edges = false,
}) {
  final d = direction.normalized();
  final out = <FaceOutline>[];
  final seams = <SolidEdge>{};
  for (final f in solid.faces) {
    if (f.surface is! PlaneSurface) {
      _FaceOutliner(f, d, edges ? null : solid.seams, seams, out).run();
    }
  }
  return out;
}

/// The round faces of some solids, for a view of their mesh to have true
/// outlines instead of the mesh's.
class RoundSides {
  const RoundSides(this.solids, {required this.tolerance});

  final List<Solid> solids;

  /// How far the mesh is from the solids at most.
  final double tolerance;

  Iterable<FaceOutline> outlines(CadVec3 direction) =>
      solids.expand((s) => faceOutlines(s, direction, edges: true));
}

class _FaceOutliner {
  _FaceOutliner(this.face, this.d, this.smooth, this.seen, this.out)
    : size = face.bounds.diagonal;

  final SolidFace face;
  final CadVec3 d;

  /// Edges that count when the face turns away along them. Null for all.
  final Set<SolidEdge>? smooth;

  /// Those already found to be outlines.
  final Set<SolidEdge> seen;
  final List<FaceOutline> out;
  final double size;

  double get near => 1e-6 * size;

  /// Edges the face turns away along.
  final along = <SolidEdge>[];

  /// Where outlines cross the edges of the face.
  final ends = <CadVec3>[];

  bool _atTip(CadVec3 p) => switch (face.surface) {
    Surface(:final tip?) => (tip - p).length <= near,
    _ => false,
  };

  double _facing(CadVec3 p) => face.surface.normal(p).dot(d);

  void run() {
    if (face.surface
        case CylinderSurface(:final frame) || ExtrudedSurface(:final frame)
        when frame.z.cross(d).length < 1e-9) {
      // Edge-on all over.
      return;
    }
    for (final e in {for (final u in face.uses) u.edge}) {
      // A cone has no normal at its tip, so stop just short of it.
      final short = 1e-6 * (e.to - e.from);
      final roots = functionRoots(
        (t) => _facing(e.curve.at(t)),
        _atTip(e.start.point) ? e.from + short : e.from,
        _atTip(e.end.point) ? e.to - short : e.to,
        // What is swept along a curve is only this close to it.
        face.surface is SplineSurface ? 1e-6 : 1e-9,
      );
      if (roots == null) {
        along.add(e);
        if ((smooth?.contains(e) ?? true) && seen.add(e)) {
          _add(e.curve, e.from, e.to);
        }
        continue;
      }
      for (final r in roots) {
        final p = e.curve.at(r.at);
        if (ends.every((q) => (q - p).length > near)) ends.add(p);
      }
    }
    for (final u in face.uses) {
      if (_atTip(u.start.point)) ends.add(u.start.point);
    }
    final exact = _exact(face.surface);
    if (exact == null) {
      _trace();
    } else {
      exact.forEach(_trim);
    }
  }

  /// All the outlines of [s] when they are lines and circles.
  List<Curve3>? _exact(Surface s) {
    final f = s.frame;
    final up = f.z.dot(d);
    final x = f.x.dot(d), y = f.y.dot(d), side = math.sqrt(x * x + y * y);
    // The direction level with the axis that is nearest the view's, and the
    // one square to it.
    final ahead = side < 1e-9 ? f.x : f.x * (x / side) + f.y * (y / side);
    final across = f.z.cross(ahead);
    switch (s) {
      case PlaneSurface():
        return const [];
      case CylinderSurface(:final radius):
        return [
          for (final w in [across, across * -1])
            LineCurve(f.origin + w * radius, f.z),
        ];
      case ConeSurface(:final slope):
        // The normal is level by cos and down by sin of the slope.
        final c = side < 1e-9 ? 2.0 : up * math.tan(slope) / side;
        if (c.abs() >= 1 - 1e-12) return const [];
        final h = math.sqrt(1 - c * c);
        final sign = slope.sign;
        return [
          for (final w in [across * h, across * -h])
            LineCurve(
              s.tip,
              ((ahead * c + w) * math.sin(slope.abs()) +
                      f.z * (sign * math.cos(slope)))
                  .normalized(),
            ),
        ];
      case SphereSurface(:final radius):
        final g = frameAt(f.origin, d);
        return [EllipseCurve.circle(g.origin, g.x, g.y, radius)];
      case TorusSurface(:final radius, :final tube):
        if (side < 1e-9) {
          return [
            for (final r in [radius + tube, radius - tube])
              if (r > near) EllipseCurve.circle(f.origin, f.x, f.y, r),
          ];
        }
        if (up.abs() > 1e-9) return null;
        return [
          for (final h in [tube, -tube])
            EllipseCurve.circle(f.at(0, 0, h), f.x, f.y, radius),
          for (final w in [across, across * -1])
            EllipseCurve.circle(f.origin + w * radius, w, f.z, tube),
        ];
      case ExtrudedSurface(:final curve):
        // Where the curve runs along the view as seen from above.
        final roots = functionRoots(
          (t) {
            final v = curve.at(t).$2.normalized();
            return v.x * y - v.y * x;
          },
          curve.from,
          curve.to,
          1e-9,
          samples: 48 + 8 * curve.stops.length,
        );
        return [
          for (final r in roots ?? const <Root>[])
            if (curve.at(r.at).$1 case final p) LineCurve(f.at(p.x, p.y), f.z),
        ];
      case LoftSurface() ||
          BendEndSurface() ||
          TurnedSurface() ||
          SplineSurface():
        return null;
    }
  }

  /// Adds the parts of [c] that are in the face.
  void _trim(Curve3 c) {
    // Two points, as another curve can cross the edge in the middle.
    bool on(CadVec3 p) => (c.at(c.nearest(p)) - p).length < near;
    if (along.any(
      (e) => on(e.middle) && on(e.curve.at(e.from + (e.to - e.from) / 3)),
    )) {
      return;
    }
    final stops = [
      for (final p in ends)
        if (c.nearest(p) case final t when (c.at(t) - p).length < near) t,
      // An edge the face turns away along all the way has no such ends, yet
      // the outline can cross it, as on a ring seen from the side.
      if (c is EllipseCurve)
        for (final e in along)
          if (e.curve case final EllipseCurve o)
            if (o.x.cross(o.y).cross(c.x.cross(c.y)) case final v
                when v.length > 1e-9)
              for (final w in [v.normalized(), v.normalized() * -1])
                if (c.nearest(c.center + w * c.a) case final t
                    when (o.at(o.nearest(c.at(t))) - c.at(t)).length < near)
                  t,
    ]..sort();
    final period = c.period;
    if (period == null) {
      for (var i = 0; i + 1 < stops.length; i++) {
        _piece(c, stops[i], stops[i + 1]);
      }
    } else if (stops.isEmpty) {
      _piece(c, 0, period);
    } else {
      for (var i = 0; i < stops.length; i++) {
        _piece(
          c,
          stops[i],
          i + 1 < stops.length ? stops[i + 1] : stops[0] + period,
        );
      }
    }
  }

  void _piece(Curve3 c, double from, double to) {
    if ((c.at(from) - c.at((from + to) / 2)).length <= near) return;
    if (_holds(c.at((from + to) / 2))) _add(c, from, to);
  }

  bool _holds(CadVec3 p) => face.locate(p, near) == Containment.inside;

  /// Whether an outline that comes to [p] has left the face. What is swept
  /// can turn away so close to its edge that there is no telling them apart.
  bool _left(CadVec3 p) => switch (face.locate(p, near)) {
    Containment.inside => false,
    Containment.boundary => face.surface is! SplineSurface,
    Containment.outside => true,
  };

  void _add(Curve3 c, double from, double to) {
    final n = c is LineCurve ? 1 : math.max(2, ((to - from) / 0.05).ceil());
    out.add(
      FaceOutline(face, c is CrossingCurve ? null : c, from, to, [
        for (var i = 0; i <= n; i++) c.at(from + (to - from) * i / n),
      ]),
    );
  }

  // --- followed step by step ---

  double _at(CadVec3 q) => _facing(face.fromChart(q));

  /// How far up the chart goes before the surface bends away from the face:
  /// a loft turns upright beyond its ends.
  late final double? _top = switch (face.surface) {
    LoftSurface(:final height) => height,
    _ => null,
  };

  bool _beyond(CadVec3 q) => _top != null && (q.y < 0 || q.y > _top);

  /// The slope of [_at], from points either side, or on one side only where
  /// the other is beyond the end of a loft.
  CadVec3 _slope(CadVec3 q) {
    final h = 1e-5 * size, top = _top;
    final low = top == null ? q.y - h : (q.y - h).clamp(0.0, top - h);
    final high = top == null ? q.y + h : (q.y + h).clamp(h, top);
    return CadVec3(
      (_at(q + CadVec3(h, 0)) - _at(q - CadVec3(h, 0))) / (2 * h),
      (_at(CadVec3(q.x, high)) - _at(CadVec3(q.x, low))) / (high - low),
    );
  }

  /// The point near [q] where the face turns away.
  CadVec3? _settle(CadVec3 q) {
    for (var i = 0; i < 40; i++) {
      final v = _at(q), g = _slope(q), l = g.dot(g);
      if (l < 1e-16 / (size * size)) return null;
      final step = g * (v / l);
      if (step.length > 0.1 * size) return null;
      q = q - step;
      if (step.length < 1e-12 * size) break;
    }
    return q;
  }

  /// Follows the outlines from edge to edge. Few can close within a face: on a
  /// torus there is one place for each angle about the axis on either
  /// side of the tube, and on a loft or the end of a bend one for each of
  /// its straight lines. A turned curve bends one way only, so its slope says
  /// how high up it is. Only what is swept along a curve, or lofted smoothly,
  /// can have some that don't come to an edge.
  void _trace() {
    final lines = <List<CadVec3>>[];
    // An edge that is an outline is done already.
    final done = face.surface is SplineSurface ? along : const <SolidEdge>[];
    bool known(CadVec3 p) =>
        done.any((e) => e.distance(p) < 2e-3 * size) ||
        lines.any((l) {
          for (var i = 0; i + 1 < l.length; i++) {
            final v = l[i + 1] - l[i], n = v.dot(v);
            final k = n == 0 ? 0.0 : ((p - l[i]).dot(v) / n).clamp(0.0, 1.0);
            if ((l[i] + v * k - p).length < 2e-3 * size) return true;
          }
          return false;
        });

    void follow(CadVec3 start) {
      for (final way in [1.0, -1.0]) {
        final line = _walk(start, way);
        if (line != null) lines.add(line);
      }
    }

    for (final p in ends) {
      if (!known(p)) follow(p);
    }
    if (face.surface case final SplineSurface s) {
      for (final near in _within(s)) {
        final q = _settle(face.toChart(near));
        if (q == null) continue;
        final p = face.fromChart(q);
        if (known(p) || !_holds(p)) continue;
        final ahead = _walk(p, 1);
        final closed = ahead != null && identical(ahead.first, ahead.last);
        final back = closed ? null : _walk(p, -1);
        if (ahead == null && back == null) continue;
        lines.add([...?back?.reversed, ...?ahead?.skip(back == null ? 0 : 1)]);
      }
    }
    for (final l in lines) {
      out.add(FaceOutline(face, null, 0, 1, l));
    }
  }

  /// Points of [s] where it turns away, wherever it does between those of a
  /// grid.
  Iterable<CadVec3> _within(SplineSurface s) sync* {
    const n = 24;
    double u(double i) => s.fromU + (s.toU - s.fromU) * i / n;
    double v(double j) => s.fromV + (s.toV - s.fromV) * j / n;
    double facing(int i, int j) {
      final p = s.at(u(i + 0.0), v(j + 0.0));
      return p.u.cross(p.v).normalized().dot(d);
    }

    final all = [
      for (var i = 0; i <= n; i++) [for (var j = 0; j <= n; j++) facing(i, j)],
    ];
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final a = all[i][j], b = all[i + 1][j], c = all[i][j + 1];
        if (a < 0 != b < 0) yield s.at(u(i + a / (a - b)), v(j + 0.0)).p;
        if (a < 0 != c < 0) yield s.at(u(i + 0.0), v(j + a / (a - c))).p;
      }
    }
  }

  /// From [start] to the next edge of the face. Null when that way leads out
  /// of it.
  List<CadVec3>? _walk(CadVec3 start, double way) {
    var q = _settle(face.toChart(start));
    if (q == null) return null;
    CadVec3? heading(CadVec3 q) {
      final g = _slope(q);
      return g.length < 1e-8 / size
          ? null
          : CadVec3(-g.y, g.x).normalized() * way;
    }

    var h = heading(q);
    if (h == null) return null;
    final line = [start];
    var step = size / 64;
    while (line.length < 2000) {
      final ahead = q! + h! * step, leaves = _beyond(ahead);
      final next = leaves ? ahead : _settle(ahead);
      final turn = next == null || leaves ? h : heading(next);
      if (next == null ||
          turn == null ||
          turn.dot(h) < 0.995 ||
          (next - q).length > 1.5 * step) {
        step /= 2;
        // The outline ends or doubles back here.
        if (step < 1e-6 * size) break;
        continue;
      }
      final p = face.fromChart(next);
      if (leaves || _left(p)) {
        // The place on the edge it goes through is known.
        final last = line.last;
        final over = [
          for (final e in ends)
            if (e != last &&
                (e - last).length <= 2 * step + near &&
                (e - last).dot(p - last) > 0)
              e,
        ]..sort((a, b) => (a - last).length.compareTo((b - last).length));
        if (over.isNotEmpty) {
          line.add(over.first);
        } else if (line.length == 1) {
          return null;
        }
        break;
      }
      if (line.length > 3 &&
          (p - start).length < 1.01 * (p - line.last).length &&
          (start - line.last).dot(p - line.last) > 0) {
        // Round and back where it began.
        line.add(start);
        break;
      }
      line.add(p);
      q = next;
      h = turn;
      step = math.min(step * 1.5, size / 64);
    }
    return line.length < 2 ? null : line;
  }
}
