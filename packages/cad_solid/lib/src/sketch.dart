import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'formula.dart';
import 'outline.dart';
import 'profile.dart';
import 'sketch_solver.dart';

/// A sketch that can't be used as asked. [message] says why, in English.
class SketchException implements Exception {
  const SketchException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A point of a [Sketch]. Curves that share one are joined there.
class SketchPoint {
  const SketchPoint(this.id, this.x, this.y);
  final int id;
  final double x, y;
}

/// A line, arc or circle of a [Sketch].
sealed class SketchCurve {
  const SketchCurve(this.id, {this.construction = false});
  final int id;

  /// Only there to place other things: not part of the outline.
  final bool construction;

  /// Every point it is defined by.
  List<int> get points;

  /// Where it can join other curves; empty for a circle.
  List<int> get ends;

  SketchCurve withConstruction(bool construction);
}

class SketchLine extends SketchCurve {
  const SketchLine(super.id, this.start, this.end, {super.construction});
  final int start, end;

  @override
  List<int> get points => [start, end];
  @override
  List<int> get ends => [start, end];
  @override
  SketchLine withConstruction(bool construction) =>
      SketchLine(id, start, end, construction: construction);
}

/// Curves with a centre and a radius.
sealed class SketchRound extends SketchCurve {
  const SketchRound(super.id, {super.construction});
  int get center;
}

/// Runs counter-clockwise from [start] to [end].
class SketchArc extends SketchRound {
  const SketchArc(
    super.id,
    this.center,
    this.start,
    this.end, {
    super.construction,
  });
  @override
  final int center;
  final int start, end;

  @override
  List<int> get points => [center, start, end];
  @override
  List<int> get ends => [start, end];
  @override
  SketchArc withConstruction(bool construction) =>
      SketchArc(id, center, start, end, construction: construction);
}

class SketchCircle extends SketchRound {
  const SketchCircle(super.id, this.center, this.radius, {super.construction});
  @override
  final int center;
  final double radius;

  @override
  List<int> get points => [center];
  @override
  List<int> get ends => const [];
  @override
  SketchCircle withConstruction(bool construction) =>
      SketchCircle(id, center, radius, construction: construction);
}

/// What a [SketchConstraint] holds. "Round" is an arc or a circle.
enum SketchRule {
  /// Two points in one place, or a point on a curve, which counts as
  /// carrying on past its ends.
  coincident,

  /// A line, or two points.
  horizontal,
  vertical,

  /// Two lines.
  parallel,
  perpendicular,

  /// Two lines on one line.
  collinear,

  /// A round and a line, or two rounds.
  tangent,

  /// Two lines of one length, or two rounds of one radius.
  equal,

  /// Two points mirrored in a line.
  symmetric,

  /// Two rounds.
  concentric,

  /// A point halfway along a line.
  midpoint,

  /// A point that stays where it is.
  fixed,

  /// The length of a line, or between two points, a point and a line, or
  /// two parallel lines.
  distance(isDimension: true),

  /// From the first point to the second along X or Y.
  distanceX(isDimension: true),
  distanceY(isDimension: true),
  radius(isDimension: true),
  diameter(isDimension: true),

  /// From one line round to the other, radians.
  angle(isDimension: true);

  const SketchRule({this.isDimension = false});

  /// Whether it has a size to give.
  final bool isDimension;
}

/// Something that stays true of a [Sketch] however it is changed.
class SketchConstraint {
  const SketchConstraint(
    this.id,
    this.rule,
    this.of, {
    this.value,
    this.flip = false,
    this.label,
    this.formula,
  });

  final int id;
  final SketchRule rule;

  /// The points and curves it is about, in the order [Sketch.constrain]
  /// gives them.
  final List<int> of;

  /// The size of a dimension; angles in radians.
  final double? value;

  /// For an angle, that the second line is taken from its end to its start.
  final bool flip;

  /// Where a dimension's text goes; null leaves it to the view.
  final (double, double)? label;

  /// What [value] is calculated from, with angles in degrees; see
  /// [Sketch.recalculated].
  final String? formula;

  SketchConstraint copyWith({double? value, (double, double)? label}) =>
      SketchConstraint(
        id,
        rule,
        of,
        value: value ?? this.value,
        flip: flip,
        label: label ?? this.label,
        formula: formula,
      );

  SketchConstraint _calculated(String? formula) => SketchConstraint(
    id,
    rule,
    of,
    value: value,
    flip: flip,
    label: label,
    formula: formula,
  );
}

/// One closed outline of a sketch.
class SketchLoop {
  const SketchLoop(this.loop, this.curves);

  /// Counter-clockwise.
  final Loop loop;

  /// The curve each edge of [loop] comes from.
  final List<int> curves;
}

/// A flat drawing of lines, arcs and circles held together by constraints
/// and dimensions. Immutable; the editing methods return new sketches and
/// leave solving to [solve].
///
/// Points, curves and constraints share one run of ids, and an id is never
/// given to anything else, so that a part can keep to a curve by its id.
class Sketch {
  const Sketch._(
    this._points,
    this._curves,
    this._constraints,
    this.nextId, [
    this.frame = const [],
    this.frameLines = const [],
  ]);

  /// Only the origin.
  static const empty = Sketch._({origin: SketchPoint(origin, 0, 0)}, {}, {}, 1);

  /// The point at 0, 0, which never moves.
  static const origin = 0;

