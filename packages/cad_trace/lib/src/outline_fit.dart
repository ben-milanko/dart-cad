import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'solve.dart';

/// How measured points become lines and arcs.
class OutlineFitOptions {
  const OutlineFitOptions({
    this.tolerance = 0.2,
    this.blur = 0.2,
    this.roundTo = 0,
    this.square = true,
    this.noise = 0,
  });

  /// How far a line or arc may be from the points it stands for.
  final double tolerance;

  /// How near a corner points are too rounded off to say where the sides
  /// are.
  final double blur;

  /// Sizes come out as multiples of this; 0 leaves them as measured.
  final double roundTo;

  /// Whether lines that are nearly square to each other, or at 45 degrees,
  /// become so.
  final bool square;

  /// How far points are off typically, when that is known, as it is for
  /// those of a scan. The pieces are then those that explain all of the
  /// points best, and single ones that are further off make no difference.
  /// When it is 0, no point may be further off than [tolerance].
  final double noise;
}

/// A closed outline of lines and arcs made by [fitOutlines].
class FittedOutline {
  const FittedOutline(this.vertices, this.isHole, this.error, this.circle);

  /// The last joins the first. Arcs are bulges, as in [CadPolyline]. Holes
  /// run clockwise and outsides counter-clockwise.
  final List<CadPolylineVertex> vertices;
  final bool isHole;

  /// How far the points are from it, typically.
  final double error;

  /// Its centre and radius, when it is a whole circle.
  final ({Pt center, double radius})? circle;
}

/// A part's outlines, squared up: turned so that most sides run along X and
/// Y, with the lower left of the first one's extent at 0, 0.
class FittedPart {
  const FittedPart(this.outlines, this.angle, this.origin);

  /// The outside first, then the holes.
  final List<FittedOutline> outlines;

  /// Where the part was among the points given: turned by [angle], with its
  /// 0, 0 at [origin].
  final double angle;
  final Pt origin;

  /// A point of the outlines where the points given had it.
  Pt back(double x, double y) => (
    x: origin.x + x * math.cos(angle) - y * math.sin(angle),
    y: origin.y + x * math.sin(angle) + y * math.cos(angle),
  );
}

/// Finds the lines, arcs and circles that closed runs of points lie on.
/// [loops] are one part's: the outside, counter-clockwise, then its holes,
/// clockwise.
FittedPart fitOutlines(
  List<List<Pt>> loops, [
  OutlineFitOptions options = const OutlineFitOptions(),
]) {
  if (loops.isEmpty) return const FittedPart([], 0, (x: 0, y: 0));
  final rough = [for (final l in loops) _Fitter(l, options).run()];
  final angle = options.square ? _mainAngle(rough) : 0.0;
  // Turned by that, and moved to have the lower left at 0, 0.
  final c = math.cos(-angle), s = math.sin(-angle);
  final shapes = [for (final r in rough) r.turned(c, s)];
  if (options.square) {
    for (final shape in shapes) {
      shape.straighten(options);
    }
  }
  final corner = _corner(shapes.first);
  for (final shape in shapes) {
    shape.move(-corner.x, -corner.y);
  }
  _evenRadii(shapes, options);
  if (options.roundTo > 0) {
    for (final shape in shapes) {
      shape.round(options.roundTo);
    }
  }
  return FittedPart(
    [for (final (i, shape) in shapes.indexed) shape.finish(options, i > 0)],
    angle,
    (
      x: corner.x * math.cos(angle) - corner.y * math.sin(angle),
      y: corner.x * math.sin(angle) + corner.y * math.cos(angle),
    ),
  );
}

/// The direction most of the length of straight sides runs in, or square to,
/// from -45 to 45 degrees.
double _mainAngle(List<_Shape> shapes) {
  final lines = [
    for (final s in shapes)
      for (final p in s.pieces)
        if (p is _Line) p,
  ];
  if (lines.isEmpty) return 0;
  // The one with most others along or across it, so that a few slanting
  // sides don't turn the rest.
  double apart(_Line l, double a) {
    final d = (l.angle - a) % (math.pi / 2);
    return math.min(d, math.pi / 2 - d);
  }

  var best = 0.0, most = -1.0;
  for (final l in lines) {
    var sum = 0.0;
    for (final m in lines) {
      if (apart(m, l.angle) < 0.015) sum += m.length;
    }
    if (sum > most) (best, most) = (l.angle, sum);
  }
  var x = 0.0, y = 0.0;
  for (final l in lines) {
    if (apart(l, best) >= 0.015) continue;
    // Long lines tell the direction better by more than their length.
    final w = l.length * l.length;
    x += w * math.cos(4 * l.angle);
    y += w * math.sin(4 * l.angle);
  }
  return math.atan2(y, x) / 4;
}

Pt _corner(_Shape s) {
  if (s.circle case (:final center, :final radius)?) {
    return (x: center.x - radius, y: center.y - radius);
  }
  // Its sides along the axes say it best; the points themselves otherwise.
  var x = double.infinity, y = double.infinity;
  for (final p in s.points) {
    x = math.min(x, p.x);
    y = math.min(y, p.y);
  }
  final slack = 1.5 * s.slack;
  double? sideX, sideY;
  for (final p in s.pieces) {
    if (p is! _Line) continue;
    if (p.dx == 0 && (p.on.x - x).abs() < slack) {
      sideX = math.min(sideX ?? p.on.x, p.on.x);
    }
    if (p.dy == 0 && (p.on.y - y).abs() < slack) {
      sideY = math.min(sideY ?? p.on.y, p.on.y);
    }
  }
  return (x: sideX ?? x, y: sideY ?? y);
}

/// Gives rounds that are nearly the same size one size.
void _evenRadii(List<_Shape> shapes, OutlineFitOptions o) {
  for (final whole in [true, false]) {
    final all = [
      for (final s in shapes)
        if (whole) ...[
          if (s.circle != null) (s, null, s.circle!.radius, 1.0),
        ] else if (s.circle == null)
          for (final p in s.pieces)
            if (p is _Arc) (s, p, p.radius, p.weight),
    ]..sort((a, b) => a.$3.compareTo(b.$3));
    var from = 0;
    while (from < all.length) {
      var to = from + 1;
      // A short arc's radius is less certain than a hole's.
      double near(double r) =>
          whole ? o.tolerance / 2 : math.max(o.tolerance, r * 0.08);
      while (to < all.length &&
          all[to].$3 - all[from].$3 < near(all[from].$3)) {
        to++;
      }
      var sum = 0.0, weights = 0.0;
      for (final (_, _, r, w) in all.sublist(from, to)) {
        sum += r * w;
        weights += w;
      }
      final r = sum / weights;
      for (final (s, p, _, _) in all.sublist(from, to)) {
        if (p == null) {
          s.circle = (center: s.circle!.center, radius: r);
        } else {
          p.radius = r;
        }
      }
      from = to;
    }
  }
}

