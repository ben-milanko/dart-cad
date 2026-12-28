import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'solid.dart';
import 'surface.dart';

/// Where two surfaces cross: whole curves, and [corners] where those curves
/// cross each other.
typedef Crossing = ({List<Curve3> curves, List<CadVec3> corners});

const Crossing _none = (curves: [], corners: []);

/// Where the surfaces of [a] and [b] cross each other near both faces.
///
/// Leaves out places where they only touch, within [tolerance]. [seeds] are
/// points known to be on the crossing. Throws a [SolidException] when the
/// surfaces are too close to parallel to follow the crossing.
Crossing crossFaces(
  SolidFace a,
  SolidFace b,
  double tolerance, {
  List<CadVec3> seeds = const [],
}) {
  final size = math.max(a.bounds.diagonal, b.bounds.diagonal);
  final exact = _Exact(size, tolerance).cross(a.surface, b.surface);
  if (exact != null) return exact;
  final small = a.bounds.diagonal <= b.bounds.diagonal;
  final tracer = _Tracer(small ? a : b, small ? b : a, tolerance);
  return (curves: tracer.trace(seeds), corners: tracer.pinches);
}

/// Where [a] and [b] cross in lines, circles, ellipses or free curves, near
/// something of the given [size]. Null when it takes more than those.
Crossing? exactCrossing(Surface a, Surface b, double size, double tolerance) =>
    _Exact(size, tolerance).cross(a, b);

/// The crossings that are lines, circles and ellipses.
class _Exact {
  _Exact(this.size, this.tolerance);

  /// How far from the surfaces' own positions the curves matter.
  final double size;

  final double tolerance;

  /// Anything below this makes no difference at all.
  double get slack => tolerance * 0.01;

  Crossing? cross(Surface a, Surface b) {
    if (a is SplineSurface || b is SplineSurface) return null;
    if (b is ExtrudedSurface || b is TurnedSurface) (a, b) = (b, a);
    if (a is ExtrudedSurface) {
      return b is PlaneSurface ? _planeExtruded(b, a) : null;
    }
    if (a is TurnedSurface) {
      return b is PlaneSurface ? _planeTurned(b, a) : null;
    }
    if (a is LoftSurface || b is LoftSurface) return null;
    if (a is BendEndSurface || b is BendEndSurface) return null;
    if (a is PlaneSurface && b is PlaneSurface) return _planes(a, b);
    if (_sharedAxis(a, b) case final axis?) return _rings(axis, a, b);
    if (a is PlaneSurface) {
      if (b is CylinderSurface) return _planeCylinder(a, b);
      if (b is ConeSurface) return _planeCone(a, b);
    }
    if (b is PlaneSurface && a is! PlaneSurface) return cross(b, a);
    if (a is CylinderSurface && b is CylinderSurface) return _cylinders(a, b);
    return null;
  }

  /// Across, or straight along.
  Crossing? _planeExtruded(PlaneSurface p, ExtrudedSurface s) {
    final n = p.frame.z, f = s.frame, up = n.dot(f.z);
    if (up.abs() > 0.05) {
      // Every point moves straight along to the plane.
      return (
        curves: [
          SplineCurve(
            s.curve.map((q) {
              final o = f.at(q.x, q.y);
              return o - f.z * (p.distance(o) / up);
            }),
          ),
        ],
        corners: const [],
      );
    }
    if (up.abs() * size >= slack) return null;
    final at = _through(s.curve, (q) => p.distance(f.at(q.x, q.y)));
    if (at == null) return null;
    return (
      curves: [for (final q in at) LineCurve(f.at(q.x, q.y), f.z)],
      corners: const [],
    );
  }

  /// Square to the axis.
  Crossing? _planeTurned(PlaneSurface p, TurnedSurface s) {
    final n = p.frame.z, f = s.frame;
    if (n.cross(f.z).length * size >= slack) return null;
    final h = -p.distance(f.origin) / n.dot(f.z);
    final at = _through(s.curve, (q) => q.y - h);
    if (at == null || at.any((q) => q.x < slack)) return null;
    return (
      curves: [
        for (final q in at) EllipseCurve.circle(f.at(0, 0, q.y), f.x, f.y, q.x),
      ],
      corners: const [],
    );
  }

