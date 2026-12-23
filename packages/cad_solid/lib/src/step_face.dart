import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'chart_fill.dart';
import 'profile.dart';
import 'step_surface.dart';

/// A point of a face's outline: the mesh point it is, and its parameters.
typedef _Spot = (int, double, double);

/// Triangles that fill a face, however far it goes round its surface.
class StepFaceMesher {
  StepFaceMesher(this.points, {required this.tolerance, required this.angle});

  /// All points of the mesh. Those within faces are added.
  final List<CadVec3> points;

  final double tolerance, angle;

  /// Triangles, by [points], for the part of [surface] that is on the left of
  /// the [loops] seen against its normal. Without loops that is all of it.
  /// Null when it can't be told what they bound.
  ///
  /// When it is [doubtful] that they run the right way, the face is taken to
  /// be the smaller of the two that they could bound.
  List<int>? fill(
    StepSurface surface,
    List<List<int>> loops, {
    bool doubtful = false,
  }) {
    loops = [
      for (final l in loops)
        if (l.length > 1) l,
    ];
    var turned = surface.polesU.isNotEmpty && surface.poles.isEmpty;
    var s = turned ? StepSwapped(surface) : surface;
    List<List<int>> given() =>
        turned ? [for (final l in loops) l.reversed.toList()] : loops;
    var spots = [for (final l in given()) _layOut(s, l)];
    if (spots.any((l) => l.windV != 0)) {
      if (spots.any((l) => l.windU != 0)) return null;
      turned = !turned;
      s = turned ? StepSwapped(surface) : surface;
      spots = [for (final l in given()) _layOut(s, l)];
    }
    final rings = _join(s, spots, doubtful);
    if (rings == null) return null;
    final out = <int>[];
    for (final r in rings) {
      final t = _mesh(s, r);
      if (t == null) return null;
      for (var i = 0; i < t.length; i += 3) {
        out.addAll(turned ? [t[i], t[i + 2], t[i + 1]] : t.sublist(i, i + 3));
      }
    }
    return out;
  }

  double _near(double t, double to, double? period) =>
      period == null ? t : t + period * ((to - t) / period).round();

  /// The parameters along [loop], going on over the seams.
  ({List<_Spot> spots, int windU, int windV}) _layOut(
    StepSurface s,
    List<int> loop,
  ) {
    final tips = [for (final v in s.poles) (v, s.at(0, v))];
    double? tipAt(CadVec3 p) {
      for (final (v, tip) in tips) {
        if ((p - tip).length <= 1e-3 * tolerance) return v;
      }
      return null;
    }

    final tip = [for (final i in loop) tipAt(points[i])];
    final from = tip.indexWhere((t) => t == null);
    final n = loop.length;
    if (from < 0) return (spots: const [], windU: 0, windV: 0);
    final pu = s.periodU, pv = s.periodV;
    final us = <double?>[], vs = <double>[], ids = <int>[];
    final (firstU, firstV) = s.foot(points[loop[from]]);
    var u = firstU, v = firstV;
    int? last;
    for (var k = 0; k < n; k++) {
      final i = (from + k) % n;
      ids.add(loop[i]);
      if (tip[i] case final t?) {
        us.add(null);
        vs.add(v = t);
        last = k;
        continue;
      }
      final (a, b) = s.foot(points[loop[i]]);
      us.add(u = _near(a, u, pu));
      vs.add(v = _near(b, v, pv));
    }
    var windU = pu == null ? 0 : ((u - firstU) / pu).round();
    if (pu != null) {
      windU = ((_near(firstU, u, pu) - firstU) / pu).round();
      if (last != null && windU != 0) {
        // Any way round is as good at a tip, so take the one that closes.
        for (var k = last + 1; k < n; k++) {
          us[k] = us[k]! - windU * pu;
        }
        windU = 0;
      }
    }
    final windV = pv == null
        ? 0
        : ((_near(firstV, v, pv) - firstV) / pv).round();

    List<_Spot> spots() {
      final out = <_Spot>[];
      for (var k = 0; k < n; k++) {
        if (us[k] case final at?) {
          out.add((ids[k], at, vs[k]));
          continue;
        }
        final before = us.take(k).lastWhere((u) => u != null)!;
        final after =
            us.skip(k + 1).firstWhere((u) => u != null, orElse: () => null) ??
            firstU;
        out.add((ids[k], before, vs[k]));
        if (after != before) out.add((ids[k], after, vs[k]));
      }
      return out;
    }

    var out = spots();
    final first = us.indexOf(null), end = us.lastIndexOf(null);
    if (pu != null && first >= 0 && end > first && _area(out) <= 0) {
      // From tip to tip and back, the long way round.
      for (var k = first + 1; k < end; k++) {
        if (us[k] case final at?) us[k] = at + pu;
      }
      if (_area(spots()) <= 0) {
        for (var k = first + 1; k < end; k++) {
          if (us[k] case final at?) us[k] = at - 2 * pu;
        }
      }
      out = spots();
    }
    return (spots: out, windU: windU, windV: windV);
  }