double _toNearest(double v, double step) => (v / step).roundToDouble() * step;

sealed class _Piece {
  _Piece(this.from, this.to);

  /// The first and last of the outline's points on it; [to] is less than
  /// [from] when it runs past the last point.
  int from, to;
}

class _Line extends _Piece {
  _Line(super.from, super.to, this.on, this.dx, this.dy, this.length);
  Pt on;

  /// The way the outline runs.
  double dx, dy;
  final double length;
  double get angle => math.atan2(dy, dx);

  /// Positive to the left.
  double off(Pt p) => (p.y - on.y) * dx - (p.x - on.x) * dy;
  Pt nearest(Pt p) {
    final t = (p.x - on.x) * dx + (p.y - on.y) * dy;
    return (x: on.x + dx * t, y: on.y + dy * t);
  }
}

class _Arc extends _Piece {
  _Arc(super.from, super.to, this.center, this.radius, this.left, this.weight);
  Pt center;
  double radius;

  /// Whether it turns left, counter-clockwise.
  final bool left;

  /// How well its points settle the radius.
  final double weight;

  Pt nearest(Pt p) {
    final d = distance(p, center);
    if (d == 0) return (x: center.x + radius, y: center.y);
    final by = radius / d;
    return (
      x: center.x + (p.x - center.x) * by,
      y: center.y + (p.y - center.y) * by,
    );
  }
}

class _Shape {
  _Shape(this.points, this.pieces, this.circle, this.slack);
  List<Pt> points;
  final List<_Piece> pieces;
  ({Pt center, double radius})? circle;
  final double slack;

  _Shape turned(double c, double s) {
    Pt turn(Pt p) => (x: p.x * c - p.y * s, y: p.x * s + p.y * c);
    points = [for (final p in points) turn(p)];
    if (circle case (:final center, :final radius)?) {
      circle = (center: turn(center), radius: radius);
    }
    for (final p in pieces) {
      switch (p) {
        case _Line():
          p.on = turn(p.on);
          final d = turn((x: p.dx, y: p.dy));
          p.dx = d.x;
          p.dy = d.y;
        case _Arc():
          p.center = turn(p.center);
      }
    }
    return this;
  }

  void move(double x, double y) {
    Pt moved(Pt p) => (x: p.x + x, y: p.y + y);
    points = [for (final p in points) moved(p)];
    if (circle case (:final center, :final radius)?) {
      circle = (center: moved(center), radius: radius);
    }
    for (final p in pieces) {
      switch (p) {
        case _Line():
          p.on = moved(p.on);
        case _Arc():
          p.center = moved(p.center);
      }
    }
  }

  /// Turns lines that are nearly along an axis, or at 45 degrees, to be so.
  void straighten(OutlineFitOptions o) {
    for (final p in pieces) {
      if (p is! _Line) continue;
      const step = math.pi / 4;
      final k = (p.angle / step).round();
      final off = (p.angle - k * step).abs();
      // By no more than the ends may move, and never far.
      if (off * p.length / 2 > o.tolerance) continue;
      // Noise turns short ones further.
      if (off > (o.noise * 2 / p.length).clamp(0.05, 0.3)) continue;
      const half = math.sqrt1_2;
      const ways = [
        (1.0, 0.0),
        (half, half),
        (0.0, 1.0),
        (-half, half),
        (-1.0, 0.0),
        (-half, -half),
        (0.0, -1.0),
        (half, -half),
      ];
      final (x, y) = ways[k % 8];
      p.dx = x;
      p.dy = y;
    }
  }

  void round(double step) {
    if (circle case (:final center, :final radius)?) {
      circle = (
        center: (x: _toNearest(center.x, step), y: _toNearest(center.y, step)),
        // Holes are named by their diameter.
        radius: math.max(step, _toNearest(radius * 2, step)) / 2,
      );
    }
    for (final p in pieces) {
      switch (p) {
        case _Line() when p.dx == 0:
          p.on = (x: _toNearest(p.on.x, step), y: p.on.y);
        case _Line() when p.dy == 0:
          p.on = (x: p.on.x, y: _toNearest(p.on.y, step));
        case _Line():
          break;
        case _Arc():
          p.radius = math.max(step, _toNearest(p.radius, step));
      }
    }
  }

  FittedOutline finish(OutlineFitOptions o, bool hole) {
    if (circle case (:final center, :final radius)?) {
      var sum = 0.0;
      for (final p in points) {
        sum += math.pow(distance(p, center) - radius, 2);
      }
      final bulge = hole ? -1.0 : 1.0;
      return FittedOutline(
        [
          CadPolylineVertex(center.x - radius, center.y, bulge: bulge),
          CadPolylineVertex(center.x + radius, center.y, bulge: bulge),
        ],
        hole,
        math.sqrt(sum / points.length),
        circle,
      );
    }
    final n = pieces.length;
    final touching = List.filled(n, false);
    for (var i = 0; i < n; i++) {
      touching[i] = _touch(pieces[i], pieces[(i + 1) % n], o);
    }
    for (var i = 0; i < n; i++) {
      if (pieces[i] case final _Arc a) {
        _settle(
          a,
          touching[(i + n - 1) % n] ? pieces[(i + n - 1) % n] : null,
          touching[i] ? pieces[(i + 1) % n] : null,
        );
      }
    }
    final corners = [
      for (var i = 0; i < n; i++)
        _meet(
          pieces[(i + n - 1) % n],
          pieces[i],
          touching[(i + n - 1) % n],
          points[pieces[i].from],
          o.noise > 0 ? o.blur * 4 : double.infinity,
        ),
    ];
    var sum = 0.0, count = 0;
    for (final p in pieces) {
      for (final i in _span(p, points.length)) {
        final q = points[i];
        sum += switch (p) {
          _Line() => math.pow(p.off(q), 2),
          _Arc() => math.pow(distance(q, p.center) - p.radius, 2),
        };
        count++;
      }
    }
    return FittedOutline(
      [
        for (var i = 0; i < n; i++)
          CadPolylineVertex(
            corners[i].x,
            corners[i].y,
            bulge: switch (pieces[i]) {
              _Line() => 0,
              final _Arc a => _bulge(a, corners[i], corners[(i + 1) % n]),
            },
          ),
      ],
      hole,
      math.sqrt(sum / math.max(1, count)),
      null,
    );
  }

