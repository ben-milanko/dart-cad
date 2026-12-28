import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'solid.dart' show SolidException;

/// A B-spline, rational when it has [weights], from its first pole to its
/// last. Beyond both ends it carries on straight.
///
/// As the outline of a solid it is flat and its z is 0.
class BSpline {
  BSpline(this.degree, this.knots, this.poles, [this.weights])
    : assert(knots.length == poles.length + degree + 1);

  /// The curve of [s], or null when it doesn't have one.
  static BSpline? fromEntity(CadSpline s) {
    var c = s;
    bool usable(CadSpline c) =>
        c.degree >= 1 &&
        c.controlPoints.length > c.degree &&
        c.knots.length == c.controlPoints.length + c.degree + 1;
    if (!usable(c)) {
      final fitted = splineThroughFitPoints(c);
      if (fitted == null) return null;
      c = fitted;
    }
    final n = c.controlPoints.length, p = c.degree;
    for (var i = 1; i < c.knots.length; i++) {
      if (!(c.knots[i] >= c.knots[i - 1])) return null;
    }
    if (!(c.knots[p] < c.knots[n])) return null;
    final w = c.weights.length == n && c.weights.toSet().length > 1
        ? c.weights
        : null;
    if (w != null && w.any((v) => !(v > 0))) return null;
    return BSpline(p, c.knots, c.controlPoints, w).part(c.knots[p], c.knots[n]);
  }

  /// The arc of a circle or ellipse of less than half a turn, from [a] to
  /// [b], with the tangents there meeting at [pole] and drawn to it by
  /// [weight].
  factory BSpline.conic(CadVec3 a, CadVec3 pole, CadVec3 b, double weight) =>
      BSpline(2, const [0, 0, 0, 1, 1, 1], [a, pole, b], [1, weight, 1]);

  final int degree;

  /// In order, the first and last [degree] + 1 times each.
  final List<double> knots;
  final List<CadVec3> poles;
  final List<double>? weights;

  double get from => knots[degree];
  double get to => knots[poles.length];

  CadVec3 get start => poles.first;
  CadVec3 get end => poles.last;

  /// The different knots, from first to last.
  late final List<double> stops = [
    for (var i = degree; i <= poles.length; i++)
      if (i == degree || knots[i] > knots[i - 1]) knots[i],
  ];

  /// Homogeneous Bezier points of each stretch between [stops].
  late final List<List<_Point>> _spans = [
    for (var i = 0; i + 1 < stops.length; i++) _poles(stops[i], stops[i + 1]),
  ];

  _Point _pole(int i) {
    final w = weights?[i] ?? 1;
    return (poles[i].x * w, poles[i].y * w, poles[i].z * w, w);
  }

  /// The polynomial between knots [k] and [k] + 1, in its symmetric form:
  /// the pole a curve with the knots [args] there would have.
  _Point _blossom(int k, List<double> args) {
    final p = degree;
    final d = [for (var j = 0; j <= p; j++) _pole(k - p + j)];
    for (var r = 1; r <= p; r++) {
      for (var j = p; j >= r; j--) {
        final i = j + k - p;
        final t = (args[r - 1] - knots[i]) / (knots[i + p - r + 1] - knots[i]);
        d[j] = _mix(d[j - 1], d[j], t);
      }
    }
    return d[p];
  }

  int _spanAt(double t) {
    var k = degree;
    while (k + 1 < poles.length && knots[k + 1] <= t) {
      k++;
    }
    return k;
  }

  List<_Point> _poles(double a, double b) {
    final k = _spanAt((a + b) / 2), p = degree;
    return [
      for (var j = 0; j <= p; j++)
        _blossom(k, [for (var i = 0; i < p; i++) i < p - j ? a : b]),
    ];
  }

  /// The stretch from [a] to [b], as the same curve at the same pace.
  BSpline part(double a, double b) => _over([
    for (var i = 0; i <= degree; i++) a,
    for (final k in knots)
      if (k > a && k < b) k,
    for (var i = 0; i <= degree; i++) b,
  ]);

  /// The same curve on the knots [own], which it has to be smooth enough for.
  BSpline _over(List<double> own) {
    final p = degree;
    final out = <_Point>[];
    for (var i = 0; i < own.length - p - 1; i++) {
      // Any stretch that the pole has a say in gives the same.
      var m = i;
      while (own[m + 1] <= own[m]) {
        m++;
      }
      out.add(
        _blossom(
          _spanAt((own[m] + own[m + 1]) / 2),
          own.sublist(i + 1, i + p + 1),
        ),
      );
    }
    return BSpline(p, own, [
      for (final (x, y, z, w) in out) CadVec3(x / w, y / w, z / w),
    ], weights == null ? null : [for (final q in out) q.$4]);
  }