  /// Points where [c] goes through zero of [f], but for those where it only
  /// touches. Null when that isn't clear.
  List<CadVec3>? _through(BSpline c, double Function(CadVec3) f) {
    // Faces can reach past the ends of the curve by a hair.
    final more = 100 * tolerance / c.length * (c.to - c.from);
    final roots = functionRoots(
      (t) => f(c.at(t).$1),
      c.from - more,
      c.to + more,
      tolerance,
      samples: 48 + 8 * c.stops.length,
    );
    if (roots == null || roots.any((r) => r.touching)) return null;
    return [for (final r in roots) c.at(r.at).$1];
  }

  Crossing _planes(PlaneSurface a, PlaneSurface b) {
    final n = a.frame.z, m = b.frame.z, d = n.cross(m);
    final s = d.length;
    if (s * size < slack) return _none;
    // The point of the line nearest a's origin.
    final along = d * (1 / s), side = along.cross(n);
    final p = a.frame.origin;
    final o = p - side * (b.distance(p) / side.dot(m));
    return (curves: [LineCurve(o, along)], corners: const []);
  }

  /// A frame whose Z axis both surfaces are round about, if there is one.
  Frame3? _sharedAxis(Surface a, Surface b) {
    if (a is SphereSurface && b is SphereSurface) {
      final d = b.frame.origin - a.frame.origin;
      return d.length < slack ? null : frameAt(a.frame.origin, d);
    }
    if (a is SphereSurface || b is PlaneSurface) {
      if (b is! SphereSurface && a is! PlaneSurface) return _sharedAxis(b, a);
    }
    final z = switch (a) {
      PlaneSurface() when b is SphereSurface => a.frame.z,
      PlaneSurface() => b.frame.z,
      _ => a.frame.z,
    };
    final o = a is PlaneSurface ? b.frame.origin : a.frame.origin;
    bool round(Surface s) {
      final off = s.frame.origin - o;
      final aside = off.cross(z).length;
      return switch (s) {
        SphereSurface() => aside < slack,
        PlaneSurface() => s.frame.z.cross(z).length * size < slack,
        _ => s.frame.z.cross(z).length * size < slack && aside < slack,
      };
    }

    return round(a) && round(b) ? frameAt(o, z) : null;
  }

  /// Surfaces about one axis cross in circles, found where the lines and
  /// circles that make the surfaces cross.
  Crossing _rings(Frame3 axis, Surface a, Surface b) {
    // A line as point and direction, or a circle as centre and radius, in
    // distance from the axis (x) and height (y).
    (CadVec3, CadVec3?, double) profile(Surface s) {
      final h = axis.local(s.frame.origin).z;
      final up = s.frame.z.dot(axis.z).sign;
      return switch (s) {
        PlaneSurface() => (CadVec3(0, h), const CadVec3(1, 0), 0),
        CylinderSurface() => (CadVec3(s.radius, h), const CadVec3(0, 1), 0),
        ConeSurface() => (
          CadVec3(s.radius, h),
          CadVec3(math.sin(s.slope), math.cos(s.slope) * up),
          0,
        ),
        SphereSurface() => (CadVec3(0, h), null, s.radius),
        _ => (CadVec3((s as TorusSurface).radius, h), null, s.tube),
      };
    }

    final (p, d, r) = profile(a);
    final (q, e, t) = profile(b);
    final points = <CadVec3>[];
    if (d != null && e != null) {
      final c = d.x * e.y - d.y * e.x;
      if (c.abs() * size < slack) return _none;
      final k = ((q.x - p.x) * e.y - (q.y - p.y) * e.x) / c;
      points.add(p + d * k);
    } else if (d != null) {
      points.addAll(_lineCircle(p, d, q, t));
    } else if (e != null) {
      points.addAll(_lineCircle(q, e, p, r));
    } else {
      points.addAll(_circles(p, r, q, t));
    }
    return (
      curves: [
        for (final c in points)
          // Nearer the axis is a touch at a point, further over on the other
          // side of it doesn't exist.
          if (c.x > tolerance)
            EllipseCurve.circle(axis.at(0, 0, c.y), axis.x, axis.y, c.x),
      ],
      corners: const [],
    );
  }