  static double _bulge(_Arc a, Pt from, Pt to) {
    final start = math.atan2(from.y - a.center.y, from.x - a.center.x);
    final end = math.atan2(to.y - a.center.y, to.x - a.center.x);
    final turn = a.left
        ? (end - start) % (2 * math.pi)
        : -((start - end) % (2 * math.pi));
    return math.tan(turn / 4);
  }

  /// Whether two pieces run smoothly into each other.
  bool _touch(_Piece a, _Piece b, OutlineFitOptions o) {
    double off(_Line l, _Arc r) =>
        (l.off(r.center) - (r.left ? r.radius : -r.radius)).abs();
    final near = o.tolerance * 1.5;
    return switch ((a, b)) {
      (final _Line l, final _Arc r) =>
        off(l, r) < math.max(near, r.radius * .02),
      (final _Arc r, final _Line l) =>
        off(l, r) < math.max(near, r.radius * .02),
      (final _Arc p, final _Arc q) =>
        (distance(p.center, q.center) -
                    (p.left == q.left
                        ? (p.radius - q.radius).abs()
                        : p.radius + q.radius))
                .abs() <
            near,
      _ => false,
    };
  }

  /// Moves an arc to touch the lines it runs into.
  static void _settle(_Arc a, _Piece? before, _Piece? after) {
    final way = a.left ? a.radius : -a.radius;
    final lines = [if (before is _Line) before, if (after is _Line) after];
    if (lines.length == 2) {
      final l = lines[0], m = lines[1];
      final cross = l.dx * m.dy - l.dy * m.dx;
      if (cross.abs() > 0.02) {
        // Where the lines moved in by the radius cross.
        final p = (x: l.on.x - l.dy * way, y: l.on.y + l.dx * way);
        final q = (x: m.on.x - m.dy * way, y: m.on.y + m.dx * way);
        final t = ((q.x - p.x) * m.dy - (q.y - p.y) * m.dx) / cross;
        a.center = (x: p.x + l.dx * t, y: p.y + l.dy * t);
        return;
      }
      // A slot's end: the lines say how wide it is.
      final wide = l.off(m.on).abs() / 2;
      if ((wide - a.radius).abs() < a.radius * 0.2) {
        a.radius = wide;
        final on = l.nearest(a.center);
        final w = a.left ? wide : -wide;
        a.center = (x: on.x - l.dy * w, y: on.y + l.dx * w);
      }
      return;
    }
    if (lines.length == 1) {
      final l = lines.single, on = l.nearest(a.center);
      a.center = (x: on.x - l.dy * way, y: on.y + l.dx * way);
    }
  }

  /// [near] is where the points go over from one to the other. When they
  /// meet further than [most] from there, they hardly do.
  static Pt _meet(_Piece a, _Piece b, bool touching, Pt near, double most) {
    Pt middle() {
      final p = switch (a) {
        _Line() => a.nearest(near),
        _Arc() => a.nearest(near),
      };
      final q = switch (b) {
        _Line() => b.nearest(near),
        _Arc() => b.nearest(near),
      };
      return (x: (p.x + q.x) / 2, y: (p.y + q.y) / 2);
    }

    Pt nearer(Pt p, Pt q) => distance(p, near) <= distance(q, near) ? p : q;
    Pt? lineArc(_Line l, _Arc r) {
      final foot = l.nearest(r.center);
      if (touching) return foot;
      final d = distance(foot, r.center);
      if (d >= r.radius) return null;
      final h = math.sqrt(r.radius * r.radius - d * d);
      return nearer(
        (x: foot.x + l.dx * h, y: foot.y + l.dy * h),
        (x: foot.x - l.dx * h, y: foot.y - l.dy * h),
      );
    }

    return switch ((a, b)) {
          (final _Line l, final _Line m) => () {
            final cross = l.dx * m.dy - l.dy * m.dx;
            if (cross.abs() < 1e-3) return null;
            final t =
                ((m.on.x - l.on.x) * m.dy - (m.on.y - l.on.y) * m.dx) / cross;
            final p = (x: l.on.x + l.dx * t, y: l.on.y + l.dy * t);
            return distance(p, near) > most ? null : p;
          }(),
          (final _Line l, final _Arc r) => lineArc(l, r),
          (final _Arc r, final _Line l) => lineArc(l, r),
          (final _Arc p, final _Arc q) => () {
            final d = distance(p.center, q.center);
            if (touching || d < 1e-9) return null;
            final x =
                (d * d + p.radius * p.radius - q.radius * q.radius) / (2 * d);
            final h2 = p.radius * p.radius - x * x;
            if (h2 <= 0) return null;
            final h = math.sqrt(h2);
            final ux = (q.center.x - p.center.x) / d;
            final uy = (q.center.y - p.center.y) / d;
            final m = (x: p.center.x + ux * x, y: p.center.y + uy * x);
            return nearer(
              (x: m.x - uy * h, y: m.y + ux * h),
              (x: m.x + uy * h, y: m.y - ux * h),
            );
          }(),
        } ??
        middle();
  }
}

/// A line or arc along part of an open run of points.
class StrokePiece {
  StrokePiece(this.points, this.line, this.circle);

  /// Those it stands for, in order.
  final List<Pt> points;

  /// A point on it and its direction, or null for an arc.
  final ({Pt on, double dx, double dy})? line;
  final ({Pt center, double radius})? circle;

  /// How far [p] is from it, were it to run on.
  double off(Pt p) => switch ((line, circle)) {
    (final l?, _) => ((p.x - l.on.x) * l.dy - (p.y - l.on.y) * l.dx).abs(),
    (_, final c?) => (distance(p, c.center) - c.radius).abs(),
    _ => double.infinity,
  };

  /// The place on it nearest to [p].
  Pt nearest(Pt p) {
    if (line case final l?) {
      final t = (p.x - l.on.x) * l.dx + (p.y - l.on.y) * l.dy;
      return (x: l.on.x + l.dx * t, y: l.on.y + l.dy * t);
    }
    final c = circle!, d = math.max(distance(p, c.center), 1e-9);
    return (
      x: c.center.x + (p.x - c.center.x) * c.radius / d,
      y: c.center.y + (p.y - c.center.y) * c.radius / d,
    );
  }
}

