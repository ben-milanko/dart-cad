import 'dart:math' as math;

import 'modify.dart';

/// Something a circle has to touch: a line or circle, and where it was
/// picked.
typedef CadTangent = (CadCurve curve, (double, double) pick);

/// The circle of [radius] that touches [a] and [b] (the Ttr option of
/// AutoCAD's CIRCLE). Lines count as endless and arcs as whole circles.
/// Of the circles that do, the one touching nearest to where the two were
/// picked; null when there is none.
({double x, double y, double r})? circleTangentTo(
  CadTangent a,
  CadTangent b,
  double radius,
) => radius <= 0
    ? null
    : _nearest([a, b], (x: 0, y: 0, r: 1, value: radius, square: false));

/// The circle that touches [a], [b] and [c], chosen as in
/// [circleTangentTo].
({double x, double y, double r})? circleTangentToThree(
  CadTangent a,
  CadTangent b,
  CadTangent c,
) => _nearest([a, b, c], null);

/// An equation in the centre and radius of the circle: x·X + y·Y + r·R, and
/// when [square] also X² + Y² − R², equals [value].
typedef _Equation = ({double x, double y, double r, double value, bool square});

({double x, double y, double r})? _nearest(
  List<CadTangent> tangents,
  _Equation? radius,
) {
  // Worked out from the first pick, as drawings can be far from 0,0.
  final (ox, oy) = tangents.first.$2;
  ({double x, double y, double r})? best;
  var bestScore = double.infinity;
  // Each is touched from one side or the other.
  for (var sides = 0; sides < 1 << tangents.length; sides++) {
    final equations = [
      for (final (i, (curve, _)) in tangents.indexed)
        _touching(curve, sides >> i & 1 == 0 ? 1 : -1, ox, oy),
      ?radius,
    ];
    for (final (x, y, r) in _solve(equations)) {
      if (r <= 1e-9) continue;
      final made = (x: x + ox, y: y + oy, r: r);
      var score = 0.0;
      for (final (i, (curve, pick)) in tangents.indexed) {
        final at = _touch(curve, sides >> i & 1 == 0, made);
        score += math.sqrt(
          math.pow(at.$1 - pick.$1, 2) + math.pow(at.$2 - pick.$2, 2),
        );
      }
      if (score < bestScore - 1e-9) {
        best = made;
        bestScore = score;
      }
    }
  }
  return best;
}

/// What a circle touching [curve] obeys: its centre is a radius to the left
/// ([side] 1) or right of a line, or as far from a circle's centre as both
/// radii together (1) or their difference.
_Equation _touching(CadCurve curve, int side, double ox, double oy) {
  switch (curve) {
    case CadSegment():
      final dx = curve.x1 - curve.x0, dy = curve.y1 - curve.y0;
      final l = math.sqrt(dx * dx + dy * dy);
      final nx = l == 0 ? 0.0 : -dy / l, ny = l == 0 ? 0.0 : dx / l;
      return (
        x: nx,
        y: ny,
        r: -side.toDouble(),
        value: nx * (curve.x0 - ox) + ny * (curve.y0 - oy),
        square: false,
      );
    case CadArcCurve():
      final cx = curve.cx - ox, cy = curve.cy - oy;
      return (
        x: -2 * cx,
        y: -2 * cy,
        r: -2 * side * curve.r,
        value: curve.r * curve.r - cx * cx - cy * cy,
        square: true,
      );
  }
}

/// Where [circle] touches [curve]; [outside] tells how for a circle.
(double, double) _touch(
  CadCurve curve,
  bool outside,
  ({double x, double y, double r}) circle,
) {
  switch (curve) {
    case CadSegment():
      final dx = curve.x1 - curve.x0, dy = curve.y1 - curve.y0;
      final t =
          ((circle.x - curve.x0) * dx + (circle.y - curve.y0) * dy) /
          (dx * dx + dy * dy);
      return (curve.x0 + dx * t, curve.y0 + dy * t);
    case CadArcCurve():
      final dx = circle.x - curve.cx, dy = circle.y - curve.cy;
      // A larger circle round this one touches it on the far side.
      final d =
          math.sqrt(dx * dx + dy * dy) *
          (!outside && circle.r > curve.r ? -1 : 1);
      return (curve.cx + dx / d * curve.r, curve.cy + dy / d * curve.r);
  }
}

/// The centres and radii that satisfy three equations.
Iterable<(double, double, double)> _solve(List<_Equation> equations) sync* {
  final squares = equations.where((e) => e.square).toList();
  // The difference of two with squares has none.
  final flat = [
    ...equations.where((e) => !e.square),
    for (final e in squares.skip(1))
      (
        x: e.x - squares.first.x,
        y: e.y - squares.first.y,
        r: e.r - squares.first.r,
        value: e.value - squares.first.value,
        square: false,
      ),
  ];
  final a = flat[0], b = flat[1];
  // The line where the first two planes meet: along (ux, uy, ur) from p.
  final ux = a.y * b.r - a.r * b.y;
  final uy = a.r * b.x - a.x * b.r;
  final ur = a.x * b.y - a.y * b.x;
  final uu = ux * ux + uy * uy + ur * ur;
  final sizeA = a.x * a.x + a.y * a.y + a.r * a.r;
  final sizeB = b.x * b.x + b.y * b.y + b.r * b.r;
  if (uu <= 1e-18 * sizeA * sizeB) return;
  // (value a · b − value b · a) × u / |u|²
  final wx = a.value * b.x - b.value * a.x;
  final wy = a.value * b.y - b.value * a.y;
  final wr = a.value * b.r - b.value * a.r;
  final px = (wy * ur - wr * uy) / uu;
  final py = (wr * ux - wx * ur) / uu;
  final pr = (wx * uy - wy * ux) / uu;
  (double, double, double) at(double t) =>
      (px + ux * t, py + uy * t, pr + ur * t);

  if (squares.isEmpty) {
    final c = flat[2];
    final along = c.x * ux + c.y * uy + c.r * ur;
    final sizeC = c.x * c.x + c.y * c.y + c.r * c.r;
    if (along * along <= 1e-18 * uu * sizeC) return;
    yield at((c.value - c.x * px - c.y * py - c.r * pr) / along);
    return;
  }
  final q = squares.first;
  final qa = ux * ux + uy * uy - ur * ur;
  final qb = 2 * (px * ux + py * uy - pr * ur) + q.x * ux + q.y * uy + q.r * ur;
  final qc =
      px * px + py * py - pr * pr + q.x * px + q.y * py + q.r * pr - q.value;
  if (qa.abs() <= 1e-12 * uu) {
    if (qb != 0) yield at(-qc / qb);
    return;
  }
  final d = qb * qb - 4 * qa * qc;
  // Just touching can come out slightly below 0.
  if (d < -1e-12 * qb * qb) return;
  final root = math.sqrt(math.max(0, d));
  yield at((-qb + root) / (2 * qa));
  yield at((-qb - root) / (2 * qa));
}