  /// The outlines as they are, with the constraints they already meet: lines
  /// along X and Y, tangent arcs, and circles with one centre. A corner at
  /// the origin is joined to it; otherwise the first corner stays put.
  factory Sketch.fromLoops(Iterable<Loop> loops) {
    var s = empty;
    int? anchor;
    for (final raw in loops) {
      final loop = cleanLoop(raw);
      if (loop.length < 2) continue;
      if (_circle(loop) case (final x, final y, final r)?) {
        final int c;
        (s, c) = s._pointAt(x, y);
        (s, _) = s.addCircle(c, r);
        continue;
      }
      final corners = <int>[];
      for (final v in loop) {
        final int p;
        (s, p) = s._pointAt(v.x, v.y);
        corners.add(p);
      }
      anchor ??= corners.first;
      final n = loop.length;
      final made = <int>[];
      for (var i = 0; i < n; i++) {
        final a = corners[i], b = corners[(i + 1) % n];
        final int id;
        if (loop[i].bulge.abs() < 1e-9) {
          (s, id) = s.addLine(a, b);
        } else {
          final arc = OutlineArc(loop[i], loop[(i + 1) % n]);
          final int c;
          (s, c) = s.addPoint(arc.center.x, arc.center.y);
          (s, id) = arc.sweep > 0 ? s.addArc(c, a, b) : s.addArc(c, b, a);
        }
        made.add(id);
      }
      for (var i = 0; i < n; i++) {
        final id = made[i];
        if (s.curve(id) case SketchLine(:final start, :final end)) {
          final a = s.point(start), b = s.point(end);
          final slack = 1e-7 * s._distance(a, b);
          if ((a.y - b.y).abs() < slack) {
            s = s._constrained(SketchRule.horizontal, [id]);
          } else if ((a.x - b.x).abs() < slack) {
            s = s._constrained(SketchRule.vertical, [id]);
          }
        }
        final next = made[(i + 1) % n];
        if (next != id && s._meetsSmoothly(id, next, corners[(i + 1) % n])) {
          (s, _) = s.constrain(SketchRule.tangent, [id, next])!;
        }
      }
    }
    final held = s.curves.any((c) => c.points.contains(origin));
    if (anchor != null && !held) s = s._constrained(SketchRule.fixed, [anchor]);
    return s._withoutNeedless();
  }

  /// This, [by] times as large about the origin, its sizes too. Without
  /// their [formulas], which another size also takes away.
  Sketch scaled(double by, {bool formulas = true}) => _with(
    points: {
      for (final p in points) p.id: SketchPoint(p.id, p.x * by, p.y * by),
    },
    curves: {
      for (final c in curves)
        c.id: c is SketchCircle
            ? SketchCircle(
                c.id,
                c.center,
                c.radius * by,
                construction: c.construction,
              )
            : c,
    },
    constraints: {
      for (final c in constraints)
        c.id: (by == 1 && formulas ? c : c._calculated(null)).copyWith(
          value: switch (c.value) {
            final v? when c.rule != SketchRule.angle => v * by,
            _ => null,
          },
          label: switch (c.label) {
            (final x, final y) => (x * by, y * by),
            null => null,
          },
        ),
    },
  );

  /// This with left and right swapped, or top and bottom when [upsideDown].
  /// Everything keeps its id, and the constraints hold as before.
  Sketch mirrored({bool upsideDown = false}) {
    (double, double) move(double x, double y) =>
        upsideDown ? (x, 0 - y) : (0 - x, y);
    return _with(
      points: {
        for (final p in points)
          p.id: switch (move(p.x, p.y)) {
            (final x, final y) => SketchPoint(p.id, x, y),
          },
      },
      curves: {
        for (final c in curves)
          c.id: c is SketchArc
              // Counter-clockwise again.
              ? SketchArc(
                  c.id,
                  c.center,
                  c.end,
                  c.start,
                  construction: c.construction,
                )
              : c,
      },
      constraints: {
        for (final c in constraints)
          c.id: SketchConstraint(
            c.id,
            c.rule,
            // Those that are measured one way.
            switch (c.rule) {
              SketchRule.angle => [...c.of.reversed],
              SketchRule.distanceX when !upsideDown => [...c.of.reversed],
              SketchRule.distanceY when upsideDown => [...c.of.reversed],
              _ => c.of,
            },
            value: c.value,
            flip: c.flip,
            label: switch (c.label) {
              (final x, final y) => move(x, y),
              null => null,
            },
            formula: c.formula,
          ),
      },
    );
  }

  /// This with [line] running from its end to its start.
  Sketch turnLine(int line) {
    final l = curve(line) as SketchLine;
    return _with(
      curves: {
        ..._curves,
        line: SketchLine(line, l.end, l.start, construction: l.construction),
      },
      constraints: {
        for (final c in constraints)
          c.id: c.rule == SketchRule.angle && c.of.contains(line)
              ? SketchConstraint(
                  c.id,
                  c.rule,
                  c.of,
                  value: c.value,
                  flip: !c.flip,
                  label: c.label,
                  formula: c.formula,
                )
              : c,
      },
    );
  }

  /// This with the [frame] listed in the order of the corners of [loop],
  /// which it is on already, going round either way. Null when it isn't.
  Sketch? withFrameOrder(Loop loop) {
    final n = loop.length;
    if (n != frame.length) return null;
    final corners = <int>[];
    for (final v in loop) {
      final id = frame
          .where((id) => _distance(point(id), SketchPoint(id, v.x, v.y)) < 1e-6)
          .firstOrNull;
      if (id == null || corners.contains(id)) return null;
      corners.add(id);
    }
    var s = this;
    final sides = <int>[];
    for (var i = 0; i < n; i++) {
      final a = corners[i], b = corners[(i + 1) % n];
      int? found;
      for (final id in frameLines) {
        final SketchLine(:start, :end) = curve(id) as SketchLine;
        if (start == b && end == a) s = s.turnLine(id);
        if (start == a && end == b || start == b && end == a) found = id;
      }
      if (found == null) return null;
      sides.add(found);
    }
    return s._with(frame: corners, frameLines: sides);
  }

