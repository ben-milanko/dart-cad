import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

typedef Pt = ({double x, double y});

double _dist(Pt a, Pt b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

/// A piece of an outline, from where the piece before it ended.
sealed class Piece {
  const Piece(this.to);
  final Pt to;
}

/// A line, or an arc when [bulge] isn't zero (as in a polyline).
class ArcPiece extends Piece {
  const ArcPiece(super.to, [this.bulge = 0]);
  final double bulge;
}

/// A cubic Bézier curve that is no arc.
class CurvePiece extends Piece {
  const CurvePiece(this.c1, this.c2, super.to);
  final Pt c1, c2;
}

/// One connected line of a path.
class Outline {
  Outline(this.start, {this.closed = false});

  final Pt start;
  final pieces = <Piece>[];
  bool closed;

  Pt get end => pieces.isEmpty ? start : pieces.last.to;

  Iterable<(Pt, Piece)> get spans sync* {
    var from = start;
    for (final p in pieces) {
      yield (from, p);
      from = p.to;
    }
  }

  /// Holds the outline; can be larger where it curves.
  CadBounds get bounds {
    final b = CadBounds()..add(start.x, start.y);
    for (final (from, p) in spans) {
      b.add(p.to.x, p.to.y);
      switch (p) {
        case ArcPiece(:final bulge):
          if (bulge == 0) break;
          // The circle's own extent when more than half of it shows, else
          // the box the arc's height adds to the chord.
          final reach = _dist(from, p.to) / 2 * math.max(1, bulge.abs());
          final mx = (from.x + p.to.x) / 2, my = (from.y + p.to.y) / 2;
          final k = 1 + bulge.abs();
          b
            ..add(mx - reach * k, my - reach * k)
            ..add(mx + reach * k, my + reach * k);
        case CurvePiece():
          b
            ..add(p.c1.x, p.c1.y)
            ..add(p.c2.x, p.c2.y);
      }
    }
    return b;
  }

  /// The outline as straight pieces. A closed one ends where it started.
  List<Pt> flatten() {
    final out = [start];
    for (final (from, p) in spans) {
      switch (p) {
        case ArcPiece(bulge: 0):
          out.add(p.to);
        case ArcPiece(:final bulge):
          final c = circleOf(from, p.to, bulge);
          final n = math.max(2, (c.sweep.abs() / (math.pi / 60)).ceil());
          for (var i = 1; i < n; i++) {
            final a = c.start + c.sweep * i / n;
            out.add((
              x: c.center.x + c.radius * math.cos(a),
              y: c.center.y + c.radius * math.sin(a),
            ));
          }
          out.add(p.to);
        case CurvePiece():
          const n = 16;
          for (var i = 1; i < n; i++) {
            out.add(_onCurve(from, p, i / n));
          }
          out.add(p.to);
      }
    }
    if (closed && _dist(out.first, out.last) > 0) out.add(out.first);
    return out;
  }
}

typedef ArcCircle = ({Pt center, double radius, double start, double sweep});

/// The circle an arc of a polyline lies on, and which part of it that is.
/// The sweep is negative clockwise.
ArcCircle circleOf(Pt a, Pt b, double bulge) {
  final chord = _dist(a, b);
  final radius = chord * (1 + bulge * bulge) / (4 * bulge.abs());
  // From the middle of the chord to the centre, to its left when positive.
  final off = chord * (1 - bulge * bulge) / (4 * bulge);
  final dx = (b.x - a.x) / chord, dy = (b.y - a.y) / chord;
  final c = (x: (a.x + b.x) / 2 - dy * off, y: (a.y + b.y) / 2 + dx * off);
  return (
    center: c,
    radius: radius,
    start: math.atan2(a.y - c.y, a.x - c.x),
    sweep: 4 * math.atan(bulge),
  );
}

Pt _onCurve(Pt from, CurvePiece p, double t) {
  final s = 1 - t;
  final a = s * s * s, b = 3 * s * s * t, c = 3 * s * t * t, d = t * t * t;
  return (
    x: a * from.x + b * p.c1.x + c * p.c2.x + d * p.to.x,
    y: a * from.y + b * p.c1.y + c * p.c2.y + d * p.to.y,
  );
}

/// The Bézier curve from [from] as a line or an arc where it is one within
/// [tolerance]: PDF has no arcs, so drawings' arcs arrive as curves.
Piece curveOrArc(Pt from, Pt c1, Pt c2, Pt to, double tolerance) {
  final curve = CurvePiece(c1, c2, to);
  final chord = _dist(from, to);
  if (chord <= tolerance) return curve;
  final dx = (to.x - from.x) / chord, dy = (to.y - from.y) / chord;
  double right(Pt p) => (p.x - from.x) * dy - (p.y - from.y) * dx;
  double along(Pt p) => (p.x - from.x) * dx + (p.y - from.y) * dy;

  // How far off the line a curve gets is at most 3/4 of its handles'.
  if (right(c1).abs() < tolerance / 10 && right(c2).abs() < tolerance / 10) {
    final inside = [
      along(c1),
      along(c2),
    ].every((v) => v >= -tolerance && v <= chord + tolerance);
    return inside ? ArcPiece(to) : curve;
  }
  final mid = _onCurve(from, curve, 0.5);
  final bulge = 2 * right(mid) / chord;
  // An arc leans neither way, and one curve can't follow much over half a
  // turn.
  if (bulge == 0 || bulge.abs() > 1.2) return curve;
  final circle = circleOf(from, to, bulge);
  for (final t in const [0.125, 0.25, 0.375, 0.5, 0.625, 0.75, 0.875]) {
    final off = _dist(_onCurve(from, curve, t), circle.center) - circle.radius;
    if (off.abs() > math.max(tolerance, circle.radius * 1e-3)) return curve;
  }
  // Both handles lie on the outside of the arc, along its ends' tangents.
  // Without this a small curve of any shape would pass.
  final lean = (right(c1) - right(c2)).abs();
  if (lean > math.max(tolerance, right(mid).abs() * 0.05)) return curve;
  return ArcPiece(to, bulge);
}

/// Replaces runs of short lines along a circle with arcs, as plotters break
/// arcs up.
void findArcs(Outline o, double tolerance) {
  const fewest = 6, sharpest = math.pi / 8;
  if (o.pieces.length < fewest) return;
  final pts = [o.start, for (final p in o.pieces) p.to];
  bool line(int i) => switch (o.pieces[i]) {
    ArcPiece(bulge: 0) => true,
    _ => false,
  };
  final out = <Piece>[];
  var i = 0;
  while (i < o.pieces.length) {
    var n = 0;
    ({Pt center, double radius, double turn})? on;
    if (i + fewest <= o.pieces.length && line(i) && line(i + 1)) {
      on = _through(pts[i], pts[i + 1], pts[i + 2]);
      // A regular polygon isn't a circle.
      if (on != null && on.turn.abs() > sharpest) on = null;
    }
    if (on != null) {
      n = 2;
      final first = _dist(pts[i], pts[i + 1]);
      var turned = on.turn * 2;
      while (i + n < o.pieces.length && line(i + n)) {
        final a = pts[i + n], b = pts[i + n + 1];
        final step = _dist(a, b);
        // Only the last piece of an arc is shorter than the others.
        final short = step < first * 0.9;
        if (step > first * 1.1 || step == 0) break;
        // As the arc grows its circle gets clearer.
        final from = pts[i], half = pts[i + (n + 1) ~/ 2];
        final c = _through(from, half, b) ?? on!;
        if (c.turn.sign != on!.turn.sign) break;
        final next = turned + on.turn.sign * step / c.radius;
        if (next.abs() > 2 * math.pi + 0.01) break;
        final mid = (x: (a.x + b.x) / 2, y: (a.y + b.y) / 2);
        final sagitta = step * step / (8 * c.radius);
        if ((_dist(a, c.center) - c.radius).abs() > tolerance ||
            (_dist(b, c.center) - c.radius).abs() > tolerance ||
            (_dist(mid, c.center) + sagitta - c.radius).abs() > tolerance) {
          break;
        }
        on = (center: c.center, radius: c.radius, turn: on.turn);
        turned = next;
        n++;
        if (short) break;
      }
      // Every point on it, now that the circle is known.
      final circle = on!;
      final all = Iterable<int>.generate(n + 1).every(
        (k) =>
            (_dist(pts[i + k], circle.center) - circle.radius).abs() <=
            tolerance,
      );
      // Straight lines with rounded corners look like huge circles.
      final height =
          on.radius * (1 - math.cos(math.min(math.pi, turned.abs()) / 2));
      if (n < fewest || !all || height < tolerance * 4) n = 0;
    }
    if (n == 0) {
      out.add(o.pieces[i++]);
      continue;
    }
    // In halves, as a polyline's arc can't be a full circle.
    final half = n ~/ 2;
    for (final (a, b) in [(i, i + half), (i + half, i + n)]) {
      var sweep = 0.0;
      for (var k = a; k < b; k++) {
        sweep +=
            2 *
            math.asin(
              math.min(1, _dist(pts[k], pts[k + 1]) / (2 * on!.radius)),
            );
      }
      out.add(ArcPiece(pts[b], on!.turn.sign * math.tan(sweep / 4)));
    }
    i += n;
  }
  o.pieces
    ..clear()
    ..addAll(out);
}

/// The circle through three points in a row, and the turn between them;
/// null when that is too sharp for a broken up arc, or none.
({Pt center, double radius, double turn})? _through(Pt a, Pt b, Pt c) {
  final d = 2 * ((b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x));
  if (d == 0) return null;
  final b2 = (b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y);
  final c2 = (c.x - a.x) * (c.x - a.x) + (c.y - a.y) * (c.y - a.y);
  final x = ((c.y - a.y) * b2 - (b.y - a.y) * c2) / d;
  final y = ((b.x - a.x) * c2 - (c.x - a.x) * b2) / d;
  final radius = math.sqrt(x * x + y * y);
  if (!radius.isFinite || radius == 0) return null;
  final turn = _dist(a, b) / radius;
  return (
    center: (x: a.x + x, y: a.y + y),
    radius: radius,
    turn: d.sign * turn,
  );
}

/// A closed outline of four curves as the ellipse it is, or null.
CadEllipse? ellipseOf(Outline o, CadEntityProps props, double tolerance) {
  if (o.pieces.length != 4 || o.pieces.any((p) => p is! CurvePiece)) {
    return null;
  }
  if (_dist(o.start, o.end) > tolerance) return null;
  final q = [o.start, for (final p in o.pieces.take(3)) p.to];
  final c = (x: (q[0].x + q[2].x) / 2, y: (q[0].y + q[2].y) / 2);
  bool near(Pt a, double x, double y) =>
      _dist(a, (x: x, y: y)) <= tolerance * 3;
  if (!near(c, (q[1].x + q[3].x) / 2, (q[1].y + q[3].y) / 2)) return null;
  // The handles of a quarter are this part of the other half axis.
  const k = 0.5522847498;
  for (final (i, (from, p)) in o.spans.indexed) {
    final next = q[(i + 1) % 4], curve = p as CurvePiece;
    if (!near(
          curve.c1,
          from.x + k * (next.x - c.x),
          from.y + k * (next.y - c.y),
        ) ||
        !near(
          curve.c2,
          next.x + k * (from.x - c.x),
          next.y + k * (from.y - c.y),
        )) {
      return null;
    }
  }
  // From conjugate half axes to the real ones.
  final u = (x: q[0].x - c.x, y: q[0].y - c.y);
  final v = (x: q[1].x - c.x, y: q[1].y - c.y);
  final t =
      math.atan2(
        2 * (u.x * v.x + u.y * v.y),
        u.x * u.x + u.y * u.y - v.x * v.x - v.y * v.y,
      ) /
      2;
  CadVec3 at(double a) => CadVec3(
    u.x * math.cos(a) + v.x * math.sin(a),
    u.y * math.cos(a) + v.y * math.sin(a),
  );
  var major = at(t), minor = at(t + math.pi / 2);
  if (minor.length > major.length) (major, minor) = (minor, major);
  if (major.length == 0 || minor.length < major.length * 1e-4) return null;
  return CadEllipse(
    props,
    center: CadVec3(c.x, c.y),
    majorAxis: major,
    ratio: minor.length / major.length,
  );
}

/// [o] drawn as a line, with [width] when a lineweight can't be that heavy.
Iterable<CadEntity> strokeOf(
  Outline o,
  CadEntityProps props,
  double tolerance, {
  double width = 0,
}) sync* {
  if (o.pieces.isEmpty) return;
  if (o.closed && _dist(o.start, o.end) > tolerance) {
    o.pieces.add(ArcPiece(o.start));
  }
  if (width == 0) {
    if (_wholeArc(o, props, tolerance) case final e?) {
      yield e;
      return;
    }
    if (ellipseOf(o, props, tolerance) case final e?) {
      yield e;
      return;
    }
  } else if (o.pieces.any((p) => p is CurvePiece)) {
    // Splines have no width.
    final pts = o.flatten();
    final flat = Outline(pts.first, closed: o.closed)
      ..pieces.addAll([for (final p in pts.skip(1)) ArcPiece(p)]);
    yield _polyline(flat.start, flat.pieces, props, flat.closed, width);
    return;
  }
  // Curves become splines, what is between them lines and polylines.
  var from = o.start;
  for (var i = 0; i < o.pieces.length;) {
    final curves = o.pieces[i] is CurvePiece;
    var j = i;
    while (j < o.pieces.length && (o.pieces[j] is CurvePiece) == curves) {
      j++;
    }
    final run = o.pieces.sublist(i, j);
    final all = run.length == o.pieces.length;
    if (curves) {
      yield _spline(from, run.cast(), props);
    } else if (run case [ArcPiece(bulge: 0, :final to)] when width == 0) {
      if (_dist(from, to) > 0) {
        yield CadLine(
          props,
          start: CadVec3(from.x, from.y),
          end: CadVec3(to.x, to.y),
        );
      }
    } else {
      final part = Outline(from)..pieces.addAll(run);
      yield (width == 0 && !all ? _wholeArc(part, props, tolerance) : null) ??
          _polyline(
            from,
            run,
            props,
            all && (o.closed || _dist(o.start, o.end) <= tolerance / 10),
            width,
          );
    }
    from = run.last.to;
    i = j;
  }
}

CadPolyline _polyline(
  Pt start,
  List<Piece> pieces,
  CadEntityProps props,
  bool closed,
  double width,
) {
  final v = verticesOf(start, pieces);
  // A closed polyline goes back to its first corner by itself.
  if (closed && v.length > 2) v.removeLast();
  return CadPolyline(
    props,
    vertices: v,
    closed: closed && v.length > 1,
    constantWidth: width,
  );
}

List<CadPolylineVertex> verticesOf(Pt start, List<Piece> pieces) {
  double bulge(int i) => switch (i < pieces.length ? pieces[i] : null) {
    ArcPiece(:final bulge) => bulge,
    _ => 0,
  };
  return [
    CadPolylineVertex(start.x, start.y, bulge: bulge(0)),
    for (final (i, p) in pieces.indexed)
      CadPolylineVertex(p.to.x, p.to.y, bulge: bulge(i + 1)),
  ];
}

/// The circle or arc that all of [o] lies on.
CadEntity? _wholeArc(Outline o, CadEntityProps props, double tolerance) {
  ArcCircle? whole;
  var sweep = 0.0;
  for (final (from, p) in o.spans) {
    if (p is! ArcPiece || p.bulge == 0) return null;
    if (_dist(from, p.to) == 0) return null;
    final c = circleOf(from, p.to, p.bulge);
    if (whole == null) {
      whole = c;
    } else {
      final slack = math.max(tolerance * 2, whole.radius * 2e-3);
      if (_dist(c.center, whole.center) > slack ||
          (c.radius - whole.radius).abs() > slack ||
          c.sweep.sign != whole.sweep.sign) {
        return null;
      }
      // The longest piece shows its circle best.
      if (c.sweep.abs() > whole.sweep.abs()) {
        whole = (
          center: c.center,
          radius: c.radius,
          start: whole.start,
          sweep: c.sweep,
        );
      }
    }
    sweep += c.sweep;
  }
  if (whole == null) return null;
  final center = CadVec3(whole.center.x, whole.center.y);
  if (_dist(o.start, o.end) <= tolerance && sweep.abs() > math.pi) {
    return CadCircle(props, center: center, radius: whole.radius);
  }
  if (sweep.abs() >= 2 * math.pi) return null;
  double angle(Pt p) {
    final a = math.atan2(p.y - center.y, p.x - center.x);
    return a < 0 ? a + 2 * math.pi : a;
  }

  final (from, to) = sweep > 0 ? (o.start, o.end) : (o.end, o.start);
  return CadArc(
    props,
    center: center,
    radius: whole.radius,
    startAngle: angle(from),
    endAngle: angle(to),
  );
}

CadSpline _spline(Pt start, List<CurvePiece> curves, CadEntityProps props) {
  CadVec3 v(Pt p) => CadVec3(p.x, p.y);
  return CadSpline(
    props,
    degree: 3,
    controlPoints: [
      v(start),
      for (final c in curves) ...[v(c.c1), v(c.c2), v(c.to)],
    ],
    knots: [
      0,
      for (var i = 0; i <= curves.length; i++) ...[
        for (var k = 0; k < 3; k++) i.toDouble(),
      ],
      curves.length.toDouble(),
    ],
  );
}

/// What of the page shows: inside a rectangle and every one of some shapes.
class ClipArea {
  const ClipArea(
    this.left,
    this.bottom,
    this.right,
    this.top, [
    this.shapes = const [],
  ]);

  final double left, bottom, right, top;

  /// Each some closed loops, of which every second one inside another is a
  /// hole.
  final List<List<List<Pt>>> shapes;

  bool get isEmpty => left >= right || bottom >= top;

  /// The part of this inside [loops] too.
  ClipArea within(List<List<Pt>> loops) {
    final b = CadBounds();
    for (final l in loops) {
      for (final p in l) {
        b.add(p.x, p.y);
      }
    }
    if (b.isEmpty) return ClipArea(left, bottom, left, bottom);
    return ClipArea(
      math.max(left, b.minX),
      math.max(bottom, b.minY),
      math.min(right, b.maxX),
      math.min(top, b.maxY),
      loops.length == 1 && _isBox(loops.single, b)
          ? shapes
          : [...shapes, loops],
    );
  }

  static bool _isBox(List<Pt> loop, CadBounds b) {
    final slack = 1e-6 * (b.width + b.height);
    bool near(double a, double b) => (a - b).abs() <= slack;
    if (loop.length > 5) return false;
    final corners = loop.every(
      (p) =>
          (near(p.x, b.minX) || near(p.x, b.maxX)) &&
          (near(p.y, b.minY) || near(p.y, b.maxY)),
    );
    var area = 0.0;
    for (final (i, p) in loop.indexed) {
      final q = loop[(i + 1) % loop.length];
      area += (p.x - b.minX) * (q.y - b.minY) - (q.x - b.minX) * (p.y - b.minY);
    }
    final box = b.width * b.height;
    return corners && (area.abs() / 2 - box).abs() <= box * 1e-6;
  }

  bool misses(CadBounds b) =>
      isEmpty ||
      b.maxX < left ||
      b.minX > right ||
      b.maxY < bottom ||
      b.minY > top;

  /// All of [b] shows.
  bool holds(CadBounds b) =>
      shapes.isEmpty &&
      b.minX >= left &&
      b.maxX <= right &&
      b.minY >= bottom &&
      b.maxY <= top;

  bool contains(double x, double y) =>
      x >= left &&
      x <= right &&
      y >= bottom &&
      y <= top &&
      shapes.every((s) => _inside(s, x, y));

  static bool _inside(List<List<Pt>> loops, double x, double y) {
    var inside = false;
    for (final l in loops) {
      for (var i = 0; i < l.length; i++) {
        final a = l[i], b = l[(i + 1) % l.length];
        if ((a.y > y) != (b.y > y) &&
            x < (b.x - a.x) * (y - a.y) / (b.y - a.y) + a.x) {
          inside = !inside;
        }
      }
    }
    return inside;
  }

  /// The pieces of the line along [pts] that show.
  List<List<Pt>> clipLine(List<Pt> pts) {
    final edges = [
      ((x: left, y: bottom), (x: right, y: bottom)),
      ((x: right, y: bottom), (x: right, y: top)),
      ((x: right, y: top), (x: left, y: top)),
      ((x: left, y: top), (x: left, y: bottom)),
      for (final s in shapes)
        for (final l in s)
          for (var i = 0; i < l.length; i++) (l[i], l[(i + 1) % l.length]),
    ];
    final out = <List<Pt>>[];
    List<Pt>? run;
    for (var i = 0; i + 1 < pts.length; i++) {
      final a = pts[i], b = pts[i + 1];
      Pt at(double t) => (x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t);
      final cuts = [0.0, 1.0];
      for (final (c, d) in edges) {
        final det = (b.x - a.x) * (d.y - c.y) - (b.y - a.y) * (d.x - c.x);
        if (det == 0) continue;
        final t = ((c.x - a.x) * (d.y - c.y) - (c.y - a.y) * (d.x - c.x)) / det;
        final u = ((c.x - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)) / det;
        if (t > 0 && t < 1 && u >= 0 && u <= 1) cuts.add(t);
      }
      cuts.sort();
      for (var k = 0; k + 1 < cuts.length; k++) {
        if (cuts[k + 1] - cuts[k] < 1e-12) continue;
        final m = at((cuts[k] + cuts[k + 1]) / 2);
        if (!contains(m.x, m.y)) {
          run = null;
          continue;
        }
        if (run == null) out.add(run = [at(cuts[k])]);
        run.add(at(cuts[k + 1]));
      }
    }
    return out;
  }

  /// The part of the area inside [loops] that shows, or null when a shape
  /// is too involved to say.
  List<List<Pt>>? clipFill(List<List<Pt>> loops) {
    var out = [
      for (final l in loops)
        _cut(l, [
          (x: left, y: bottom),
          (x: right, y: bottom),
          (x: right, y: top),
          (x: left, y: top),
        ]),
    ];
    for (final s in shapes) {
      final b = CadBounds();
      for (final l in s) {
        for (final p in l) {
          b.add(p.x, p.y);
        }
      }
      final convex = s.length == 1 ? _convex(s.single) : null;
      if (convex != null) {
        out = [for (final l in out) _cut(l, convex)];
      } else if (out.length == 1 &&
          [
            (b.minX, b.minY),
            (b.maxX, b.minY),
            (b.maxX, b.maxY),
            (b.minX, b.maxY),
          ].every((p) {
            // A box painted through the shape, just past or on its edge.
            final cx = (b.minX + b.maxX) / 2, cy = (b.minY + b.maxY) / 2;
            return _inside(
              out,
              p.$1 + (cx - p.$1) * 1e-3,
              p.$2 + (cy - p.$2) * 1e-3,
            );
          })) {
        out = s;
      } else {
        return null;
      }
    }
    return [
      for (final l in out)
        if (l.length > 2) l,
    ];
  }

  /// [loop] counter-clockwise when it is convex.
  static List<Pt>? _convex(List<Pt> loop) {
    final pts = <Pt>[
      for (final (i, p) in loop.indexed)
        if (_dist(p, loop[(i + 1) % loop.length]) > 0) p,
    ];
    if (pts.length < 3) return null;
    var sign = 0.0, turned = 0.0;
    for (var i = 0; i < pts.length; i++) {
      final a = pts[i], b = pts[(i + 1) % pts.length];
      final c = pts[(i + 2) % pts.length];
      final cross = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x);
      final dot = (b.x - a.x) * (c.x - b.x) + (b.y - a.y) * (c.y - b.y);
      turned += math.atan2(cross, dot);
      if (cross == 0) continue;
      if (sign == 0) sign = cross.sign;
      if (cross.sign != sign) return null;
    }
    // More than once round is a star.
    if (turned.abs() > 2 * math.pi + 0.1) return null;
    return sign < 0 ? pts.reversed.toList() : pts;
  }

  static List<Pt> _cut(List<Pt> loop, List<Pt> convex) {
    var out = loop;
    for (var i = 0; i < convex.length && out.isNotEmpty; i++) {
      final a = convex[i], b = convex[(i + 1) % convex.length];
      double side(Pt p) =>
          (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
      final next = <Pt>[];
      for (var k = 0; k < out.length; k++) {
        final p = out[k], q = out[(k + 1) % out.length];
        final sp = side(p), sq = side(q);
        if (sp >= 0) next.add(p);
        if ((sp > 0 && sq < 0) || (sp < 0 && sq > 0)) {
          final t = sp / (sp - sq);
          next.add((x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t));
        }
      }
      out = next;
    }
    return out;
  }
}
