import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'frame.dart';
import 'surface.dart';

/// The surface through the flat [curves], each run from its start to its end,
/// at [heights] above the [frame]'s XY plane, lowest first. Each level of it
/// is flat, and at v it is that high.
///
/// It runs straight from one to the next, of which there can only be two, or
/// when [smooth] as evenly as it can. It leaves the first or the last one
/// square to their planes if they are [upright].
SplineSurface surfaceThrough(
  Frame3 frame,
  List<BSpline> curves,
  List<double> heights, {
  bool smooth = true,
  (bool, bool) upright = (false, false),
}) {
  final (degree, knots, rows) = _alike(curves);
  final heavy = rows.any((r) => r.any((p) => (p.z - 1).abs() > 1e-15));
  final columns = [
    for (var i = 0; i < rows.first.length; i++)
      _column(
        [for (final r in rows) r[i]],
        heights,
        smooth: smooth,
        upright: upright,
        heavy: heavy,
      ),
  ];
  return SplineSurface(
    degree,
    knots,
    columns.first.degree,
    columns.first.knots,
    [
      for (final c in columns) [for (final p in c.poles) frame.movePoint(p)],
    ],
    heavy ? [for (final c in columns) c.weights!] : null,
  );
}

/// [curves] with the same degree and knots, from 0 to 1. Their poles are X
/// and Y times the weight, and the weight as Z.
///
/// Each is taken at another pace, so that both of its ends weigh 1. Sides
/// that meet there then go the same way. It is one pace for all of a curve:
/// if each stretch had its own, those between two outlines would meet at an
/// angle.
(int, List<double>, List<List<CadVec3>>) _alike(List<BSpline> curves) {
  final paces = [for (final c in curves) _Pace(c)];
  final degree = curves.map((c) => c.degree).reduce((a, b) => a > b ? a : b);
  final stops = <double>[];
  for (final t in [
    for (final (i, c) in curves.indexed)
      for (final s in c.stops) paces[i].place((s - c.from) / (c.to - c.from)),
  ]..sort()) {
    if (stops.isEmpty || t - stops.last > 1e-9) stops.add(t);
  }
  stops.last = 1;
  return (
    degree,
    [
      for (final (i, t) in stops.indexed)
        for (var k = i == 0 || i == stops.length - 1 ? -1 : 0; k < degree; k++)
          t,
    ],
    [
      for (final (n, c) in curves.indexed)
        [
          for (var i = 0; i + 1 < stops.length; i++)
            ...() {
              final pace = paces[n];
              double at(double s) {
                final u = c.from + (c.to - c.from) * pace.fraction(s);
                // One of its own knots, if it is that but for rounding.
                return c.stops.firstWhere(
                  (s) => (s - u).abs() < 2e-9 * (c.to - c.from),
                  orElse: () => u,
                );
              }

              final part = c.part(at(stops[i]), at(stops[i + 1]));
              final w = part.weights ?? List.filled(part.poles.length, 1.0);
              final m = part.degree;
              final a = pace.share(stops[i]), b = pace.share(stops[i + 1]);
              var p = [
                for (final (k, q) in part.poles.indexed)
                  if (w[k] * math.pow(a, m - k) * math.pow(b, k) / pace.weight
                      case final w)
                    CadVec3(q.x * w, q.y * w, w),
              ];
              while (p.length <= degree) {
                p = _raised(p);
              }
              return p.skip(i == 0 ? 0 : 1);
            }(),
        ],
    ],
  );
}

/// How a curve is walked so that it weighs as much at its end as at its start.
class _Pace {
  _Pace(BSpline c)
    : weight = c.weights?.last ?? 1,
      _start = c.weights == null
          ? 1
          : math.pow(c.weights!.last / c.weights!.first, 1 / c.degree) + 0.0;

  /// What it weighs at the end.
  final double weight;
  final double _start;

  /// What the weight at [s] is multiplied by, for each degree.
  double share(double s) => _start * (1 - s) + s;