  /// Drops the constraints that say what others already do.
  Sketch _withoutNeedless() {
    var s = this;
    while (true) {
      final needless = solveSketch(s).redundant;
      if (needless.isEmpty) return s;
      s = s.remove({needless.last});
    }
  }

  static (double, double, double)? _circle(Loop loop) {
    if (loop.any((v) => v.bulge * loop.first.bulge <= 0)) return null;
    final arcs = [
      for (var i = 0; i < loop.length; i++)
        OutlineArc(loop[i], loop[(i + 1) % loop.length]),
    ];
    final f = arcs.first;
    return arcs.every(
          (a) =>
              (a.radius - f.radius).abs() < 1e-7 * f.radius &&
              (a.center - f.center).length < 1e-7 * f.radius,
        )
        ? (f.center.x, f.center.y, f.radius)
        : null;
  }

  /// The point already at [x], [y], or a new one.
  (Sketch, int) _pointAt(double x, double y) {
    for (final p in _points.values) {
      if ((p.x - x).abs() < 1e-9 && (p.y - y).abs() < 1e-9) return (this, p.id);
    }
    return addPoint(x, y);
  }

  bool _meetsSmoothly(int a, int b, int at) {
    final p = point(at);
    // Unit direction square to the way the curve leaves the point.
    (double, double)? normal(int id) {
      final (dx, dy) = switch (curve(id)) {
        SketchLine(:final start, :final end) => (
          -(point(end).y - point(start).y),
          point(end).x - point(start).x,
        ),
        SketchRound(:final center) => (
          p.x - point(center).x,
          p.y - point(center).y,
        ),
      };
      final l = math.sqrt(dx * dx + dy * dy);
      return l == 0 ? null : (dx / l, dy / l);
    }

    if (curve(a) is SketchLine && curve(b) is SketchLine) return false;
    final m = normal(a), n = normal(b);
    if (m == null || n == null) return false;
    return (m.$1 * n.$2 - m.$2 * n.$1).abs() < 1e-6;
  }

  final Map<int, SketchPoint> _points;
  final Map<int, SketchCurve> _curves;
  final Map<int, SketchConstraint> _constraints;

  /// The id the next thing added gets.
  final int nextId;

  /// Corners and sides of what the sketch is drawn on, from [withFrame]:
  /// construction to measure from, which only [withFrame] moves. Side n runs
  /// from corner n to the next.
  final List<int> frame, frameLines;

  Iterable<SketchPoint> get points => _points.values;
  Iterable<SketchCurve> get curves => _curves.values;
  Iterable<SketchConstraint> get constraints => _constraints.values;

  SketchPoint point(int id) => _points[id]!;
  SketchCurve curve(int id) => _curves[id]!;
  SketchConstraint constraint(int id) => _constraints[id]!;
  bool hasPoint(int id) => _points.containsKey(id);
  bool hasCurve(int id) => _curves.containsKey(id);
  bool hasConstraint(int id) => _constraints.containsKey(id);

  double _distance(SketchPoint a, SketchPoint b) =>
      math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

  /// The radius of a round.
  double radiusOf(int id) => switch (curve(id)) {
    SketchCircle(:final radius) => radius,
    SketchArc(:final center, :final start) => _distance(
      point(center),
      point(start),
    ),
    SketchLine() => throw ArgumentError('A line has no radius'),
  };

  Sketch _with({
    Map<int, SketchPoint>? points,
    Map<int, SketchCurve>? curves,
    Map<int, SketchConstraint>? constraints,
    int? nextId,
    List<int>? frame,
    List<int>? frameLines,
  }) => Sketch._(
    points ?? _points,
    curves ?? _curves,
    constraints ?? _constraints,
    nextId ?? this.nextId,
    frame ?? this.frame,
    frameLines ?? this.frameLines,
  );

  /// Puts the [frame] on the corners of [loop]. Its corners and sides keep
  /// their ids, so that dimensions from them follow once it is solved; what
  /// hangs on corners that are gone goes too. Curved sides become straight.
  Sketch withFrame(Loop loop) {
    final n = loop.length;
    var s = remove({...frame.skip(n), ...frameLines.skip(n)}, evenFrame: true);
    final corners = frame.take(n).toList(), sides = frameLines.take(n).toList();
    while (corners.length < n) {
      final int p;
      (s, p) = s.addPoint(0, 0);
      corners.add(p);
    }
    while (sides.length < n) {
      sides.add(s.nextId);
      s = s._with(nextId: s.nextId + 1);
    }
    return s
        ._with(
          curves: {
            ...s._curves,
            for (var i = 0; i < n; i++)
              sides[i]: SketchLine(
                sides[i],
                corners[i],
                corners[(i + 1) % n],
                construction: true,
              ),
          },
          frame: corners,
          frameLines: sides,
        )
        .moved(
          points: {for (final (i, v) in loop.indexed) corners[i]: (v.x, v.y)},
        );
  }

  /// With lines round the [frame], on its own corners, which make it an
  /// outline to go on from.
  Sketch withFrameOutline() {
    var s = this;
    for (var i = 0; i < frame.length; i++) {
      (s, _) = s.addLine(frame[i], frame[(i + 1) % frame.length]);
    }
    return s;
  }

  /// Each `add` returns the new sketch and the id of what was added.
  (Sketch, int) addPoint(double x, double y) => (
    _with(
      points: {..._points, nextId: SketchPoint(nextId, x, y)},
      nextId: nextId + 1,
    ),
    nextId,
  );