  static double _area(List<_Spot> l) {
    var a = 0.0;
    for (var i = 0; i < l.length; i++) {
      final (_, x, y) = l[i];
      final (_, z, w) = l[(i + 1) % l.length];
      a += x * w - z * y;
    }
    return a / 2;
  }

  static List<_Spot> _shift(List<_Spot> l, double u, [double v = 0]) => [
    for (final (i, x, y) in l) (i, x + u, y + v),
  ];

  static double _middle(List<_Spot> l) =>
      l.fold(0.0, (s, p) => s + p.$3) / l.length;

  /// Outlines in one piece from the loops, each with its holes.
  List<List<List<_Spot>>>? _join(
    StepSurface s,
    List<({List<_Spot> spots, int windU, int windV})> loops,
    bool doubtful,
  ) {
    final up = <List<_Spot>>[], down = <List<_Spot>>[];
    final outer = <List<_Spot>>[], holes = <List<_Spot>>[];
    for (final (:spots, :windU, windV: _) in loops) {
      if (spots.isEmpty) continue;
      if (windU == 1) {
        up.add(spots);
      } else if (windU == -1) {
        down.add(spots);
      } else if (windU != 0) {
        return null;
      } else if (_area(spots) > 0) {
        outer.add(spots);
      } else if (_area(spots) <
          -0.999 *
              (s.periodU ?? double.infinity) *
              (s.periodV ?? double.infinity)) {
        // Round both ways, along the two seams. There is nothing outside it,
        // so it was written the wrong way round.
        outer.add(spots.reversed.toList());
      } else {
        holes.add(spots);
      }
    }
    final period = s.periodU;
    if (period != null) {
      final pv = s.periodV;
      if (up.length + down.length == 1) {
        // Some programs get the direction of these wrong. The side with the
        // tip can only be the one that was meant.
        final only = [...up, ...down].single, m = _middle(only);
        final above = s.poles.any((v) => v > m);
        final below = s.poles.any((v) => v < m);
        // With a tip on both sides the nearer is as good a guess as any.
        final upwards = above && below && doubtful
            ? s.poles.reduce((a, b) => (a - m).abs() < (b - m).abs() ? a : b) >
                  m
            : above;
        if ((above != below || doubtful) && upwards != up.isNotEmpty) {
          final other = up.isNotEmpty ? down : up;
          up.clear();
          down.clear();
          other.add(only.reversed.toList());
        }
      } else if (up.length == 1 && down.length == 1 && pv == null) {
        if (_middle(up.single) > _middle(down.single)) {
          final (a, b) = (up.single, down.single);
          up[0] = b.reversed.toList();
          down[0] = a.reversed.toList();
        }
      } else if (up.length == 2 && down.isEmpty ||
          down.length == 2 && up.isEmpty) {
        final both = [...up, ...down]
          ..sort((a, b) => _middle(a).compareTo(_middle(b)));
        final right = up.isNotEmpty;
        up
          ..clear()
          ..add(right ? both[0] : both[0].reversed.toList());
        down
          ..clear()
          ..add(right ? both[1].reversed.toList() : both[1]);
      }
      if (doubtful && pv != null && up.length == 1 && down.length == 1) {
        final gap = (_middle(down.single) - _middle(up.single)) % pv;
        if (gap > pv / 2) {
          final (a, b) = (up.single, down.single);
          up[0] = b.reversed.toList();
          down[0] = a.reversed.toList();
        }
      }
      for (final a in up) {
        final m = _middle(a);
        List<_Spot>? best;
        var least = double.infinity;
        for (final b in down) {
          var gap = _middle(b) - m;
          if (pv != null && gap <= 0) gap += pv;
          if (gap > 0 && gap < least) {
            least = gap;
            best = b;
          }
        }
        if (best == null) {
          final tip = s.poles
              .where((v) => v > m)
              .fold<double?>(null, (a, b) => a == null || b < a ? b : a);
          if (tip == null) return null;
          outer.add(_toTip(a, period, tip, s));
          continue;
        }
        down.remove(best);
        final lift = m + least - _middle(best);
        outer.add(_bridge(s, a, _shift(best, 0, lift), period, holes));
      }
      for (final b in down) {
        final m = _middle(b);
        final tip = s.poles
            .where((v) => v < m)
            .fold<double?>(null, (a, b) => a == null || b > a ? b : a);
        if (tip == null) return null;
        outer.add(_toTip(b, -period, tip, s));
      }
      if (outer.isEmpty) {
        final all = _whole(s, holes);
        if (all != null &&
            (!doubtful || holes.every((h) => -_area(h) > _area(all) / 2))) {
          outer.add(all);
        }
      }
    }
    double most(List<List<_Spot>> l) =>
        l.fold(0, (m, o) => math.max(m, _area(o).abs()));
    if (outer.isEmpty || period == null && most(holes) > most(outer)) {
      if (holes.isEmpty) return null;
      // The wrong way round, so the largest is the outline.
      holes.sort((a, b) => _area(a).compareTo(_area(b)));
      final all = [
        for (final l in [...holes, ...outer]) l.reversed.toList(),
      ];
      outer
        ..clear()
        ..add(all.first);
      holes
        ..clear()
        ..addAll(all.skip(1));
    }
    final out = [
      for (final o in outer) [o],
    ];
    final flat = [
      for (final o in outer)
        [for (final (_, u, v) in o) CadPolylineVertex(u, v)],
    ];
    for (final h in holes) {
      final (_, u, v) = h.first;
      final pu = s.periodU, pv = s.periodV;
      search:
      for (final (i, o) in flat.indexed) {
        for (final a in pu == null ? const [0] : const [0, 1, -1, 2, -2]) {
          for (final b in pv == null ? const [0] : const [0, 1, -1]) {
            final x = a * (pu ?? 0.0), y = b * (pv ?? 0.0);
            if (!loopContains(o, u + x, v + y)) continue;
            out[i].add(_shift(h, x, y));
            break search;
          }
        }
      }
    }
    return out;
  }