/// The circle through points that go all the way round, or null.
({Pt center, double radius})? fitCircle(List<Pt> points) => _circleOn(points);

/// Splits an open run of points into the lines and arcs it lies on.
List<StrokePiece> fitStroke(List<Pt> points, OutlineFitOptions options) {
  if (points.length < 2) return const [];
  final fitter = _Fitter(points, options);
  return [
    for (final p in fitter._split(fitter._openBreakpoints()))
      _strokePiece(points, p),
  ];
}

/// The same for a run that closes, without its first point at the end again.
/// The last piece meets the first.
List<StrokePiece> fitLoop(List<Pt> points, OutlineFitOptions options) => [
  for (final p in _Fitter(points, options).run().pieces)
    _strokePiece(points, p),
];

StrokePiece _strokePiece(List<Pt> points, _Piece p) => StrokePiece(
  [for (final i in _span(p, points.length)) points[i]],
  p is _Line ? (on: p.on, dx: p.dx, dy: p.dy) : null,
  p is _Arc ? (center: p.center, radius: p.radius) : null,
);

Iterable<int> _span(_Piece p, int n) sync* {
  final count = (p.to - p.from + n) % n;
  for (var i = 0; i <= count; i++) {
    yield (p.from + i) % n;
  }
}

/// Solves a 3x3 linear system with partial pivoting, matching [solveLinear].
(double, double, double)? _solve3(
  double a00,
  double a01,
  double a02,
  double a10,
  double a11,
  double a12,
  double a20,
  double a21,
  double a22,
  double b0,
  double b1,
  double b2,
) {
  // Column 0 pivot.
  var p0 = a00.abs(), p1 = a10.abs(), p2 = a20.abs();
  if (p1 > p0 && p1 >= p2) {
    var t = a00;
    a00 = a10;
    a10 = t;
    t = a01;
    a01 = a11;
    a11 = t;
    t = a02;
    a02 = a12;
    a12 = t;
    t = b0;
    b0 = b1;
    b1 = t;
  } else if (p2 > p0) {
    var t = a00;
    a00 = a20;
    a20 = t;
    t = a01;
    a01 = a21;
    a21 = t;
    t = a02;
    a02 = a22;
    a22 = t;
    t = b0;
    b0 = b2;
    b2 = t;
  }
  if (a00.abs() < 1e-14) return null;
  final f10 = a10 / a00;
  if (f10 != 0) {
    a11 -= f10 * a01;
    a12 -= f10 * a02;
    b1 -= f10 * b0;
  }
  final f20 = a20 / a00;
  if (f20 != 0) {
    a21 -= f20 * a01;
    a22 -= f20 * a02;
    b2 -= f20 * b0;
  }
  // Column 1 pivot.
  if (a21.abs() > a11.abs()) {
    var t = a11;
    a11 = a21;
    a21 = t;
    t = a12;
    a12 = a22;
    a22 = t;
    t = b1;
    b1 = b2;
    b2 = t;
  }
  if (a11.abs() < 1e-14) return null;
  final f21 = a21 / a11;
  if (f21 != 0) {
    a22 -= f21 * a12;
    b2 -= f21 * b1;
  }
  if (a22.abs() < 1e-14) return null;
  final x2 = b2 / a22;
  final x1 = (b1 - a12 * x2) / a11;
  final x0 = (b0 - a01 * x1 - a02 * x2) / a00;
  return (x0, x1, x2);
}

/// A circle fitted to points, by making small what their distances from it
/// miss by.
({Pt center, double radius})? _circleOn(List<Pt> points) {
  final n = points.length;
  if (n < 3) return null;
  final invN = 1.0 / n;
  var mx = 0.0, my = 0.0;
  for (var i = 0; i < n; i++) {
    mx += points[i].x;
    my += points[i].y;
  }
  mx *= invN;
  my *= invN;
  // A first guess with squares of distances, which can be solved outright.
  var xx = 0.0, xy = 0.0, yy = 0.0, xz = 0.0, yz = 0.0, zz = 0.0;
  for (var i = 0; i < n; i++) {
    final p = points[i];
    final x = p.x - mx, y = p.y - my, z = x * x + y * y;
    xx += x * x;
    xy += x * y;
    yy += y * y;
    xz += x * z;
    yz += y * z;
    zz += z;
  }
  final d = 2 * (xx * yy - xy * xy);
  if (d.abs() < 1e-12) return null;
  var cx = (xz * yy - yz * xy) / d, cy = (yz * xx - xz * xy) / d;
  var r = math.sqrt(cx * cx + cy * cy + zz * invN);
  for (var round = 0; round < 8; round++) {
    var a00 = 0.0, a01 = 0.0, a02 = 0.0, a11 = 0.0, a12 = 0.0, a22 = 0.0;
    var b0 = 0.0, b1 = 0.0, b2 = 0.0;
    final ox = mx + cx, oy = my + cy;
    for (var i = 0; i < n; i++) {
      final p = points[i];
      final x = p.x - ox, y = p.y - oy;
      final l = math.sqrt(x * x + y * y);
      if (l == 0) continue;
      final invL = -1.0 / l;
      final j0 = x * invL, j1 = y * invL;
      final e = l - r;
      a00 += j0 * j0;
      a01 += j0 * j1;
      a02 -= j0;
      a11 += j1 * j1;
      a12 -= j1;
      a22 += 1.0;
      b0 -= j0 * e;
      b1 -= j1 * e;
      b2 += e;
    }
    final s = _solve3(a00, a01, a02, a01, a11, a12, a02, a12, a22, b0, b1, b2);
    if (s == null) break;
    final (s0, s1, s2) = s;
    cx += s0;
    cy += s1;
    r += s2;
    if (s0.abs() < 1e-9 && s1.abs() < 1e-9 && s2.abs() < 1e-9) break;
  }
  if (!r.isFinite || r <= 0) return null;
  return (center: (x: cx + mx, y: cy + my), radius: r);
}