  List<CadVec3> _lineCircle(CadVec3 p, CadVec3 d, CadVec3 c, double r) {
    final k = (c - p).dot(d), foot = p + d * k, off = (foot - c).length;
    if (off > r - tolerance) return const [];
    final h = math.sqrt(r * r - off * off);
    return [foot - d * h, foot + d * h];
  }

  List<CadVec3> _circles(CadVec3 p, double r, CadVec3 q, double t) {
    final d = q - p, l = d.length;
    if (l < slack || l > r + t - tolerance || l < (r - t).abs() + tolerance) {
      return const [];
    }
    final along = d * (1 / l), k = (l * l + r * r - t * t) / (2 * l);
    final h = math.sqrt(math.max(0, r * r - k * k));
    final side = CadVec3(-along.y, along.x) * h;
    return [p + along * k + side, p + along * k - side];
  }

  Crossing? _planeCylinder(PlaneSurface a, CylinderSurface b) {
    final n = a.frame.z, k = b.frame.z, r = b.radius, c = n.dot(k);
    if (c.abs() * size < slack) {
      // Along the cylinder: two lines.
      final off = a.distance(b.frame.origin);
      if (off.abs() > r - tolerance) return _none;
      final foot = b.frame.origin - n * off;
      final side = n.cross(k).normalized() * math.sqrt(r * r - off * off);
      return (
        curves: [LineCurve(foot + side, k), LineCurve(foot - side, k)],
        corners: const [],
      );
    }
    // Far too long to be handled as an ellipse with any accuracy.
    if (c.abs() < 1e-4) return null;
    return (
      curves: [_slice(n, a.distance(b.frame.origin), b)],
      corners: const [],
    );
  }

  /// The ellipse where the plane with normal [n], which is [off] below the
  /// cylinder's origin, cuts it.
  EllipseCurve _slice(CadVec3 n, double off, CylinderSurface s) {
    final k = s.frame.z, c = n.dot(k);
    final minor = k.cross(n).normalized(), major = n.cross(minor);
    return EllipseCurve(
      s.frame.origin - k * (off / c),
      major,
      minor,
      s.radius / c.abs(),
      s.radius,
    );
  }

  Crossing? _planeCone(PlaneSurface a, ConeSurface b) {
    final n = a.frame.z, k = b.frame.z * b.slope.sign, tip = b.tip;
    final half = b.slope.abs(), c = n.dot(k), off = a.distance(tip);
    // Everything in the plane through the axis square to the cutting plane:
    // the cut's highest and lowest points are on its two rulings.
    final across = n - k * c, s = across.length;
    final side = across * (1 / s);
    final tan = math.tan(half);
    if (off.abs() < tolerance * math.min(1, math.sin(half) * 10)) {
      // Through the tip: rulings where the plane is flatter than they are.
      final x = -c / (tan * s);
      if (x.abs() >= 1 - 1e-12) return _none;
      final y = math.sqrt(1 - x * x), w = k.cross(side);
      // Too close together to be more than a touch.
      if (y * tan * size < tolerance) return _none;
      LineCurve ruling(double y) =>
          LineCurve(tip, (k + (side * x + w * y) * tan).normalized());
      return (curves: [ruling(y), ruling(-y)], corners: const []);
    }
    if (off.abs() < tolerance) {
      throw const SolidException(
        'A flat face passes too close to the tip of a cone.',
      );
    }
    // Distance along the axis to where each ruling meets the plane.
    final u = c + s * tan, v = c - s * tan;
    if (u * v <= 1e-4 * c * c) return null;
    final hu = -off / u, hv = -off / v;
    if (hu < 0) return _none;
    final p = tip + (k + side * tan) * hu, q = tip + (k - side * tan) * hv;
    final m = (p + q) * 0.5, d = m - tip;
    final h = d.dot(k), r = h * tan, aside = (d - k * h).length;
    return (
      curves: [
        EllipseCurve(
          m,
          (p - q).normalized(),
          k.cross(n).normalized(),
          (p - q).length / 2,
          math.sqrt(r * r - aside * aside),
        ),
      ],
      corners: const [],
    );
  }