  int _add(CadVec3 p) {
    points.add(p);
    return points.length - 1;
  }

  /// [loop], which goes round once by [period], with all between it and the
  /// tip at [v].
  List<_Spot> _toTip(List<_Spot> loop, double period, double v, StepSurface s) {
    final (i, u, w) = loop.first;
    final tip = _add(s.at(0, v));
    // The side is there twice, a turn apart.
    final side = _between(s, (i, u, w), (tip, u, v));
    return [
      ...loop,
      (i, u + period, w),
      ..._shift(side, period),
      (tip, u + period, v),
      (tip, u, v),
      ...side.reversed,
    ];
  }

  /// New points between [a] and [b], where the surface curves on the way.
  List<_Spot> _between(StepSurface s, _Spot a, _Spot b) {
    final (_, u0, v0) = a;
    final (_, u1, v1) = b;
    final n = _pieces((t) => s.at(u0 + (u1 - u0) * t, v0 + (v1 - v0) * t));
    return [
      for (var k = 1; k < n; k++)
        () {
          final u = u0 + (u1 - u0) * k / n, v = v0 + (v1 - v0) * k / n;
          return (_add(s.at(u, v)), u, v);
        }(),
    ];
  }

  /// How many straight pieces follow [line], from 0 to 1.
  int _pieces(CadVec3 Function(double t) line) {
    const n = 32;
    final p = [for (var i = 0; i <= n; i++) line(i / n)];
    var length = 0.0, turn = 0.0;
    CadVec3? last;
    for (var i = 0; i < n; i++) {
      final d = p[i + 1] - p[i], l = d.length;
      length += l;
      if (l < 1e-9 * tolerance) continue;
      if (last != null) {
        turn += math.atan2(last.cross(d).length, last.dot(d));
      }
      last = d;
    }
    if (turn < 1e-6) return 1;
    // The last bit of a turn is lost between the pieces.
    turn *= n / (n - 1);
    return math.max(
      1,
      math.max(
        (turn / angle - 1e-6).ceil(),
        math.sqrt(turn * length / (8 * tolerance)).ceil(),
      ),
    );
  }