  (Sketch, int) _add(SketchCurve c) =>
      (_with(curves: {..._curves, c.id: c}, nextId: nextId + 1), c.id);

  (Sketch, int) addLine(int start, int end, {bool construction = false}) =>
      _add(SketchLine(nextId, start, end, construction: construction));

  (Sketch, int) addArc(
    int center,
    int start,
    int end, {
    bool construction = false,
  }) => _add(SketchArc(nextId, center, start, end, construction: construction));

  (Sketch, int) addCircle(
    int center,
    double radius, {
    bool construction = false,
  }) => _add(SketchCircle(nextId, center, radius, construction: construction));

  Sketch _constrained(SketchRule rule, List<int> of) => _with(
    constraints: {..._constraints, nextId: SketchConstraint(nextId, rule, of)},
    nextId: nextId + 1,
  );

  /// Adds [rule] between [of], in any order, unless it can't hold between
  /// such things: then returns null. A dimension takes the present size
  /// unless given a [value]; for an angle, that is the angle the lines make
  /// where they are nearest, or its outside one when [label] is there.
  (Sketch, int)? constrain(
    SketchRule rule,
    List<int> of, {
    double? value,
    (double, double)? label,
  }) {
    final ordered = _ordered(rule, of);
    if (ordered == null) return null;
    var flip = false;
    if (rule == SketchRule.distanceX || rule == SketchRule.distanceY) {
      final a = point(ordered[0]), b = point(ordered[1]);
      if (rule == SketchRule.distanceX ? b.x < a.x : b.y < a.y) {
        ordered.setAll(0, ordered.reversed.toList());
      }
    } else if (rule == SketchRule.angle) {
      final sides = _angleSides(ordered[0], ordered[1], label);
      if (sides == null) return null;
      final (:swap, :flip) = sides;
      if (swap) ordered.setAll(0, ordered.reversed.toList());
      return _addSized(rule, ordered, value, flip, label);
    } else if (rule == SketchRule.distance &&
        ordered.length == 2 &&
        hasCurve(ordered[0])) {
      final (ax, ay) = _direction(ordered[0]);
      final (bx, by) = _direction(ordered[1]);
      if ((ax * by - ay * bx).abs() > 1e-6) return null;
    }
    return _addSized(rule, ordered, value, flip, label);
  }

  /// [of] as a constraint keeps them, or null when [rule] can't hold
  /// between such things.
  List<int>? _ordered(SketchRule rule, List<int> of) {
    if (of.toSet().length != of.length) return null;
    final ps = [
      for (final i in of)
        if (hasPoint(i)) i,
    ];
    final lines = [
      for (final i in of)
        if (_curves[i] is SketchLine) i,
    ];
    final rounds = [
      for (final i in of)
        if (_curves[i] is SketchRound) i,
    ];
    if (ps.length + lines.length + rounds.length != of.length) return null;
    final shape = (ps.length, lines.length, rounds.length);
    return switch ((rule, shape)) {
      (SketchRule.coincident, (2, 0, 0) || (1, 1, 0) || (1, 0, 1)) ||
      (SketchRule.horizontal || SketchRule.vertical, (0, 1, 0) || (2, 0, 0)) ||
      (
        SketchRule.parallel || SketchRule.perpendicular || SketchRule.collinear,
        (0, 2, 0),
      ) ||
      (SketchRule.tangent, (0, 1, 1) || (0, 0, 2)) ||
      (SketchRule.equal, (0, 2, 0) || (0, 0, 2)) ||
      (SketchRule.symmetric, (2, 1, 0)) ||
      (SketchRule.concentric, (0, 0, 2)) ||
      (SketchRule.midpoint, (1, 1, 0)) ||
      (SketchRule.fixed, (1, 0, 0)) ||
      (SketchRule.distance, (0, 1, 0) || (2, 0, 0) || (1, 1, 0) || (0, 2, 0)) ||
      (SketchRule.distanceX || SketchRule.distanceY, (2, 0, 0)) ||
      (SketchRule.radius || SketchRule.diameter, (0, 0, 1)) ||
      (SketchRule.angle, (0, 2, 0)) => [...ps, ...lines, ...rounds],
      _ => null,
    };
  }

  (Sketch, int) _addSized(
    SketchRule rule,
    List<int> of,
    double? value,
    bool flip,
    (double, double)? label,
  ) {
    var c = SketchConstraint(nextId, rule, of, flip: flip, label: label);
    if (rule.isDimension) c = c.copyWith(value: value ?? measure(c));
    return (
      _with(constraints: {..._constraints, c.id: c}, nextId: nextId + 1),
      c.id,
    );
  }

  (double, double) _direction(int line) {
    final l = curve(line) as SketchLine;
    final a = point(l.start), b = point(l.end);
    final d = _distance(a, b);
    return d == 0 ? (1, 0) : ((b.x - a.x) / d, (b.y - a.y) / d);
  }