  /// Whether its points and weights go on at the same pace through the knot
  /// [t] between its ends.
  bool isEven(double t) {
    final k = stops.indexOf(t);
    (CadVec3, double) pace(double a, double b, {required bool atEnd}) {
      final c = part(a, b), n = c.poles.length;
      final (i, j) = atEnd ? (n - 2, n - 1) : (0, 1);
      final v = c.weights?[i] ?? 1.0, w = c.weights?[j] ?? 1.0;
      final by = c.degree / (b - a);
      return ((c.poles[j] * w - c.poles[i] * v) * by, (w - v) * by);
    }

    final (p, v) = pace(stops[k - 1], t, atEnd: true);
    final (q, w) = pace(t, stops[k + 1], atEnd: false);
    return (p - q).length <= 1e-7 * (p.length + q.length) &&
        (v - w).abs() <= 1e-7 * (v.abs() + w.abs() + 1 / (to - from));
  }

  /// The same curve with each knot between its ends there [times] over, which
  /// it has to be smooth enough for.
  BSpline withKnots(int times) => _over([
    for (final (i, t) in stops.indexed)
      for (
        var k = 0;
        k < (i == 0 || i == stops.length - 1 ? degree + 1 : times);
        k++
      )
        t,
  ]);

  /// The curve of degree 5 that has the points, first and second derivatives
  /// [jets] at [times]. The second may jump where one stretch ends and the
  /// next begins.
  factory BSpline.through(
    List<List<double>> times,
    List<List<(CadVec3, CadVec3, CadVec3)>> jets,
  ) {
    final poles = [jets.first.first.$1];
    final from = times.first.first, to = times.last.last;
    final knots = List.filled(6, from, growable: true);
    final loose = [...knots];
    for (final (k, stretch) in times.indexed) {
      for (var i = 0; i + 1 < stretch.length; i++) {
        final t = stretch[i + 1], h = t - stretch[i];
        final (p, v, a) = jets[k][i];
        final (q, w, b) = jets[k][i + 1];
        poles.addAll([
          p + v * (h / 5),
          p + v * (2 * h / 5) + a * (h * h / 20),
          q - w * (2 * h / 5) + b * (h * h / 20),
          q - w * (h / 5),
          q,
        ]);
        final last = i + 2 == stretch.length;
        loose.addAll(List.filled(t == to ? 6 : 5, t));
        knots.addAll(
          List.filled(
            t == to
                ? 6
                : last
                ? 4
                : 3,
            t,
          ),
        );
      }
    }
    return BSpline(5, loose, poles)._over(knots);
  }

  /// This curve run the other way.
  late final BSpline reversed = BSpline(
    degree,
    [for (final k in knots.reversed) from + to - k],
    [...poles.reversed],
    weights == null ? null : [...weights!.reversed],
  );

  /// This curve with [place] done to its poles: a move, turn, stretch or
  /// anything else that keeps straight lines straight and even.
  BSpline map(CadVec3 Function(CadVec3) place) =>
      BSpline(degree, knots, [for (final p in poles) place(p)], weights);

  /// This curve with its ends moved to [a] and [b], which are next to them.
  BSpline between(CadVec3 a, CadVec3 b) => BSpline(degree, knots, [
    a,
    ...poles.sublist(1, poles.length - 1),
    b,
  ], weights);

  /// Whether it is a straight line, but for [near].
  bool isStraight(double near) {
    final d = end - start, l = d.length;
    if (l <= near) return false;
    var last = 0.0;
    for (final p in poles) {
      final e = p - start, along = e.dot(d) / l;
      if (e.cross(d).length > near * l || along < last - near) return false;
      last = along;
    }
    return true;
  }