  /// The band between [low], which goes round forwards, and [high], which
  /// goes back above it, cut open where no hole is in the way.
  List<_Spot> _bridge(
    StepSurface s,
    List<_Spot> low,
    List<_Spot> high,
    double period,
    List<List<_Spot>> holes,
  ) {
    var best = (0, 0, 0.0);
    search:
    for (var i = 0; i < low.length; i++) {
      final (_, u, v) = low[i];
      var j = 0, shift = 0.0, least = double.infinity;
      for (final (k, (_, w, _)) in high.indexed) {
        final near = _near(w, u, period);
        if ((near - u).abs() < least) {
          least = (near - u).abs();
          j = k;
          shift = near - w;
        }
      }
      if (i == 0) best = (i, j, shift);
      final (_, x, y) = high[j];
      final a = CadVec3(u, v), b = CadVec3(x + shift, y);
      for (final l in [low, high, ...holes]) {
        for (var k = 0; k < l.length; k++) {
          final (_, u0, v0) = l[k];
          final (_, u1, v1) = l[(k + 1) % l.length];
          final c = CadVec3(_near(u0, u, period), v0);
          final d = CadVec3(_near(u1, c.x, period), v1);
          if (_cross(a, b, c, d)) continue search;
        }
      }
      best = (i, j, shift);
      break;
    }
    final (i, j, shift) = best;
    final (a, u, v) = low[i];
    final (b, w, x) = high[j];
    final side = _between(s, (a, u, v), (b, w + shift, x));
    return [
      ...low.skip(i),
      ..._shift(low.sublist(0, i), period),
      (a, u + period, v),
      ..._shift(side, period),
      ..._shift(high.sublist(j), shift + period),
      ..._shift(high.sublist(0, j), shift),
      (b, w + shift, x),
      ...side.reversed,
    ];
  }

  static bool _cross(CadVec3 a, CadVec3 b, CadVec3 c, CadVec3 d) {
    double side(CadVec3 p, CadVec3 q, CadVec3 r) =>
        (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x);
    return side(a, b, c) * side(a, b, d) < 0 &&
        side(c, d, a) * side(c, d, b) < 0;
  }