  Crossing? _cylinders(CylinderSurface a, CylinderSurface b) {
    final k = a.frame.z, m = b.frame.z, w = k.cross(m);
    final o = a.frame.origin, d = b.frame.origin - o;
    if (w.length * size < slack) {
      final f = a.frame;
      final c = CadVec3(d.dot(f.x), d.dot(f.y));
      return (
        curves: [
          for (final p in _circles(CadVec3.zero, a.radius, c, b.radius))
            LineCurve(f.at(p.x, p.y), k),
        ],
        corners: const [],
      );
    }
    final n = w.normalized();
    if ((a.radius - b.radius).abs() > slack || d.dot(n).abs() > slack) {
      return null;
    }
    // Equal pipes meeting on their centre lines cross in two flat ellipses.
    final t = d.cross(m).dot(n) / w.length;
    final p = o + k * t;
    final curves = <Curve3>[];
    for (final normal in [k - m, k + m]) {
      final u = normal.normalized();
      if (u.dot(k).abs() < 1e-4) return null;
      curves.add(_slice(u, (o - p).dot(u), a));
    }
    return (curves: curves, corners: [p + n * a.radius, p - n * a.radius]);
  }
}

/// Follows a crossing step by step in space.
class _Tracer {
  _Tracer(this.a, this.b, this.tolerance) {
    // Both faces are in here, with some room for the last step.
    final p = a.bounds, q = b.bounds;
    region = Box3()
      ..add(
        CadVec3(
          math.max(p.lo.x, q.lo.x),
          math.max(p.lo.y, q.lo.y),
          math.max(p.lo.z, q.lo.z),
        ),
      )
      ..add(
        CadVec3(
          math.min(p.hi.x, q.hi.x),
          math.min(p.hi.y, q.hi.y),
          math.min(p.hi.z, q.hi.z),
        ),
      );
    margin = 100 * tolerance;
    reach = region.diagonal + margin;
    for (final (s, t) in [(a.surface, b.surface), (b.surface, a.surface)]) {
      if (s.tip case final tip? when t.distance(tip).abs() < 0.01 * tolerance) {
        _tips.add(tip);
      }
    }
  }

  final SolidFace a, b;
  final double tolerance;
  late final Box3 region;
  late final double margin, reach;

  /// Tips of cones that are on the other surface, where a crossing ends.
  final _tips = <CadVec3>[];

  /// Points where the surfaces touch and the crossing goes several ways.
  final pinches = <CadVec3>[];

  List<CrossingCurve> trace(List<CadVec3> seeds) {
    final curves = <CrossingCurve>[];
    for (final p in [...seeds, ..._search()]) {
      if (!region.contains(p, margin) || _nearAxis(p)) continue;
      final start = ontoBoth(a.surface, b.surface, p);
      if (start == null) continue;
      if (curves.any(
        (c) => (c.at(c.nearest(start)) - start).length < tolerance,
      )) {
        continue;
      }
      if (_tips.any((t) => (t - start).length < 1e-3 * reach)) continue;
      if (_slant(start) < 1e-4 && _pinch(start, 1e-3 * reach) != null) {
        // The ways out of here have other seeds.
        continue;
      }
      if (_follow(start) case final c?) curves.add(c);
    }
    return curves;
  }

  static const _grid = 32;