  /// The point, first and second derivative at [t].
  (CadVec3, CadVec3, CadVec3) at(double t) {
    final u = t.clamp(from, to);
    var lo = 0, hi = _spans.length - 1;
    while (lo < hi) {
      final m = (lo + hi + 1) >> 1;
      stops[m] <= u ? lo = m : hi = m - 1;
    }
    final h = stops[lo + 1] - stops[lo], s = (u - stops[lo]) / h;
    final p = degree, d = [..._spans[lo]];
    // De Casteljau, with the differences that give the derivatives.
    var a = _zero, b = _zero;
    for (var r = 1; r <= p; r++) {
      if (r == p - 1) {
        final (q0, q1, q2) = (d[0], d[1], d[2]);
        b = (
          (q2.$1 - 2 * q1.$1 + q0.$1) * p * (p - 1) / (h * h),
          (q2.$2 - 2 * q1.$2 + q0.$2) * p * (p - 1) / (h * h),
          (q2.$3 - 2 * q1.$3 + q0.$3) * p * (p - 1) / (h * h),
          (q2.$4 - 2 * q1.$4 + q0.$4) * p * (p - 1) / (h * h),
        );
      }
      if (r == p) {
        final (q0, q1) = (d[0], d[1]);
        a = (
          (q1.$1 - q0.$1) * p / h,
          (q1.$2 - q0.$2) * p / h,
          (q1.$3 - q0.$3) * p / h,
          (q1.$4 - q0.$4) * p / h,
        );
      }
      for (var j = 0; j <= p - r; j++) {
        d[j] = _mix(d[j], d[j + 1], s);
      }
    }
    final w = d[0].$4;
    final c = CadVec3(d[0].$1 / w, d[0].$2 / w, d[0].$3 / w);
    final v = CadVec3(
      (a.$1 - c.x * a.$4) / w,
      (a.$2 - c.y * a.$4) / w,
      (a.$3 - c.z * a.$4) / w,
    );
    if (t != u) return (c + v * (t - u), v, CadVec3.zero);
    return (
      c,
      v,
      CadVec3(
        (b.$1 - 2 * v.x * a.$4 - c.x * b.$4) / w,
        (b.$2 - 2 * v.y * a.$4 - c.y * b.$4) / w,
        (b.$3 - 2 * v.z * a.$4 - c.z * b.$4) / w,
      ),
    );
  }

  static const _each = 8;

  /// Parameters and points close enough together that only one place of the
  /// curve near [p] lies between two that are next to the nearest.
  late final List<double> _times = [
    for (var i = 0; i + 1 < stops.length; i++)
      for (var k = 0; k < _each; k++)
        stops[i] + (stops[i + 1] - stops[i]) * k / _each,
    to,
  ];
  late final List<CadVec3> _points = [for (final t in _times) at(t).$1];

  /// Roughly.
  late final double length = [
    for (var i = 1; i < _points.length; i++)
      (_points[i] - _points[i - 1]).length,
  ].fold(0, (a, b) => a + b);

  /// Parameter of the point nearest [p], which can be beyond the ends.
  double nearest(CadVec3 p) {
    final n = _points.length;
    var best = from, least = double.infinity;
    void offer(double t) {
      final d = at(t).$1 - p, l = d.dot(d);
      if (l < least) {
        least = l;
        best = t;
      }
    }

    double square(int i) {
      final d = _points[i] - p;
      return d.dot(d);
    }

    // Beyond the ends.
    final (a, v, _) = at(from);
    final (b, w, _) = at(to);
    final before = (p - a).dot(v) / v.dot(v), after = (p - b).dot(w) / w.dot(w);
    if (before < 0) offer(from + before);
    if (after > 0) offer(to + after);
    var last = double.infinity, here = square(0);
    for (var i = 0; i < n; i++) {
      final next = i + 1 < n ? square(i + 1) : double.infinity;
      // A dip that can't come under the best one needs no closer look.
      if (here <= last && here <= next) {
        final step = math.max(
          i > 0 ? (_points[i] - _points[i - 1]).length : 0.0,
          i + 1 < n ? (_points[i + 1] - _points[i]).length : 0.0,
        );
        final reach = math.sqrt(here) - 1.5 * step;
        if (reach <= 0 || reach * reach < least) {
          offer(
            _closeIn(
              p,
              _times[math.max(i - 1, 0)],
              _times[math.min(i + 1, n - 1)],
              _times[i],
            ),
          );
        }
      }
      last = here;
      here = next;
    }
    return best;
  }

  /// The nearest point to [p] between [lo] and [hi], from [t] on.
  double _closeIn(CadVec3 p, double lo, double hi, double t) {
    final wide = hi - lo;
    for (var i = 0; i < 60; i++) {
      final (c, v, a) = at(t);
      final d = c - p;
      final g = d.dot(v), h = v.dot(v) + d.dot(a);
      if (g < 0) {
        lo = t;
      } else {
        hi = t;
      }
      var next = h > 0 ? t - g / h : (lo + hi) / 2;
      if (!(next >= lo && next <= hi)) next = (lo + hi) / 2;
      final done = (next - t).abs() < 1e-15 * wide + 1e-16 * t.abs();
      t = next;
      if (done) break;
    }
    return t;
  }