  /// All of a surface that closes on itself, cut open away from [holes].
  List<_Spot>? _whole(StepSurface s, List<List<_Spot>> holes) {
    final period = s.periodU!;
    var u = 0.0, v = 0.0;
    if (holes.firstOrNull case final h?) {
      u = h.fold(0.0, (s, p) => s + p.$2) / h.length + period / 2;
      v = _middle(h) + (s.periodV ?? 0) / 2;
    }
    if (s.poles.length == 2) {
      final low = math.min(s.poles[0], s.poles[1]);
      final high = math.max(s.poles[0], s.poles[1]);
      final a = _add(s.at(0, low)), b = _add(s.at(0, high));
      final side = _between(s, (a, u, low), (b, u, high));
      return [
        (a, u, low),
        (a, u + period, low),
        ..._shift(side, period),
        (b, u + period, high),
        (b, u, high),
        ...side.reversed,
      ];
    }
    if (s.periodV case final up?) {
      final c = _add(s.at(u, v));
      final across = _between(s, (c, u, v), (c, u + period, v));
      final side = _between(s, (c, u, v), (c, u, v + up));
      return [
        (c, u, v),
        ...across,
        (c, u + period, v),
        ..._shift(side, period),
        (c, u + period, v + up),
        ..._shift(across, 0, up).reversed,
        (c, u, v + up),
        ...side.reversed,
      ];
    }
    return null;
  }

  List<int>? _mesh(StepSurface s, List<List<_Spot>> rings) {
    final all = [for (final r in rings) ...r];
    if (rings.first.length < 3) return null;
    var lo = CadVec3(all.first.$2, all.first.$3), hi = lo;
    for (final (_, u, v) in all) {
      lo = CadVec3(math.min(lo.x, u), math.min(lo.y, v));
      hi = CadVec3(math.max(hi.x, u), math.max(hi.y, v));
    }
    final wide = hi.x - lo.x, tall = hi.y - lo.y;
    if (!(wide > 0 && tall > 0)) return null;
    // The picture is drawn so that the surface turns as much both ways.
    var x = 1.0, y = 1.0;
    var grid = false;
    if (!s.isFlat) {
      int most(CadVec3 Function(double t, double k) line) =>
          [for (var k = 0; k <= 4; k++) _pieces((t) => line(t, k / 4))]
              .reduce(math.max);
      final nu = s.straightU
          ? 1
          : most((t, k) => s.at(lo.x + wide * t, lo.y + tall * k));
      final nv = s.straightV
          ? 1
          : most((t, k) => s.at(lo.x + wide * k, lo.y + tall * t));
      // Straight along one way, distances that way hardly count.
      grid = nu > 1 && nv > 1;
      x = (nu > 1 || nv == 1 ? nu : 0.3) / wide;
      y = (nv > 1 || nu == 1 ? nv : 0.3) / tall;
    }
    final names = [for (final (i, _, _) in all) i];
    final du = 1e-4 * wide, dv = 1e-4 * tall;
    final limit = math.cos(1.05 * angle);
    final normals = <int, CadVec3>{};
    late final ChartFill fill;
    CadVec3 normal(int i) => normals[i] ??= () {
      final q = fill.points[i];
      return s.normal(q.x / x + lo.x, q.y / y + lo.y, du, dv);
    }();
    fill = ChartFill(
      rings: [
        for (final r in rings)
          [
            for (final (_, u, v) in r)
              CadPolylineVertex((u - lo.x) * x, (v - lo.y) * y),
          ],
      ],
      solid: [for (final i in names) points[i]],
      lift: (q) => s.at(q.x / x + lo.x, q.y / y + lo.y),
      tolerance: tolerance,
      joined: (a, b) =>
          a < names.length && b < names.length && names[a] == names[b],
      steep: (a, b) {
        final p = normal(a), q = normal(b);
        return p.length > 0.5 && q.length > 0.5 && p.dot(q) < limit;
      },
    )..fill();
    if (!s.isFlat) fill.follow(grid ? (1, 1) : null);
    names.addAll([for (final p in fill.added) _add(p)]);
    return [
      for (final t in fill.triangles)
        if (names[t[0]] != names[t[1]] &&
            names[t[1]] != names[t[2]] &&
            names[t[2]] != names[t[0]])
          for (final i in t) names[i],
    ];
  }
}