  /// Which way to take two lines so that the angle from the first to the
  /// second is the one asked for: the one with [at] in it, or else the one
  /// between the parts of the lines that are there. Null when they are
  /// parallel.
  ({bool swap, bool flip})? _angleSides(int a, int b, (double, double)? at) {
    final (ax, ay) = _direction(a);
    final (bx, by) = _direction(b);
    final cross = ax * by - ay * bx;
    if (cross.abs() < 1e-9) return null;
    final p = point((curve(a) as SketchLine).start);
    final q = point((curve(b) as SketchLine).start);
    // The corner, and the way each line goes from it.
    final t = ((q.x - p.x) * by - (q.y - p.y) * bx) / cross;
    final cx = p.x + ax * t, cy = p.y + ay * t;
    double side(int line, double dx, double dy) {
      if (at != null) return 1;
      final l = curve(line) as SketchLine;
      final m = point(l.start), n = point(l.end);
      return ((m.x + n.x) / 2 - cx) * dx + ((m.y + n.y) / 2 - cy) * dy;
    }

    var sa = side(a, ax, ay) < 0 ? -1.0 : 1.0;
    var sb = side(b, bx, by) < 0 ? -1.0 : 1.0;
    if (at case (final x, final y)) {
      // The label is a times the one direction and b times the other.
      final dx = x - cx, dy = y - cy;
      sa = (dx * by - dy * bx) / cross < 0 ? -1 : 1;
      sb = (ax * dy - ay * dx) / cross < 0 ? -1 : 1;
    }
    return (swap: cross * sa * sb < 0, flip: sa * sb < 0);
  }

  /// The present size of what the dimension [c] measures.
  double measure(SketchConstraint c) {
    double toLine(SketchPoint p, int line) {
      final a = point((curve(line) as SketchLine).start);
      final (dx, dy) = _direction(line);
      return ((p.x - a.x) * dy - (p.y - a.y) * dx).abs();
    }

    switch (c.rule) {
      case SketchRule.distance:
        if (c.of.length == 1) {
          final l = curve(c.of[0]) as SketchLine;
          return _distance(point(l.start), point(l.end));
        }
        if (hasPoint(c.of[1])) return _distance(point(c.of[0]), point(c.of[1]));
        if (hasPoint(c.of[0])) return toLine(point(c.of[0]), c.of[1]);
        final l = curve(c.of[1]) as SketchLine;
        final a = point(l.start), b = point(l.end);
        return toLine(
          SketchPoint(-1, (a.x + b.x) / 2, (a.y + b.y) / 2),
          c.of[0],
        );
      case SketchRule.distanceX:
        return point(c.of[1]).x - point(c.of[0]).x;
      case SketchRule.distanceY:
        return point(c.of[1]).y - point(c.of[0]).y;
      case SketchRule.radius:
        return radiusOf(c.of[0]);
      case SketchRule.diameter:
        return 2 * radiusOf(c.of[0]);
      case SketchRule.angle:
        final (ax, ay) = _direction(c.of[0]);
        final (bx, by) = _direction(c.of[1]);
        final a = math.atan2(ax * by - ay * bx, ax * bx + ay * by);
        final turned = c.flip ? a + math.pi : a;
        return turned % (2 * math.pi);
      default:
        throw ArgumentError('${c.rule} has no size');
    }
  }

  /// Gives a dimension another size. Throws a [SketchException] for one no
  /// shape can have.
  Sketch setValue(int id, double value) {
    final c = constraint(id);
    final least = switch (c.rule) {
      SketchRule.distanceX || SketchRule.distanceY => double.negativeInfinity,
      _ => 0,
    };
    if (!value.isFinite || value <= least) {
      throw const SketchException('A dimension must be more than zero');
    }
    if (c.rule == SketchRule.angle && value >= 2 * math.pi) {
      throw const SketchException('An angle must be less than a full turn');
    }
    return _with(
      constraints: {
        ..._constraints,
        id: constraint(id)._calculated(null).copyWith(value: value),
      },
    );
  }

  /// This with the size of dimension [id] calculated from [formula], which
  /// comes to [value]. Throws a [SketchException] as [setValue] does.
  Sketch setFormula(int id, String formula, double value) =>
      setValue(id, value)._with(
        constraints: {
          ..._constraints,
          id: constraint(id)._calculated(formula).copyWith(value: value),
        },
      );

  /// The formulas of its dimensions.
  Iterable<String> get formulas => constraints.map((c) => c.formula).nonNulls;

  /// This with its formulas calculated again from [names], and solved if any
  /// comes to something else now. Those that can't be calculated keep the
  /// size they have. Throws a [SketchException] when the sizes can't all be
  /// met.
  Sketch recalculated(Parameters names) {
    var next = this;
    for (final c in constraints) {
      final formula = c.formula;
      if (formula == null) continue;
      final double value;
      try {
        final v = names.evaluate(formula);
        value = c.rule == SketchRule.angle ? v * math.pi / 180 : v;
      } on FormulaException {
        continue;
      }
      if (!sameSize(c.value, value)) {
        next = next.setFormula(c.id, formula, value);
      }
    }
    if (identical(next, this)) return this;
    final solved = next.keepingLengths(this).solve();
    if (!solved.solved) {
      throw const SketchException('The sizes in the sketch can\'t all be met');
    }
    return solved.sketch;
  }

  /// This with [change] made to every formula.
  Sketch withFormulas(String Function(String) change) => formulas.isEmpty
      ? this
      : _with(
          constraints: {
            for (final c in constraints)
              c.id: c.formula == null ? c : c._calculated(change(c.formula!)),
          },
        );

  /// This solved with level and upright lines as long as they are in
  /// [before], where that can be: a lip at the end of a run moves along
  /// rather than being pulled out, or turned round.
  Sketch keepingLengths(Sketch before) {
    final sides = frameLines.toSet();
    final kept = <int>{};
    var next = this;
    for (final c in before.constraints) {
      final line = c.of.first;
      if (c.rule != SketchRule.horizontal && c.rule != SketchRule.vertical ||
          !hasCurve(line) ||
          sides.contains(line)) {
        continue;
      }
      final made = next.constrain(SketchRule.distance, [line]);
      if (made == null) continue;
      final r = made.$1.solve();
      if (!r.solved || r.redundant.contains(made.$2)) continue;
      next = made.$1;
      kept.add(made.$2);
    }
    if (kept.isEmpty) return this;
    return next.solve().sketch.remove(kept);
  }