  /// Parameters from [a] to [b], with some in each stretch between knots, that
  /// say what the curve does.
  List<double> samples(double a, double b, {int least = 12}) {
    final inner = [
      a,
      for (final s in stops)
        if (s > a && s < b) s,
      b,
    ];
    final n = math.max(4, (least / (inner.length - 1)).ceil());
    return [
      for (var i = 0; i + 1 < inner.length; i++)
        for (var k = 0; k < n; k++)
          inner[i] + (inner[i + 1] - inner[i]) * k / n,
      b,
    ];
  }

  /// Points along it that stay within [tolerance] of the curve when joined
  /// by straight lines and turn at most [angle] from one to the next, from
  /// the first parameter up to but without the last.
  List<double> steps(double tolerance, double angle) {
    // How many steps it takes to come to each of a row of places. They are
    // shared out from one corner to the next, whatever knots are between.
    const each = 8;
    final times = <double>[from], need = <double>[0], corners = <int>[0];
    double rate(CadVec3 v, CadVec3 a) {
      final l = v.length, c = v.cross(a).length;
      if (l == 0) return 0;
      return math.max(c / (l * l * angle), math.sqrt(c / (l * 8 * tolerance)));
    }

    // Just before [t], as another stretch can begin there.
    (CadVec3, CadVec3, CadVec3) before(double t, double h) => at(t - 1e-9 * h);
    for (var i = 0; i + 1 < stops.length; i++) {
      final a = stops[i], h = stops[i + 1] - a;
      final (_, v, w) = at(a);
      if (i > 0) {
        final (_, u, _) = before(a, a - stops[i - 1]);
        if (u.cross(v).length > 1e-3 * u.length * v.length || u.dot(v) < 0) {
          corners.add(times.length - 1);
        }
      }
      var last = rate(v, w);
      for (var k = 1; k <= each; k++) {
        final t = k == each ? stops[i + 1] : a + h * k / each;
        final (_, v, w) = k == each ? before(t, h) : at(t);
        final next = rate(v, w);
        times.add(t);
        need.add(need.last + (last + next) / 2 * h / each);
        last = next;
      }
    }
    corners.add(times.length - 1);

    final out = <double>[];
    // What was between two places can still be too much for one step.
    void check(double a, double b, int depth) {
      final (p, v, _) = at(a);
      final (q, w, _) = before(b, b - a);
      final m = (a + b) / 2, d = q - p;
      final off = at(m).$1 - p;
      final l = d.length;
      final sag = l == 0 ? off.length : d.cross(off).length / l;
      final turn =
          v.cross(w).length > math.sin(1.1 * angle) * v.length * w.length ||
          v.dot(w) < 0;
      if (depth < 12 && (sag > 1.1 * tolerance || turn)) {
        check(a, m, depth + 1);
        check(m, b, depth + 1);
      } else {
        out.add(a);
      }
    }

    for (var c = 0; c + 1 < corners.length; c++) {
      var k = corners[c];
      final end = corners[c + 1], first = need[k], all = need[end] - first;
      final n = math.max(2, (all - 1e-6).ceil());
      var a = times[k];
      for (var i = 1; i <= n; i++) {
        final double b;
        if (i == n) {
          b = times[end];
        } else if (all == 0) {
          b = times[corners[c]] + (times[end] - times[corners[c]]) * i / n;
        } else {
          final want = first + all * i / n;
          while (need[k + 1] < want) {
            k++;
          }
          b =
              times[k] +
              (times[k + 1] - times[k]) *
                  (want - need[k]) /
                  (need[k + 1] - need[k]);
        }
        check(a, b, 0);
        a = b;
      }
    }
    return out;
  }