({Pt center, double radius})? _circleOnBuf(
  Float64List px,
  Float64List py,
  int n,
) {
  if (n < 3) return null;
  final invN = 1.0 / n;
  var mx = 0.0, my = 0.0;
  for (var i = 0; i < n; i++) {
    mx += px[i];
    my += py[i];
  }
  mx *= invN;
  my *= invN;
  var xx = 0.0, xy = 0.0, yy = 0.0, xz = 0.0, yz = 0.0, zz = 0.0;
  for (var i = 0; i < n; i++) {
    final x = px[i] - mx, y = py[i] - my, z = x * x + y * y;
    xx += x * x;
    xy += x * y;
    yy += y * y;
    xz += x * z;
    yz += y * z;
    zz += z;
  }
  final d = 2 * (xx * yy - xy * xy);
  if (d.abs() < 1e-12) return null;
  var cx = (xz * yy - yz * xy) / d, cy = (yz * xx - xz * xy) / d;
  var r = math.sqrt(cx * cx + cy * cy + zz * invN);
  for (var round = 0; round < 8; round++) {
    var a00 = 0.0, a01 = 0.0, a02 = 0.0, a11 = 0.0, a12 = 0.0, a22 = 0.0;
    var b0 = 0.0, b1 = 0.0, b2 = 0.0;
    final ox = mx + cx, oy = my + cy;
    for (var i = 0; i < n; i++) {
      final x = px[i] - ox, y = py[i] - oy;
      final l = math.sqrt(x * x + y * y);
      if (l == 0) continue;
      final invL = -1.0 / l;
      final j0 = x * invL, j1 = y * invL;
      final e = l - r;
      a00 += j0 * j0;
      a01 += j0 * j1;
      a02 -= j0;
      a11 += j1 * j1;
      a12 -= j1;
      a22 += 1.0;
      b0 -= j0 * e;
      b1 -= j1 * e;
      b2 += e;
    }
    final s = _solve3(a00, a01, a02, a01, a11, a12, a02, a12, a22, b0, b1, b2);
    if (s == null) break;
    final (s0, s1, s2) = s;
    cx += s0;
    cy += s1;
    r += s2;
    if (s0.abs() < 1e-9 && s1.abs() < 1e-9 && s2.abs() < 1e-9) break;
  }
  if (!r.isFinite || r <= 0) return null;
  return (center: (x: cx + mx, y: cy + my), radius: r);
}

/// Splits one closed run of points into lines and arcs.
class _Fitter {
  _Fitter(this.points, this.o)
    : n = points.length,
      _px = Float64List(points.length * 2),
      _py = Float64List(points.length * 2) {
    for (var i = 0; i < n; i++) {
      final p = points[i];
      _px[i] = _px[i + n] = p.x;
      _py[i] = _py[i + n] = p.y;
    }
  }
  final List<Pt> points;
  final OutlineFitOptions o;
  final int n;
  final Float64List _px, _py;
  var _sx = Float64List(128);
  var _sy = Float64List(128);

  /// How far along the outline each point is, twice round.
  late final along = () {
    final out = Float64List(2 * n + 1);
    final px = _px, py = _py;
    for (var i = 0; i < 2 * n; i++) {
      final next = i + 1 < 2 * n ? i + 1 : 0;
      final dx = px[next] - px[i], dy = py[next] - py[i];
      out[i + 1] = out[i] + math.sqrt(dx * dx + dy * dy);
    }
    return out;
  }();

  _Shape run() {
    if (o.noise > 0 && n > 12) {
      final (pieces, circle) = _Steady(this).run();
      return _Shape(points, pieces, circle, o.tolerance);
    }
    if (_circleOn(points) case final c?) {
      // A small many-sided hole would pass for a circle at the tolerance,
      // and so would a small circle for a square if it were less.
      final off = [
        for (final p in points) (distance(p, c.center) - c.radius).abs(),
      ]..sort();
      final most = math.min(o.tolerance, math.max(c.radius * 0.08, 0.02));
      if (off[(off.length * 0.95).floor()] < most) {
        return _Shape(points, [], c, o.tolerance);
      }
    }
    // Pieces can't run over the start, so once it is known where they meet,
    // they are found again from there: a sharp corner if there is one.
    final rough = _merge(_split(_breakpoints(null)));
    var start = rough.first.from, sharpest = -1.0;
    for (var i = 0; i < rough.length; i++) {
      final a = rough[(i + rough.length - 1) % rough.length], b = rough[i];
      final sharp = a is _Line && b is _Line
          ? 1 + (a.dx * b.dy - a.dy * b.dx).abs()
          // Far from the first start, which may have spoilt those near it.
          : distance(points[b.from], points[rough.first.from]) / along[n];
      if (sharp > sharpest) (start, sharpest) = (b.from, sharp);
    }
    final pieces = _share(_merge(_split(_breakpoints(start))));
    return _Shape(points, pieces, null, o.tolerance);
  }

  /// The points where a piece may end: enough that straight lines between
  /// them stay near all the points. From [start], or the end of the shape.
  List<int> _breakpoints(int? start) {
    // The farthest two apart are on corners or the ends of round parts.
    int farthest(int from) {
      var best = from, most = -1.0;
      for (var i = 0; i < n; i++) {
        final d = distance(points[i], points[from]);
        if (d > most) (best, most) = (i, d);
      }
      return best;
    }

    final a = start ?? farthest(0), b = farthest(a);
    final m = b > a ? b : b + n;
    return _divided([a, m, a + n]);
  }

  /// The same for points that don't close.
  List<int> _openBreakpoints() => _divided([0, n - 1]);

  /// [ends] and what is needed between them.
  List<int> _divided(List<int> ends) {
    final px = _px, py = _py;
    final len2 = 2 * n;
    var fine = o.tolerance / 4;
    while (true) {
      final out = <int>[ends.first];
      void divide(int i, int j) {
        // Indexes may run past the end.
        final pi = i < len2 ? i : i % n;
        final pj = j < len2 ? j : j % n;
        final x0 = px[pi], y0 = py[pi];
        final x1 = px[pj], y1 = py[pj];
        final dx = x1 - x0, dy = y1 - y0;
        final long = math.sqrt(dx * dx + dy * dy);
        var best = -1;
        if (long < 1e-9) {
          var most2 = fine * fine;
          for (var k = i + 1; k < j; k++) {
            final pk = k < len2 ? k : k % n;
            final rx = px[pk] - x0, ry = py[pk] - y0;
            final d2 = rx * rx + ry * ry;
            if (d2 > most2) {
              best = k;
              most2 = d2;
            }
          }
        } else {
          var mostLong = fine * long;
          for (var k = i + 1; k < j; k++) {
            final pk = k < len2 ? k : k % n;
            final cross = (dx * (py[pk] - y0) - dy * (px[pk] - x0)).abs();
            if (cross > mostLong) {
              best = k;
              mostLong = cross;
            }
          }
        }
        if (best < 0) {
          out.add(j);
        } else {
          divide(i, best);
          divide(best, j);
        }
      }

      for (var i = 1; i < ends.length; i++) {
        divide(ends[i - 1], ends[i]);
      }
      if (out.length <= 400) return out;
      fine *= 1.5;
    }
  }