  /// [setValue] without the checks, for the solver.
  Sketch withValue(int id, double value) => _with(
    constraints: {
      ..._constraints,
      id: constraint(id).copyWith(value: value),
    },
  );

  /// Moves a dimension's text.
  Sketch setLabel(int id, double x, double y) => _with(
    constraints: {
      ..._constraints,
      id: constraint(id).copyWith(label: (x, y)),
    },
  );

  Sketch setConstruction(int id, bool on) =>
      _with(curves: {..._curves, id: curve(id).withConstruction(on)});

  /// With [c] in place of the curve that has its id.
  Sketch withCurve(SketchCurve c) => _with(curves: {..._curves, c.id: c});

  /// Puts points and radii elsewhere, whatever the constraints say.
  Sketch moved({
    Map<int, (double, double)> points = const {},
    Map<int, double> radii = const {},
  }) => _with(
    points: {
      for (final p in _points.values)
        p.id: switch (points[p.id]) {
          (final x, final y) => SketchPoint(p.id, x, y),
          null => p,
        },
    },
    curves: {
      for (final c in _curves.values)
        c.id: switch ((c, radii[c.id])) {
          (SketchCircle(), final double r) => SketchCircle(
            c.id,
            (c as SketchCircle).center,
            r,
            construction: c.construction,
          ),
          _ => c,
        },
    },
  );

  /// Without [ids]: points, curves or constraints. Curves lose their place
  /// without their points, and constraints without what they are about;
  /// points that only held removed curves go too.
  /// The origin and the [frame] stay.
  Sketch remove(Set<int> ids, {bool evenFrame = false}) {
    final keep = {origin, if (!evenFrame) ...frame};
    ids = ids.difference({...keep, if (!evenFrame) ...frameLines});
    final curves = {
      for (final c in _curves.values)
        if (!ids.contains(c.id) && !c.points.any(ids.contains)) c.id: c,
    };
    final kept = {for (final c in curves.values) ...c.points};
    final lost = {
      for (final c in _curves.values)
        if (!curves.containsKey(c.id)) ...c.points,
    };
    final points = {
      for (final p in _points.values)
        if (keep.contains(p.id) ||
            !ids.contains(p.id) &&
                (kept.contains(p.id) || !lost.contains(p.id)))
          p.id: p,
    };
    return _with(
      points: points,
      curves: curves,
      constraints: {
        for (final c in _constraints.values)
          if (!ids.contains(c.id) &&
              c.of.every((i) => points.containsKey(i) || curves.containsKey(i)))
            c.id: c,
      },
    );
  }

  /// Rounds the corner at [point], where two lines meet, with an arc of
  /// [radius] that has a dimension of its own. The corner stays as the place
  /// where the lines would meet, so that dimensions to it still hold.
  /// Returns the new sketch and the arc.
  (Sketch, int) fillet(int point, double radius) {
    final lines = [
      for (final c in _curves.values)
        if (c.ends.contains(point) && !frameLines.contains(c.id)) c,
    ];
    if (lines.length != 2 || lines.any((c) => c is! SketchLine)) {
      throw const SketchException('Only a corner of two lines can be rounded');
    }
    final [a as SketchLine, b as SketchLine] = lines;
    final at = this.point(point);
    (double, double, double) away(SketchLine l) {
      final o = this.point(l.start == point ? l.end : l.start);
      final d = _distance(at, o);
      return ((o.x - at.x) / d, (o.y - at.y) / d, d);
    }

    final (ax, ay, la) = away(a);
    final (bx, by, lb) = away(b);
    final cross = ax * by - ay * bx;
    final half = math.atan2(cross.abs(), ax * bx + ay * by) / 2;
    if (!(radius > 0) || cross.abs() < 1e-6) {
      throw const SketchException('The corner can\'t be rounded');
    }
    final back = radius / math.tan(half);
    if (back >= la || back >= lb) {
      throw const SketchException('The radius is too large for the corner');
    }
    var (s, p) = addPoint(at.x + ax * back, at.y + ay * back);
    final int q, c, arc;
    (s, q) = s.addPoint(at.x + bx * back, at.y + by * back);
    final out = radius / math.sin(half);
    final mx = ax + bx, my = ay + by;
    final ml = math.sqrt(mx * mx + my * my);
    (s, c) = s.addPoint(at.x + mx / ml * out, at.y + my / ml * out);
    // Seen from the centre, the first touching point comes first when the
    // corner turns that way.
    (s, arc) = cross > 0 ? s.addArc(c, q, p) : s.addArc(c, p, q);
    SketchLine moved(SketchLine l, int to) => SketchLine(
      l.id,
      l.start == point ? to : l.start,
      l.end == point ? to : l.end,
      construction: l.construction,
    );
    s = s._with(curves: {...s._curves, a.id: moved(a, p), b.id: moved(b, q)});
    // What was equal or as long as the whole line now goes to the corner.
    final used = s._constraints.values.any(
      (k) =>
          k.of.contains(point) ||
          (k.rule == SketchRule.distance &&
              k.of.length == 1 &&
              (k.of[0] == a.id || k.of[0] == b.id)),
    );
    if (used || point == origin || frame.contains(point)) {
      final kept = {...s._constraints};
      for (final k in s._constraints.values) {
        if (k.rule != SketchRule.distance || k.of.length != 1) continue;
        for (final l in [a, b]) {
          if (k.of[0] != l.id) continue;
          kept[k.id] = SketchConstraint(
            k.id,
            k.rule,
            [l.start, l.end],
            value: k.value,
            label: k.label,
            formula: k.formula,
          );
        }
      }
      s = s
          ._with(constraints: kept)
          ._constrained(SketchRule.coincident, [point, a.id])
          ._constrained(SketchRule.coincident, [point, b.id]);
    } else {
      s = s.remove({point});
    }
    s = s._constrained(SketchRule.tangent, [a.id, arc])._constrained(
      SketchRule.tangent,
      [b.id, arc],
    );
    (s, _) = s.constrain(SketchRule.radius, [arc], value: radius)!;
    return (s, arc);
  }