  /// Points on every crossing within the smaller face: where the other
  /// surface changes sides between points of a grid, and where it dips
  /// through between them.
  List<CadVec3> _search() {
    var lo = const CadVec3(double.infinity, double.infinity);
    var hi = const CadVec3(double.negativeInfinity, double.negativeInfinity);
    for (final l in a.outline) {
      for (final s in l) {
        lo = CadVec3(
          math.min(lo.x, s.a.x - s.sag),
          math.min(lo.y, s.a.y - s.sag),
        );
        hi = CadVec3(
          math.max(hi.x, s.a.x + s.sag),
          math.max(hi.y, s.a.y + s.sag),
        );
      }
    }
    const n = _grid;
    // A cell more all round, so that every dip has neighbours, and off the
    // round fractions, where symmetrical shapes tend to meet.
    final cell = CadVec3(
      (hi.x - lo.x) / (n - 2.53),
      (hi.y - lo.y) / (n - 2.47),
    );
    lo = lo - cell * 1.237;
    CadVec3 node(int i, int j) => CadVec3(lo.x + cell.x * i, lo.y + cell.y * j);
    double off(CadVec3 q) => b.surface.distance(a.fromChart(q));
    final v = [
      for (var i = 0; i <= n; i++)
        [for (var j = 0; j <= n; j++) off(node(i, j))],
    ];
    final out = <CadVec3>[];
    void between(CadVec3 p, CadVec3 q) {
      final low = off(p) < 0;
      for (var i = 0; i < 50; i++) {
        final m = (p + q) * 0.5;
        if (off(m) < 0 == low) {
          p = m;
        } else {
          q = m;
        }
      }
      out.add(a.fromChart((p + q) * 0.5));
    }

    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= n; j++) {
        final low = v[i][j] < 0;
        if (i < n && v[i + 1][j] < 0 != low) {
          between(node(i, j), node(i + 1, j));
        }
        if (j < n && v[i][j + 1] < 0 != low) {
          between(node(i, j), node(i, j + 1));
        }
        final here = v[i][j].abs();
        var dip = true;
        for (var k = 0; k < 9 && dip; k++) {
          final x = i + k % 3 - 1, y = j + k ~/ 3 - 1;
          if (x < 0 || y < 0 || x > n || y > n) continue;
          final w = v[x][y];
          dip = w < 0 == low && w.abs() >= here;
        }
        if (!dip) continue;
        // Walk downhill to see whether it comes through.
        final sign = low ? -1.0 : 1.0;
        var q = node(i, j), best = here, step = 0.5;
        // A long shallow valley could take forever.
        for (var left = 300; left > 0 && step > 1e-7 && best > 0; left--) {
          var moved = false;
          for (var k = 0; k < 9; k++) {
            final p = CadVec3(
              q.x + cell.x * step * (k % 3 - 1),
              q.y + cell.y * step * (k ~/ 3 - 1),
            );
            final w = off(p) * sign;
            if (w < best) {
              best = w;
              q = p;
              moved = true;
            }
          }
          if (!moved) step /= 2;
        }
        if (best > 0) {
          // Valleys can be long, so the bottom may be far along.
          if (_level(a.fromChart(q), reach) case final m?) {
            if (b.surface.distance(m) * sign < best) {
              q = a.toChart(m);
              best = off(q) * sign;
            }
          }
        }
        // Less than the tolerance through is only a touch.
        if (best < -tolerance) {
          between(q, node(i, j));
        } else if (best < 0) {
          // The deepest point decides, not the first below zero.
          var deep = best;
          for (step = 0.5; step > 1e-4; step /= 2) {
            for (var k = 0; k < 9; k++) {
              final p = CadVec3(
                q.x + cell.x * step * (k % 3 - 1),
                q.y + cell.y * step * (k ~/ 3 - 1),
              );
              final w = off(p) * sign;
              if (w < deep) {
                deep = w;
                q = p;
              }
            }
          }
          if (deep < -tolerance) between(q, node(i, j));
        }
      }
    }
    return out;
  }

  /// Sine of the angle between the surfaces at [p].
  double _slant(CadVec3 p) =>
      a.surface.normal(p).cross(b.surface.normal(p)).length;

  /// The point within [far] of [p] where the surfaces are parallel, if any:
  /// the middle of a dip, a bump or a saddle of one over the other.
  CadVec3? _level(CadVec3 p, double far) {
    final s = a.surface, t = b.surface;
    final (x, y, _) = ocsAxes(s.normal(p));
    CadVec3 at(double u, double v) => s.project(p + x * u + y * v);
    // How far the other normal leans along each axis; both 0 at the touch.
    (double, double) lean(double u, double v) {
      final q = at(u, v), n = s.normal(q), m = t.normal(q);
      return (m.dot(x - n * n.dot(x)), m.dot(y - n * n.dot(y)));
    }

    var u = 0.0, v = 0.0;
    final h = 1e-5 * reach;
    for (var i = 0; i < 30; i++) {
      final (f, g) = lean(u, v);
      final (f1, g1) = lean(u + h, v);
      final (f0, g0) = lean(u - h, v);
      final (f3, g3) = lean(u, v + h);
      final (f2, g2) = lean(u, v - h);
      final a = (f1 - f0) / (2 * h), b = (f3 - f2) / (2 * h);
      final c = (g1 - g0) / (2 * h), d = (g3 - g2) / (2 * h);
      final det = a * d - b * c;
      if (det == 0) return null;
      final du = (d * f - b * g) / det, dv = (a * g - c * f) / det;
      u -= du;
      v -= dv;
      if (u * u + v * v > far * far) return null;
      if (du.abs() + dv.abs() < 1e-13 * reach) break;
    }
    final q = at(u, v);
    return _slant(q) > 1e-7 ? null : q;
  }

  /// The point within [far] of [p] where the surfaces touch exactly, if any.
  CadVec3? _pinch(CadVec3 p, double far) {
    final q = _level(p, far);
    if (q == null) return null;
    // Anything but an exact touch is a near miss, with a gap that is far
    // wider than it is deep.
    final slack = 1e-14 * (reach + q.length);
    if (b.surface.distance(q).abs() > 10 * slack) return null;
    for (final o in pinches) {
      if ((o - q).length < tolerance) return o;
    }
    pinches.add(q);
    return q;
  }

  /// Direction of the crossing at [p].
  CadVec3 _along(CadVec3 p) {
    final d = a.surface.normal(p).cross(b.surface.normal(p));
    if (d.length < 1e-5) {
      throw const SolidException(
        'Two curved faces are too close to parallel where they meet.',
      );
    }
    return d.normalized();
  }

  CrossingCurve? _follow(CadVec3 start) {
    final (forward, closed) = _walk(start, 1);
    if (closed) {
      return CrossingCurve(a.surface, b.surface, forward, closed: true);
    }
    final (back, _) = _walk(start, -1);
    final points = [...back.reversed, ...forward.skip(1)];
    if (points.length < 2) return null;
    return CrossingCurve(a.surface, b.surface, points, closed: false);
  }

  /// Whether [p] is so far inside a bend that its end, which has no
  /// direction on the axis, isn't there any more.
  bool _nearAxis(CadVec3 p) => [a.surface, b.surface].any((s) {
    if (s is! BendEndSurface) return false;
    final q = s.toChart(p);
    return q.length < s.inner / 2;
  });

  /// Points from [start] to where the crossing leaves the region or comes
  /// back round.
  (List<CadVec3>, bool) _walk(CadVec3 start, double way) {
    final out = [start];
    var p = start, d = _along(start) * way;
    final first = d;
    var h = reach / 50;
    while (out.length < 20000) {
      for (final t in _tips) {
        final l = (t - p).length;
        if (l < reach / 16 && (t - p).normalized().dot(d) > 0.999) {
          out.add(t);
          return (out, false);
        }
      }
      if (_slant(p) < 0.3) {
        final s = _pinch(p, reach / 8);
        final ahead = s == null ? 0.0 : (s - p).normalized().dot(d);
        if (s != null && ahead > 0.98 && (s - p).length > tolerance) {
          out.add(s);
          return (out, false);
        }
      }
      final q = ontoBoth(a.surface, b.surface, p + d * h);
      final e = q == null ? null : _along(q) * way;
      final l = q == null ? 0.0 : (q - p).length;
      if (q == null ||
          e!.dot(d) < 0.995 ||
          l < 0.7 * h ||
          l > 1.4 * h ||
          (q - p).dot(d) < 0.99 * l) {
        h /= 2;
        if (h < 1e-7 * reach) {
          throw const SolidException(
            'Could not follow the line where two curved faces meet.',
          );
        }
        continue;
      }
      // Back at the start, somewhere along this step?
      final home = start - p;
      if (out.length > 2 &&
          home.length <= l * 1.01 &&
          home.dot(d) > 0 &&
          first.dot(d) > 0.9) {
        out.add(start);
        return (out, true);
      }
      out.add(q);
      p = q;
      final turn = e.dot(d);
      d = e;
      if (!region.contains(p, margin) || _nearAxis(p)) return (out, false);
      if (turn > 0.9992) h = math.min(h * 1.5, reach / 16);
    }
    throw const SolidException(
      'Could not follow the line where two curved faces meet.',
    );
  }
}