  /// The fewest pieces that stay near the points.
  List<_Piece> _split(List<int> at) {
    final m = at.length;
    final cost = List.filled(m, double.infinity)..[0] = 0;
    final from = List.filled(m, 0);
    final what = List<_Piece?>.filled(m, null);
    for (var j = 1; j < m; j++) {
      var misses = 0;
      for (var i = j - 1; i >= 0; i--) {
        final fit =
            _piece(at[i], at[j]) ?? (i == j - 1 ? _chord(at[i], at[j]) : null);
        if (fit == null) {
          // Once nothing fits, longer runs seldom do.
          if (++misses > 12) break;
          continue;
        }
        misses = 0;
        final (piece, worst) = fit;
        final c =
            cost[i] + (piece is _Line ? 1 : 1.5) + 0.6 * worst / o.tolerance;
        if (c < cost[j]) {
          cost[j] = c;
          from[j] = i;
          what[j] = piece;
        }
      }
    }
    final out = <_Piece>[];
    for (var j = m - 1; j > 0; j = from[j]) {
      out.add(what[j]!);
    }
    return out.reversed.toList();
  }

  /// Straight across, where nothing fits but there is nowhere to divide.
  (_Piece, double) _chord(int i, int j) {
    final p = points[i % n], q = points[j % n];
    final d = math.max(distance(p, q), 1e-12);
    return (
      _Line(i % n, j % n, p, (q.x - p.x) / d, (q.y - p.y) / d, d),
      o.tolerance,
    );
  }

  /// The line or arc from point [i] to [j], counted on past the end, and how
  /// far from it a point is at most. Null when neither is near enough.
  (_Piece, double)? _piece(int i, int j) {
    final al = along;
    final ai = al[i], aj = al[j];
    final long = aj - ai;
    final trim = math.min(o.blur, long * 0.2);
    var a = i, b = j;
    while (a < j - 1 && al[a] - ai < trim) {
      a++;
    }
    while (b > a + 1 && aj - al[b] < trim) {
      b--;
    }
    // A sample is as good as all of a long run.
    final step = math.max(1, (b - a) ~/ 60);
    final px = _px, py = _py;
    final len2 = 2 * n;
    final cap = (b - a) ~/ step + 2;
    if (cap > _sx.length) {
      _sx = Float64List(cap);
      _sy = Float64List(cap);
    }
    final sx = _sx, sy = _sy;
    var m = 0;
    var sumX = 0.0, sumY = 0.0;
    for (var k = a; k <= b; k += step) {
      final pk = k < len2 ? k : k % n;
      final x = px[pk], y = py[pk];
      sx[m] = x;
      sy[m] = y;
      sumX += x;
      sumY += y;
      m++;
    }
    if (m < 2) {
      final pb = b < len2 ? b : b % n;
      final x = px[pb], y = py[pb];
      sx[m] = x;
      sy[m] = y;
      sumX += x;
      sumY += y;
      m++;
    }
    final invM = 1.0 / m;
    final mx = sumX * invM, my = sumY * invM;
    var xx = 0.0, xy = 0.0, yy = 0.0;
    for (var k = 0; k < m; k++) {
      final x = sx[k] - mx, y = sy[k] - my;
      xx += x * x;
      xy += x * y;
      yy += y * y;
    }
    final angle = math.atan2(2 * xy, xx - yy) * 0.5;
    var dx = math.cos(angle), dy = math.sin(angle);
    final pi = i < len2 ? i : i % n;
    final pj = j < len2 ? j : j % n;
    if ((px[pj] - px[pi]) * dx + (py[pj] - py[pi]) * dy < 0) {
      dx = -dx;
      dy = -dy;
    }
    var worst = 0.0;
    for (var k = 0; k < m; k++) {
      final d = ((sy[k] - my) * dx - (sx[k] - mx) * dy).abs();
      if (d > worst) worst = d;
    }
    final tol = o.tolerance;
    (_Piece, double)? makeStraight() => worst < tol
        ? (_Line(i % n, j % n, (x: mx, y: my), dx, dy, long), worst)
        : null;
    // Too short, or too nearly straight, to tell a radius.
    if (m < 5 || worst < tol / 3) return makeStraight();
    final c = _circleOnBuf(sx, sy, m);
    if (c == null) return makeStraight();
    final r = c.radius;
    // A corner that is only blurred isn't a round.
    if (r > 20 * long || r < o.blur * 1.5) return makeStraight();
    final cx = c.center.x, cy = c.center.y;
    // Quick annular-band rejection without sqrt or atan2.
    final maxOff = math.min(tol, r * 0.25);
    final lo = r - maxOff, hi = r + maxOff;
    final lo2 = lo > 0 ? lo * lo : 0.0, hi2 = hi * hi;
    for (var k = 0; k < m; k++) {
      final ex = sx[k] - cx, ey = sy[k] - cy;
      final d2 = ex * ex + ey * ey;
      if (d2 < lo2 || d2 > hi2) return makeStraight();
    }
    var off = 0.0, turn = 0.0;
    var ax = sx[0] - cx, ay = sy[0] - cy;
    off = (math.sqrt(ax * ax + ay * ay) - r).abs();
    for (var k = 1; k < m; k++) {
      final bx = sx[k] - cx, by = sy[k] - cy;
      final d = (math.sqrt(bx * bx + by * by) - r).abs();
      if (d > off) off = d;
      turn += math.atan2(ax * by - ay * bx, ax * bx + ay * by);
      ax = bx;
      ay = by;
    }
    if (off >= tol ||
        off > r * 0.25 ||
        turn.abs() > 1.95 * math.pi ||
        turn.abs() < 0.05) {
      return makeStraight();
    }
    if (worst < tol && worst < off * 2) return makeStraight();
    final arc = _Arc(
      i % n,
      j % n,
      c.center,
      r,
      turn > 0,
      long * math.pow(turn.abs(), 3),
    );
    return (arc, off);
  }