  /// Moves everything the least it takes to meet the constraints.
  SketchSolution solve() => solveSketch(this);

  /// Solves with the points in [to] as near those places as the constraints
  /// let them be.
  SketchSolution drag(Map<int, (double, double)> to) =>
      solveSketch(this, drag: to);

  /// Points that a coincident constraint puts in one place, or that are in
  /// one place anyway, as one of them each.
  Map<int, int> _joints() {
    final parent = {for (final i in _points.keys) i: i};
    int find(int i) {
      while (parent[i] != i) {
        i = parent[i] = parent[parent[i]]!;
      }
      return i;
    }

    for (final c in _constraints.values) {
      if (c.rule == SketchRule.coincident && hasPoint(c.of[1])) {
        parent[find(c.of[0])] = find(c.of[1]);
      }
    }
    final ends = {
      for (final c in _curves.values)
        if (!c.construction) ...c.ends,
    }.toList();
    final slack = 1e-7 * math.max(size, 1e-3);
    for (var i = 0; i < ends.length; i++) {
      for (var j = i + 1; j < ends.length; j++) {
        final a = point(ends[i]), b = point(ends[j]);
        if ((a.x - b.x).abs() < slack && (a.y - b.y).abs() < slack) {
          parent[find(a.id)] = find(b.id);
        }
      }
    }
    return {for (final i in _points.keys) i: find(i)};
  }

  /// How far across it is, roughly.
  double get size {
    final b = CadBounds();
    for (final p in _points.values) {
      b.add(p.x, p.y);
    }
    var r = 0.0;
    for (final c in _curves.values) {
      if (c is SketchCircle) r = math.max(r, c.radius);
    }
    return math.max(math.max(b.width, b.height), 2 * r);
  }

  /// Whether what is drawn is one open run of lines and arcs, as [chain]
  /// gives it, rather than outlines.
  bool get isChain {
    try {
      chain();
      return true;
    } on SketchException {
      return false;
    }
  }

  /// The lines and arcs of a sketch that is one open run of them, from one
  /// end to the other, and whether each is passed from its first end to its
  /// last. Which end comes first is not settled. Throws a [SketchException]
  /// when it is anything else.
  List<(SketchCurve, bool)> chain() {
    final joint = _joints();
    final at = <int, List<SketchCurve>>{};
    var count = 0;
    for (final c in _curves.values) {
      if (c.construction) continue;
      count++;
      if (c is SketchCircle) {
        throw SketchException('A circle can\'t be part of a profile');
      }
      for (final e in c.ends) {
        (at[joint[e]!] ??= []).add(c);
      }
    }
    for (final MapEntry(key: p, value: curves) in at.entries) {
      if (curves.length > 2) throw SketchException(_crowded(p));
    }
    final ends = [
      for (final MapEntry(key: p, value: curves) in at.entries)
        if (curves.length == 1) p,
    ];
    if (ends.isEmpty) {
      throw SketchException('The profile has no open end');
    }
    final out = <(SketchCurve, bool)>[];
    var from = ends.first;
    SketchCurve? last;
    while (true) {
      final c = at[from]!.where((c) => c.id != last?.id).firstOrNull;
      if (c == null) break;
      final forward = joint[c.ends[0]] == from;
      out.add((c, forward));
      from = joint[c.ends[forward ? 1 : 0]]!;
      last = c;
    }
    if (out.length < count) {
      throw SketchException('The profile is in more than one piece');
    }
    return out;
  }

  String _where(int p) => '${_short(point(p).x)}, ${_short(point(p).y)}';
  String _crowded(int p) => 'More than two lines meet at ${_where(p)}';

  /// The closed outlines, the largest first. Throws a [SketchException] when
  /// curves that aren't construction don't close, or more than two meet.
  List<SketchLoop> loops() {
    final joint = _joints();
    final at = <int, List<SketchCurve>>{};
    final out = <SketchLoop>[];
    for (final c in _curves.values) {
      if (c.construction) continue;
      if (c is SketchCircle) {
        final p = point(c.center);
        out.add(SketchLoop(circleLoop(p.x, p.y, c.radius), [c.id, c.id]));
        continue;
      }
      for (final e in c.ends) {
        (at[joint[e]!] ??= []).add(c);
      }
    }
    for (final MapEntry(key: p, value: curves) in at.entries) {
      if (curves.length == 2) continue;
      throw SketchException(
        curves.length < 2 ? 'The outline is open at ${_where(p)}' : _crowded(p),
      );
    }
    final done = <int>{};
    for (final first in _curves.values) {
      if (first.construction || first is SketchCircle) continue;
      if (!done.add(first.id)) continue;
      final loop = <CadPolylineVertex>[];
      final ids = <int>[];
      SketchCurve c = first;
      var from = joint[first.ends[0]]!;
      while (true) {
        final forward = joint[c.ends[0]] == from;
        final a = point(c.ends[forward ? 0 : 1]);
        var bulge = 0.0;
        if (c is SketchArc) {
          bulge = math.tan(sweepOf(c.id) / 4) * (forward ? 1 : -1);
        }
        loop.add(CadPolylineVertex(a.x, a.y, bulge: bulge));
        ids.add(c.id);
        from = joint[c.ends[forward ? 1 : 0]]!;
        final next = at[from]!.firstWhere(
          (n) => !done.contains(n.id),
          orElse: () => first,
        );
        if (!done.add(next.id)) break;
        c = next;
      }
      final area = loopArea(loop);
      out.add(
        area >= 0
            ? SketchLoop(loop, ids)
            : SketchLoop(reverseLoop(loop), [
                for (var i = ids.length - 1; i >= 0; i--)
                  ids[(i - 1 + ids.length) % ids.length],
              ]),
      );
    }
    return out..sort((a, b) => loopArea(b.loop).compareTo(loopArea(a.loop)));
  }

