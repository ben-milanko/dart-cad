import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'frame.dart';
import 'solid.dart' show SolidException;

/// [path] in pieces that turn by about a quarter turn at most, all of them by
/// about as much. Throws a [SolidException] when it has a corner or stands
/// still.
List<BSpline> bendsOf(BSpline path) {
  final times = [
    for (var i = 0; i + 1 < path.stops.length; i++)
      for (var k = 0; k < 16; k++)
        path.stops[i] + (path.stops[i + 1] - path.stops[i]) * k / 16,
    path.to,
  ];
  final turned = [0.0];
  CadVec3? last;
  for (final t in times) {
    final v = path.at(t).$2;
    if (!(v.length * (path.to - path.from) > 1e-6 * path.length)) {
      throw const SolidException(
        'A curve in the path has a point where it stands still.',
      );
    }
    final d = v.normalized();
    if (last != null) {
      final turn = math.atan2(last.cross(d).length, last.dot(d));
      turned.add(turned.last + turn);
    }
    last = d;
  }
  for (final t in path.stops.skip(1).take(path.stops.length - 2)) {
    final h = 1e-9 * (path.to - path.from);
    final a = path.at(t - h).$2.normalized(), b = path.at(t + h).$2;
    if ((a - b.normalized()).length > 1e-6) {
      throw const SolidException('A curve in the path has a corner.');
    }
  }
  final n = math.max(1, (turned.last / (math.pi / 2) - 1e-3).ceil());
  final cuts = [path.from];
  for (var i = 1; i < n; i++) {
    final want = turned.last * i / n;
    final k = turned.indexWhere((t) => t >= want);
    final part = (want - turned[k - 1]) / (turned[k] - turned[k - 1]);
    // At a knot rather than a hair from it.
    cuts.add(
      part < 1e-3
          ? times[k - 1]
          : part > 1 - 1e-3
          ? times[k]
          : times[k - 1] + (times[k] - times[k - 1]) * part,
    );
  }
  cuts.add(path.to);
  return [for (var i = 0; i < n; i++) path.part(cuts[i], cuts[i + 1])];
}

/// A plane on its way along a path: where its origin and its X and Y
/// directions are at each parameter. All three have the same knots.
class PlaneMotion {
  PlaneMotion._(this.origin, this.x, this.y);

  final BSpline origin, x, y;

  /// The plane [first] taken along [path], from its start and square to it,
  /// without twisting about it. With an [axis] it turns with the path about
  /// that instead.
  factory PlaneMotion.along(BSpline path, Frame3 first, [Frame3? axis]) {
    final plane = axis == null
        ? _Untwisted(path, first)
        : _Winding(path, first, axis);
    // The second derivative can jump at the path's own knots, unless it is a
    // helix.
    final stops = path.stops;
    final stretches = axis == null
        ? [
            for (var i = 0; i + 1 < stops.length; i++) [stops[i], stops[i + 1]],
          ]
        : [stops];
    // A step of h radians is off by about h to the sixth over 46080.
    for (var n = 1; ; n *= 2) {
      final times = [
        for (final s in stretches)
          [
            for (var i = 0; i + 1 < s.length; i++)
              for (var k = 0; k < n; k++) s[i] + (s[i + 1] - s[i]) * k / n,
            s.last,
          ],
      ];
      final jets = [for (final t in times) plane.at(t)];
      BSpline of(_Jet Function((_Jet, _Jet, _Jet)) which) =>
          BSpline.through(times, [
            for (final j in jets) [...j.map(which)],
          ]);
      final out = PlaneMotion._(
        of((j) => j.$1),
        of((j) => j.$2),
        of((j) => j.$3),
      );
      var off = 0.0;
      for (final s in times) {
        final between = [
          for (var i = 0; i + 1 < s.length; i++) (s[i] + s[i + 1]) / 2,
        ];
        for (final (i, (_, x, y)) in plane.at(between).indexed) {
          final t = between[i];
          off = math.max(off, (out.x.at(t).$1 - x.$1).length);
          off = math.max(off, (out.y.at(t).$1 - y.$1).length);
          final p = out.origin.at(t).$1 - path.at(t).$1;
          off = math.max(off, p.length / path.length);
        }
      }
      if (off < 1e-8 || n >= 64) return out;
    }
  }
}

/// A value and its first and second derivative.
typedef _Jet = (CadVec3, CadVec3, CadVec3);

sealed class _Plane {
  _Plane(this.path);

  final BSpline path;

  /// Origin, X and Y at [times], which are in order and in one stretch between
  /// knots of the path, unless it has no jumps there.
  List<(_Jet, _Jet, _Jet)> at(List<double> times);

  /// The point of the path at [t], going by the stretch from [lo] to [hi].
  _Jet point(double t, double lo, double hi) {
    final (p, v, a) = path.at(t);
    if (t < hi) return (p, v, a);
    return (p, v, path.at(hi - 1e-9 * (hi - lo)).$3);
  }