  /// Joins the last piece to the first where one runs on over the start, and
  /// any others that fit as one.
  List<_Piece> _merge(List<_Piece> pieces) {
    var i = pieces.length - 1;
    while (i >= 0 && pieces.length > 2) {
      final a = pieces[i], b = pieces[(i + 1) % pieces.length];
      if (a.runtimeType == b.runtimeType) {
        final to = b.to <= a.from ? b.to + n : b.to;
        final fit = _piece(a.from, to);
        if (fit != null && fit.$1.runtimeType == a.runtimeType) {
          pieces[i] = fit.$1;
          pieces.removeAt((i + 1) % pieces.length);
          i = math.min(i, pieces.length - 1);
          continue;
        }
      }
      i--;
    }
    return pieces;
  }

  /// Moves where pieces end to where the points go over from being nearer
  /// one to nearer the other.
  List<_Piece> _share(List<_Piece> pieces) {
    final m = pieces.length;
    if (m < 2) return pieces;
    double off(_Piece p, Pt q) => switch (p) {
      _Line() => p.off(q).abs(),
      _Arc() => (distance(q, p.center) - p.radius).abs(),
    };
    for (var round = 0; round < 6; round++) {
      var moved = false;
      final ends = [for (final p in pieces) p.from];
      for (var i = 0; i < m; i++) {
        final a = pieces[(i + m - 1) % m], b = pieces[i];
        // Not beyond the middle of either.
        final before = ((b.from - a.from + n) % n) ~/ 2;
        final after = ((b.to - b.from + n) % n) ~/ 2;
        var sum = 0.0, least = 0.0, best = 0;
        for (var k = 1; k <= after; k++) {
          final q = points[(b.from + k - 1) % n];
          sum += math.pow(off(a, q), 2) - math.pow(off(b, q), 2);
          if (sum < least) (least, best) = (sum, k);
        }
        sum = 0;
        for (var k = 1; k <= before; k++) {
          final q = points[(b.from - k + n) % n];
          sum += math.pow(off(b, q), 2) - math.pow(off(a, q), 2);
          if (sum < least) (least, best) = (sum, -k);
        }
        if (best != 0) {
          ends[i] = (b.from + best + n) % n;
          moved = true;
        }
      }
      if (!moved) break;
      final next = <_Piece>[];
      for (var i = 0; i < m; i++) {
        final from = ends[i], to = ends[(i + 1) % m];
        final fit = _piece(from, to <= from ? to + n : to);
        // One that no longer fits, or turns into the other kind, stays.
        if (fit == null || fit.$1.runtimeType != pieces[i].runtimeType) {
          return pieces;
        }
        next.add(fit.$1);
      }
      pieces = next;
    }
    return pieces;
  }
}

/// Splits a closed run of points with noise where that explains them best:
/// each piece costs something, and so does what points are off by.
class _Steady {
  _Steady(this.fitter) {
    final o = fitter.o;
    final long = fitter.along[fitter.n];
    step = math.max(o.blur / 3, long / 420);
    // Even distances, so that all of the outline counts the same.
    final count = math.max(12, (long / step).round());
    step = long / count;
    var k = 0;
    for (var i = 0; i < count; i++) {
      while (fitter.along[k + 1] <= i * step) {
        k++;
      }
      final p = fitter.points[k % fitter.n];
      final q = fitter.points[(k + 1) % fitter.n];
      final d = fitter.along[k + 1] - fitter.along[k];
      final t = d == 0 ? 0.0 : (i * step - fitter.along[k]) / d;
      points.add((x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t));
      index.add(k % fitter.n);
    }
  }

  final _Fitter fitter;
  late double step;
  final points = <Pt>[];

  /// Which of the fitter's points each is at.
  final index = <int>[];

  int get n => points.length;
  double get noise => fitter.o.noise;

  /// Neighbouring points are off together, so they say less than they are
  /// many.
  late final worth = math.min(1.0, step / (fitter.o.blur * 0.7));
  static const _line = 9.0, _arc = 16.0, _skipped = 3.0;

  (List<_Piece>, ({Pt center, double radius})?) run() {
    var (pieces, cost) = _from(0);
    // Again from a corner, since none can run over the start.
    var start = pieces.first.$1, sharpest = -1.0;
    for (var i = 0; i < pieces.length; i++) {
      final a = pieces[(i + pieces.length - 1) % pieces.length].$3;
      final (from, _, b) = pieces[i];
      if (i == 0 && pieces.length > 1) continue;
      final sharp = a is _Line && b is _Line
          ? 1 + (a.dx * b.dy - a.dy * b.dx).abs()
          : 0.0;
      if (sharp > sharpest) (start, sharpest) = (from, sharp);
    }
    (pieces, cost) = _from(start);
    if (_circleOn(points) case final c?) {
      var sum = 0.0;
      for (final p in points) {
        sum += math.pow((distance(p, c.center) - c.radius) / noise, 2);
      }
      // A circle is likelier than anything that is much like one.
      if (sum * worth <= cost + 4) return (const [], c);
    }
    return ([for (final p in pieces) p.$3], null);
  }