  /// How far along its own parameters it is at [s], and the other way round.
  double fraction(double s) => s / share(s);
  double place(double t) => t * _start / (1 - t + t * _start);
}

/// The Bezier points [c] as those of one degree more, multiplied by what goes
/// from [a] to [b] along the way.
List<CadVec3> _raised(List<CadVec3> c, [double a = 1, double b = 1]) => [
  for (var i = 0; i <= c.length; i++)
    (i == 0 ? CadVec3.zero : c[i - 1] * (b * i / c.length)) +
        (i == c.length ? CadVec3.zero : c[i] * (a * (1 - i / c.length))),
];

/// The curve through [points], which are as [_alike] gives them, at
/// [heights].
BSpline _column(
  List<CadVec3> points,
  List<double> heights, {
  required bool smooth,
  required (bool, bool) upright,
  required bool heavy,
}) {
  final slopes = smooth ? _slopes(points, heights, upright) : null;
  final poles = <CadVec3>[], weights = <double>[], knots = <double>[];
  for (var i = 0; i + 1 < heights.length; i++) {
    final a = heights[i], b = heights[i + 1], p = points[i], q = points[i + 1];
    var c = [
      p,
      if (slopes != null) ...[
        p + slopes[i] * ((b - a) / 3),
        q - slopes[i + 1] * ((b - a) / 3),
      ],
      q,
    ];
    final List<double> z;
    if (heavy) {
      // The height times the weight is of one degree more than the weight.
      z = [for (final v in _raised(c, a, b)) v.z];
      c = _raised(c);
    } else {
      final n = c.length - 1;
      z = [for (var k = 0; k <= n; k++) a + (b - a) * k / n];
    }
    if (knots.isEmpty) knots.add(a);
    for (final (k, v) in c.indexed) {
      if (k == 0 && i > 0) continue;
      poles.add(CadVec3(v.x / v.z, v.y / v.z, z[k] / v.z));
      weights.add(v.z);
      if (k > 0) knots.add(b);
    }
    if (i == 0) knots.insertAll(0, List.filled(c.length - 1, a));
  }
  knots.add(heights.last);
  final degree = knots.length - poles.length - 1;
  final all = BSpline(degree, knots, poles, heavy ? weights : null);
  return heights.length == 2 ? all : all.withKnots(degree - 2);
}

/// How fast the smoothest curve through [points] changes at each of [times]:
/// evenly at the ends, or not at all where it is [still].
List<CadVec3> _slopes(
  List<CadVec3> points,
  List<double> times,
  (bool, bool) still,
) {
  final n = points.length;
  // One equation for each slope, with its neighbours' shares and its own.
  final before = List.filled(n, 0.0), own = List.filled(n, 1.0);
  final after = List.filled(n, 0.0);
  final sums = List.filled(n, CadVec3.zero);
  CadVec3 pace(int i) =>
      (points[i + 1] - points[i]) * (1 / (times[i + 1] - times[i]));
  if (!still.$1) {
    own[0] = 2;
    after[0] = 1;
    sums[0] = pace(0) * 3;
  }
  if (!still.$2) {
    own[n - 1] = 2;
    before[n - 1] = 1;
    sums[n - 1] = pace(n - 2) * 3;
  }
  for (var i = 1; i + 1 < n; i++) {
    final h = times[i] - times[i - 1], k = times[i + 1] - times[i];
    before[i] = 1 / h;
    own[i] = 2 / h + 2 / k;
    after[i] = 1 / k;
    sums[i] = pace(i - 1) * (3 / h) + pace(i) * (3 / k);
  }
  for (var i = 1; i < n; i++) {
    final f = before[i] / own[i - 1];
    own[i] -= f * after[i - 1];
    sums[i] = sums[i] - sums[i - 1] * f;
  }
  final out = List.filled(n, CadVec3.zero);
  for (var i = n - 1; i >= 0; i--) {
    final rest = i + 1 < n ? out[i + 1] * after[i] : CadVec3.zero;
    out[i] = (sums[i] - rest) * (1 / own[i]);
  }
  return out;
}