  /// This curve, which is flat, in pieces without corners that turn one way
  /// only, by at most 150 degrees. Throws a [SolidException] when it jumps or
  /// stands still.
  List<BSpline> get pieces {
    final cuts = [from];
    final size = [for (final p in poles) (p - poles.first).length]
        .reduce(math.max);
    // How far this piece has turned to the left, and how far the other way
    // since [bend], where that began.
    var turned = 0.0, against = 0.0, bend = from;
    CadVec3? last;
    var before = from;
    void cut(double t, double rest) {
      cuts.add(math.max(t, cuts.last));
      turned = rest;
      against = 0;
    }

    for (var i = 0; i + 1 < stops.length; i++) {
      final a = stops[i], h = stops[i + 1] - a;
      final corner = i > 0 && knots.where((k) => k == a).length >= degree;
      if (corner &&
          (at(a - 1e-9 * h).$1 - at(a + 1e-9 * h).$1).length > 1e-6 * size) {
        throw const SolidException('A spline in the outline has a gap.');
      }
      const n = 32;
      for (var k = 0; k <= n; k++) {
        final t = a + h * k / n;
        // Just inside the stretch, so that its own direction counts.
        final v = at(
          k == 0
              ? a + 1e-9 * h
              : k == n
              ? t - 1e-9 * h
              : t,
        ).$2;
        if (v.length * (to - from) < 1e-7 * size) {
          throw const SolidException(
            'A spline in the outline has a point where it stands still.',
          );
        }
        final u = v.normalized();
        final turn = last == null
            ? 0.0
            : math.atan2(last.x * u.y - last.y * u.x, last.dot(u));
        if (corner && k == 0 && turn.abs() > 1e-6) {
          cut(a, 0);
        } else if (turn * turned < 0 && turned.abs() > 1e-3) {
          if (against == 0) bend = _inflection(before, t);
          against += turn;
          if (against.abs() > 1e-3) cut(bend, against);
        } else if ((turned + turn).abs() > 5 * math.pi / 6) {
          cut(before, turn);
        } else {
          turned += turn;
          against = 0;
        }
        last = u;
        before = t;
      }
    }
    cuts.add(to);
    return [
      for (var i = 0; i + 1 < cuts.length; i++)
        if (cuts[i + 1] > cuts[i]) part(cuts[i], cuts[i + 1]),
    ];
  }

  /// Where between [a] and [b] the curve starts to bend the other way.
  double _inflection(double a, double b) {
    double bend(double t) {
      final (_, v, w) = at(t);
      return v.x * w.y - v.y * w.x;
    }

    final low = bend(a) < 0;
    if (bend(b) < 0 == low) return a;
    for (var i = 0; i < 50; i++) {
      final m = (a + b) / 2;
      bend(m) < 0 == low ? a = m : b = m;
    }
    return (a + b) / 2;
  }

  /// Integrates [f] of the point and the derivative along it.
  double sum(double Function(CadVec3 p, CadVec3 v) f) => over((t) {
    final (p, v, _) = at(t);
    return f(p, v);
  });

  /// Integrates [f] of the parameter from end to end.
  double over(double Function(double t) f) {
    var out = 0.0;
    const pieces = 4;
    for (var i = 0; i + 1 < stops.length; i++) {
      final h = (stops[i + 1] - stops[i]) / pieces;
      for (var k = 0; k < pieces; k++) {
        final m = stops[i] + h * (k + 0.5);
        for (final (x, w) in _gauss) {
          out += f(m + x * h / 2) * w * h / 2;
        }
      }
    }
    return out;
  }

  static const _gauss = [
    (0.0, 0.5688888888888889),
    (0.5384693101056831, 0.47862867049936647),
    (-0.5384693101056831, 0.47862867049936647),
    (0.906179845938664, 0.23692688505618908),
    (-0.906179845938664, 0.23692688505618908),
  ];

  late final bool _deep = poles.any((p) => p.z != 0);

  /// As numbers for `jsonEncode`. A flat curve has only X and Y.
  Map<String, Object?> toJson() => {
    'degree': degree,
    'knots': knots,
    'poles': [
      for (final p in poles) [p.x, p.y, if (_deep) p.z],
    ],
    'weights': ?weights,
  };

  /// Reads what [toJson] wrote. Throws a [TypeError] or an [ArgumentError]
  /// for anything else.
  static BSpline fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    List<double> numbers(Object? l) => [
      for (final v in l as List) (v as num).toDouble(),
    ];
    final degree = m['degree'] as int, knots = numbers(m['knots']);
    final poles = [
      for (final p in m['poles'] as List)
        if (numbers(p) case [final x, final y, ...final z])
          CadVec3(x, y, z.firstOrNull ?? 0),
    ];
    final weights = m['weights'] == null ? null : numbers(m['weights']);
    if (degree < 1 ||
        poles.length <= degree ||
        knots.length != poles.length + degree + 1 ||
        weights != null && weights.length != poles.length) {
      throw ArgumentError('Not a spline');
    }
    return BSpline(degree, knots, poles, weights);
  }
}

/// Coordinates times the weight, and the weight.
typedef _Point = (double, double, double, double);

const _Point _zero = (0, 0, 0, 0);

_Point _mix(_Point a, _Point b, double t) {
  final s = 1 - t;
  return (
    a.$1 * s + b.$1 * t,
    a.$2 * s + b.$2 * t,
    a.$3 * s + b.$3 * t,
    a.$4 * s + b.$4 * t,
  );
}