  /// The direction of the path at [t], with its derivatives, going by the
  /// stretch from [lo] to [hi].
  _Jet direction(double t, double lo, double hi) {
    final (_, v, a) = point(t, lo, hi);
    final h = 1e-4 * (hi - lo);
    final p = math.max(lo, t - h), q = math.min(hi - 1e-9 * (hi - lo), t + h);
    final b = (path.at(q).$3 - path.at(p).$3) * (1 / (q - p));
    final s = v.length, d = v * (1 / s);
    final s1 = d.dot(a), d1 = (a - d * s1) * (1 / s);
    final s2 = d1.dot(a) + d.dot(b);
    return (d, d1, (b - d1 * (2 * s1) - d * s2) * (1 / s));
  }
}

/// Square to the path without twisting about it.
class _Untwisted extends _Plane {
  _Untwisted(super.path, this.first);

  final Frame3 first;

  /// What X is at the places it has been.
  late final _known = {path.from: first.x};

  @override
  List<(_Jet, _Jet, _Jet)> at(List<double> times) {
    final out = <(_Jet, _Jet, _Jet)>[];
    final i = path.stops.lastIndexWhere((s) => s <= times.first);
    final lo = path.stops[i], hi = path.stops[i + 1];
    var x = _known[lo]!, t = lo;
    CadVec3 rate(double t, CadVec3 x) {
      final (_, v, a) = path.at(t);
      final s = v.length, d = v * (1 / s), d1 = (a - d * d.dot(a)) * (1 / s);
      return d * -x.dot(d1);
    }

    for (final next in times) {
      final n = ((next - t) / (path.to - path.from) * 400).ceil();
      final h = n == 0 ? 0.0 : (next - t) / n;
      for (var i = 0; i < n; i++) {
        final a = rate(t, x), b = rate(t + h / 2, x + a * (h / 2));
        final c = rate(t + h / 2, x + b * (h / 2)), d = rate(t + h, x + c * h);
        x = x + (a + b * 2 + c * 2 + d) * (h / 6);
        t += h;
      }
      t = next;
      final (d, d1, d2) = direction(t, lo, hi);
      x = (x - d * x.dot(d)).normalized();
      _known[t] = x;
      _Jet jet(CadVec3 x) {
        final x1 = d * -x.dot(d1);
        return (x, x1, d * -(x1.dot(d1) + x.dot(d2)) - d1 * x.dot(d1));
      }

      out.add((point(t, lo, hi), jet(x), jet(d.cross(x))));
    }
    return out;
  }
}

/// Square to the path, looking at an axis in the same way all along it.
class _Winding extends _Plane {
  _Winding(super.path, Frame3 first, this.axis) {
    final (_, x, y) = _plane(path.from);
    _cos = first.x.dot(x);
    _sin = first.x.dot(y);
  }

  final Frame3 axis;
  late final double _cos, _sin;

  (CadVec3, CadVec3, CadVec3) _plane(double t) {
    final (p, v, _) = path.at(t);
    final d = v.normalized(), o = p - axis.origin;
    final away = o - axis.z * o.dot(axis.z);
    final x = (away - d * away.dot(d)).normalized();
    return (p, x, d.cross(x));
  }

  (CadVec3, CadVec3) _axes(double t) {
    final (_, x, y) = _plane(t);
    return (x * _cos + y * _sin, y * _cos - x * _sin);
  }

  @override
  List<(_Jet, _Jet, _Jet)> at(List<double> times) => [
    for (final t in times)
      () {
        // Even on both sides, from within the path.
        final h = 2e-3 * (path.to - path.from);
        final m = t.clamp(path.from + 2 * h, path.to - 2 * h);
        final near = [for (var i = -2; i <= 2; i++) _axes(m + i * h)];
        final u = (t - m) / h;
        final exact = _axes(t);
        _Jet jet(CadVec3 Function((CadVec3, CadVec3)) of) {
          final [a, b, c, d, e] = [for (final v in near) of(v)];
          // The polynomial of degree 4 through the five.
          final k1 = (a - e + (d - b) * 8) * (1 / 12);
          final k2 = ((b + d) * 16 - a - e - c * 30) * (1 / 24);
          final k3 = (e - a + (b - d) * 2) * (1 / 12);
          final k4 = (a + e - (b + d) * 4 + c * 6) * (1 / 24);
          return (
            of(exact),
            (k1 + k2 * (2 * u) + k3 * (3 * u * u) + k4 * (4 * u * u * u)) *
                (1 / h),
            (k2 * 2 + k3 * (6 * u) + k4 * (12 * u * u)) * (1 / (h * h)),
          );
        }

        return (path.at(t), jet((v) => v.$1), jet((v) => v.$2));
      }(),
  ];
}