  static bool _same(List<int>? a, List<int> b) =>
      a != null &&
      a.length == b.length &&
      a.indexed.every((e) => e.$2 == b[e.$1]);

  static String _short(double v) {
    final s = v.toStringAsFixed(3);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
  }

  /// How far round an arc goes, radians.
  double sweepOf(int id) {
    final a = curve(id) as SketchArc;
    final c = point(a.center), s = point(a.start), e = point(a.end);
    final turn =
        math.atan2(e.y - c.y, e.x - c.x) - math.atan2(s.y - c.y, s.x - c.x);
    final sweep = turn % (2 * math.pi);
    return sweep == 0 ? 2 * math.pi : sweep;
  }

  /// For `jsonEncode`.
  Map<String, Object?> toJson() => {
    'next': nextId,
    'points': [
      for (final p in _points.values)
        if (p.id != origin) [p.id, p.x, p.y],
    ],
    'curves': [
      for (final c in _curves.values)
        {
          'id': c.id,
          ...switch (c) {
            SketchLine() => {
              'line': [c.start, c.end],
            },
            SketchArc() => {
              'arc': [c.center, c.start, c.end],
            },
            SketchCircle() => {'circle': c.center, 'radius': c.radius},
          },
          if (c.construction) 'construction': true,
        },
    ],
    'constraints': [
      for (final c in _constraints.values)
        {
          'id': c.id,
          'rule': c.rule.name,
          'of': c.of,
          'value': ?c.value,
          if (c.flip) 'flip': true,
          if (c.label case (final x, final y)) 'label': [x, y],
          'formula': ?c.formula,
        },
    ],
    if (frame.isNotEmpty) ...{'frame': frame, 'frameLines': frameLines},
  };

  /// Reads what [toJson] wrote. Throws a [FormatException] for anything
  /// else.
  factory Sketch.fromJson(Object? json) {
    try {
      final m = json as Map<String, Object?>;
      double number(Object? v) => (v as num).toDouble();
      final points = {origin: const SketchPoint(origin, 0, 0)};
      final curves = <int, SketchCurve>{};
      var last = origin;
      int fresh(Object? id) {
        final i = id as int;
        if (i <= origin || points.containsKey(i) || curves.containsKey(i)) {
          throw const FormatException('The sketch is damaged');
        }
        last = math.max(last, i);
        return i;
      }

      for (final p in (m['points'] as List).cast<List<Object?>>()) {
        final id = fresh(p[0]);
        points[id] = SketchPoint(id, number(p[1]), number(p[2]));
      }
      for (final c in (m['curves'] as List).cast<Map<String, Object?>>()) {
        final id = fresh(c['id']);
        final construction = c['construction'] == true;
        final SketchCurve curve;
        if (c['line'] case [final int a, final int b]) {
          curve = SketchLine(id, a, b, construction: construction);
        } else if (c['arc'] case [final int o, final int a, final int b]) {
          curve = SketchArc(id, o, a, b, construction: construction);
        } else {
          curve = SketchCircle(
            id,
            c['circle'] as int,
            number(c['radius']),
            construction: construction,
          );
        }
        if (!curve.points.every(points.containsKey)) {
          throw const FormatException('The sketch is damaged');
        }
        curves[id] = curve;
      }
      List<int> ids(String name, bool Function(Object?) exists) {
        final list = (m[name] as List? ?? const []).cast<int>().toList();
        if (!list.every(exists)) {
          throw const FormatException('The sketch is damaged');
        }
        return list;
      }

      var s = Sketch._(
        points,
        curves,
        const {},
        last + 1,
        ids('frame', points.containsKey),
        ids('frameLines', curves.containsKey),
      );
      for (final c in (m['constraints'] as List).cast<Map<String, Object?>>()) {
        final id = c['id'] as int;
        final rule = SketchRule.values.byName(c['rule'] as String);
        final of = (c['of'] as List).cast<int>().toList();
        final value = rule.isDimension ? number(c['value']) : null;
        if (id <= origin ||
            points.containsKey(id) ||
            curves.containsKey(id) ||
            s.hasConstraint(id) ||
            !_same(s._ordered(rule, of), of)) {
          throw const FormatException('The sketch is damaged');
        }
        s = s._with(
          constraints: {
            ...s._constraints,
            id: SketchConstraint(
              id,
              rule,
              of,
              value: value,
              flip: c['flip'] == true,
              label: switch (c['label']) {
                [final num x, final num y] => (x.toDouble(), y.toDouble()),
                _ => null,
              },
              formula: c['formula'] as String?,
            ),
          },
          nextId: math.max(s.nextId, id + 1),
        );
      }
      return s._with(nextId: math.max(s.nextId, m['next'] as int));
    } on TypeError {
      throw const FormatException('The sketch is damaged');
    } on ArgumentError {
      throw const FormatException('The sketch is damaged');
    }
  }
}