  /// The best pieces of a run that starts and ends at [start], each with
  /// its first and last point, and what they cost.
  (List<(int, int, _Piece)>, double) _from(int start) {
    // Sums of powers up to each point, from which anything between two is
    // fitted without going through them.
    final len = n + 2;
    final s0 = Float64List(len);
    final s1 = Float64List(len);
    final s2 = Float64List(len);
    final s3 = Float64List(len);
    final s4 = Float64List(len);
    final s5 = Float64List(len);
    final s6 = Float64List(len);
    final s7 = Float64List(len);
    final o = points[start];
    final ox = o.x, oy = o.y;
    for (var i = 0; i <= n; i++) {
      final idx = start + i;
      final p = points[idx < n ? idx : idx - n];
      final x = p.x - ox, y = p.y - oy;
      final xx = x * x, yy = y * y, z = xx + yy;
      s0[i + 1] = s0[i] + x;
      s1[i + 1] = s1[i] + y;
      s2[i + 1] = s2[i] + xx;
      s3[i + 1] = s3[i] + x * y;
      s4[i + 1] = s4[i] + yy;
      s5[i + 1] = s5[i] + x * z;
      s6[i + 1] = s6[i] + y * z;
      s7[i + 1] = s7[i] + z * z;
    }
    final invNoise2Worth = worth / (noise * noise);
    final blur = fitter.o.blur;
    final st = step;

    double offCost(int i, int j) {
      final m = j - i + 1.0;
      final invM = 1.0 / m;
      final j1 = j + 1;
      final mx = (s0[j1] - s0[i]) * invM;
      final my = (s1[j1] - s1[i]) * invM;
      final mxx = (s2[j1] - s2[i]) * invM;
      final myy = (s4[j1] - s4[i]) * invM;
      final xx = mxx - mx * mx;
      final xy = (s3[j1] - s3[i]) * invM - mx * my;
      final yy = myy - my * my;
      final diff = xx - yy;
      final disc = diff * diff * 0.25 + xy * xy;
      final least = (xx + yy) * 0.5 - (disc > 0 ? math.sqrt(disc) : 0.0);
      final line = (least > 0.0 ? least : 0.0) * m * invNoise2Worth + _line;
      final det = xx * yy - xy * xy;
      if (m < 5 || det < 1e-12) return line;
      final mz = mxx + myy;
      final xz = (s5[j1] - s5[i]) * invM - mx * mz;
      final yz = (s6[j1] - s6[i]) * invM - my * mz;
      final invDet = 1.0 / det;
      final a = (xz * yy - yz * xy) * invDet;
      final b = (yz * xx - xz * xy) * invDet;
      final zz = (s7[j1] - s7[i]) * invM - mz * mz;
      final cx = a * 0.5, cy = b * 0.5;
      final r2 = mz - a * mx - b * my + cx * cx + cy * cy;
      if (!(r2 > 0)) return line;
      final r = math.sqrt(r2);
      final turn = (j - i) * st / r;
      if (r < blur || turn < 0.3 || turn > 1.2 * math.pi) return line;
      final missRaw = zz - a * xz - b * yz;
      final miss = (missRaw > 0.0 ? missRaw : 0.0) / (4 * r2);
      final arc = miss * m * invNoise2Worth + _arc;
      return arc < line ? arc : line;
    }

    (double, bool) off(int i, int j) {
      final m = j - i + 1.0;
      final invM = 1.0 / m;
      final j1 = j + 1;
      final mx = (s0[j1] - s0[i]) * invM;
      final my = (s1[j1] - s1[i]) * invM;
      final mxx = (s2[j1] - s2[i]) * invM;
      final myy = (s4[j1] - s4[i]) * invM;
      final xx = mxx - mx * mx;
      final xy = (s3[j1] - s3[i]) * invM - mx * my;
      final yy = myy - my * my;
      final diff = xx - yy;
      final disc = diff * diff * 0.25 + xy * xy;
      final least = (xx + yy) * 0.5 - (disc > 0 ? math.sqrt(disc) : 0.0);
      final line = (least > 0.0 ? least : 0.0) * m * invNoise2Worth + _line;
      final det = xx * yy - xy * xy;
      if (m < 5 || det < 1e-12) return (line, false);
      final mz = mxx + myy;
      final xz = (s5[j1] - s5[i]) * invM - mx * mz;
      final yz = (s6[j1] - s6[i]) * invM - my * mz;
      final invDet = 1.0 / det;
      final a = (xz * yy - yz * xy) * invDet;
      final b = (yz * xx - xz * xy) * invDet;
      final zz = (s7[j1] - s7[i]) * invM - mz * mz;
      final cx = a * 0.5, cy = b * 0.5;
      final r2 = mz - a * mx - b * my + cx * cx + cy * cy;
      if (!(r2 > 0)) return (line, false);
      final r = math.sqrt(r2);
      final turn = (j - i) * st / r;
      if (r < blur || turn < 0.3 || turn > 1.2 * math.pi) return (line, false);
      final missRaw = zz - a * xz - b * yz;
      final miss = (missRaw > 0.0 ? missRaw : 0.0) / (4 * r2);
      final arc = miss * m * invNoise2Worth + _arc;
      return arc < line ? (arc, true) : (line, false);
    }

    final skip = math.max(1, (blur * 1.3 / st).round());
    final skipStep = 2 * _skipped * worth;
    final cost = Float64List(n + 1)..fillRange(1, n + 1, double.infinity);
    final from = Int32List(n + 1);
    for (var j = 1; j <= n; j++) {
      var bestJ = cost[j];
      var fromJ = 0;
      for (var i = 0; i < j; i++) {
        final ci = cost[i];
        if (ci + _line >= bestJ) continue;
        // Points at both ends that are rounded off are left out.
        final span = j - i;
        var kLim = (span - 2) >> 1;
        if (kLim > skip) kLim = skip;
        for (var k = 0; k <= kLim; k++) {
          final c = ci + offCost(i + k, j - k) + k * skipStep;
          if (c < bestJ) {
            bestJ = c;
            fromJ = i;
          }
        }
        if (span < 2 && ci + _line * 2 < bestJ) {
          bestJ = ci + _line * 2;
          fromJ = i;
        }
      }
      cost[j] = bestJ;
      from[j] = fromJ;
    }
    final out = <(int, int, _Piece)>[];
    for (var j = n; j > 0; j = from[j]) {
      final i = from[j];
      var best = double.infinity, cut = 0, arc = false;
      for (var k = 0; k <= skip && j - i - 2 * k >= 2; k++) {
        final (c, bent) = off(i + k, j - k);
        if (c + 2 * k * _skipped * worth < best) {
          (best, cut, arc) = (c + 2 * k * _skipped * worth, k, bent);
        }
      }
      final a = (start + i) % n, b = (start + j) % n;
      out.add((
        a,
        b,
        _piece(
          index[a],
          index[b],
          [for (var k = i + cut; k <= j - cut; k++) points[(start + k) % n]],
          arc,
          (j - i) * step,
        ),
      ));
    }
    return (out.reversed.toList(), cost[n]);
  }

  _Piece _piece(int from, int to, List<Pt> on, bool arc, double long) {
    if (arc) {
      if (_circleOn(on) case final c?) {
        var turn = 0.0;
        for (var i = 1; i < on.length; i++) {
          final ax = on[i - 1].x - c.center.x, ay = on[i - 1].y - c.center.y;
          final bx = on[i].x - c.center.x, by = on[i].y - c.center.y;
          turn += math.atan2(ax * by - ay * bx, ax * bx + ay * by);
        }
        final weight = long * math.pow(turn.abs(), 3);
        return _Arc(from, to, c.center, c.radius, turn > 0, weight);
      }
    }
    final fit = fitLine(on);
    final ahead =
        (on.last.x - on.first.x) * fit.dx + (on.last.y - on.first.y) * fit.dy;
    final way = ahead >= 0 ? 1 : -1;
    return _Line(from, to, fit.on, fit.dx * way, fit.dy * way, long);
  }
}
