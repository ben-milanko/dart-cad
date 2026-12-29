import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'curve.dart';
import 'frame.dart';
import 'surface.dart';

/// A surface of any kind that STEP files have, by two parameters. Its normal
/// is that of the first direction crossed with the second.
///
/// Unlike [Surface] it can go all the way round, and come to a point.
abstract class StepSurface {
  const StepSurface();

  CadVec3 at(double u, double v);

  /// The parameters of the point nearest [p], roughly for one off it.
  (double, double) foot(CadVec3 p);

  /// How long a parameter goes on before the surface repeats.
  double? get periodU => null;
  double? get periodV => null;

  /// Where v makes the surface a single point.
  List<double> get poles => const [];

  /// Where u does.
  List<double> get polesU => const [];

  /// Whether u or v runs straight.
  bool get straightU => false;
  bool get straightV => false;

  bool get isFlat => straightU && straightV;

  /// The normal at [u] and [v], zero where there is none.
  CadVec3 normal(double u, double v, double du, double dv) {
    // Across a small step both ways, which any surface can do.
    final a = at(u + du, v) - at(u - du, v);
    final b = at(u, v + dv) - at(u, v - dv);
    return a.cross(b).normalized();
  }
}

class StepPlane extends StepSurface {
  const StepPlane(this.frame);

  final Frame3 frame;

  @override
  CadVec3 at(double u, double v) => frame.at(u, v);

  @override
  (double, double) foot(CadVec3 p) {
    final l = frame.local(p);
    return (l.x, l.y);
  }

  @override
  bool get straightU => true;
  @override
  bool get straightV => true;
}

/// A cylinder, or with a [slope] one side of a cone. Across it is an ellipse
/// when its [ratio] isn't 1.
class StepCone extends StepSurface {
  const StepCone(this.frame, this.radius, [this.slope = 0, this.ratio = 1]);

  final Frame3 frame;
  final double radius;

  /// How much the radius grows for each unit up.
  final double slope;

  /// The size along the frame's Y axis by that along X.
  final double ratio;

  @override
  CadVec3 at(double u, double v) {
    final r = radius + v * slope;
    return frame.at(r * math.cos(u), ratio * r * math.sin(u), v);
  }

  @override
  (double, double) foot(CadVec3 p) {
    final l = frame.local(p);
    return (math.atan2(l.y / ratio, l.x), l.z);
  }

  @override
  double get periodU => 2 * math.pi;
  @override
  List<double> get poles => slope == 0 ? const [] : [-radius / slope];
  @override
  bool get straightV => true;
}

class StepSphere extends StepSurface {
  const StepSphere(this.frame, this.radius);

  final Frame3 frame;
  final double radius;

  @override
  CadVec3 at(double u, double v) {
    final r = radius * math.cos(v);
    return frame.at(r * math.cos(u), r * math.sin(u), radius * math.sin(v));
  }

  @override
  (double, double) foot(CadVec3 p) {
    final l = frame.local(p);
    return (
      math.atan2(l.y, l.x),
      math.atan2(l.z, math.sqrt(l.x * l.x + l.y * l.y)),
    );
  }

  @override
  double get periodU => 2 * math.pi;
  @override
  List<double> get poles => const [-math.pi / 2, math.pi / 2];
}

class StepTorus extends StepSurface {
  const StepTorus(this.frame, this.radius, this.tube);

  final Frame3 frame;
  final double radius, tube;

  @override
  CadVec3 at(double u, double v) {
    final r = radius + tube * math.cos(v);
    return frame.at(r * math.cos(u), r * math.sin(u), tube * math.sin(v));
  }

  @override
  (double, double) foot(CadVec3 p) {
    final l = frame.local(p);
    final r = math.sqrt(l.x * l.x + l.y * l.y);
    return (math.atan2(l.y, l.x), math.atan2(l.z, r - radius));
  }

  @override
  double get periodU => 2 * math.pi;
  @override
  double get periodV => 2 * math.pi;
}

/// What [curve] passes over as it moves along [along].
class StepExtrusion extends StepSurface {
  StepExtrusion(this.curve, this.along);

  final Curve3 curve;
  final CadVec3 along;

  @override
  CadVec3 at(double u, double v) => curve.at(u) + along * v;

  @override
  (double, double) foot(CadVec3 p) {
    var u = 0.0, v = 0.0;
    for (var i = 0; i < 100; i++) {
      u = curve.nearest(p - along * v);
      final next = (p - curve.at(u)).dot(along) / along.dot(along);
      final done = (next - v).abs() * along.length < 1e-9;
      v = next;
      if (done) break;
    }
    return (u, v);
  }

  @override
  double? get periodU => _periodOf(curve);
  @override
  bool get straightU => curve is LineCurve;
  @override
  bool get straightV => true;
}

/// What [curve] passes over as it turns about the [axis]' Z axis: u is the
/// angle and v is along the curve.
class StepRevolution extends StepSurface {
  /// With a [range], only that part of the curve is used.
  StepRevolution(this.axis, this.curve, {this.range}) {
    // The curve is on one side of the axis, but for what is on it. Its point
    // furthest out tells which. A circle across the axis is on both, and it
    // is where it starts that counts.
    var most = 0.0;
    for (final t in _samples) {
      final l = axis.local(curve.at(t));
      final r = math.sqrt(l.x * l.x + l.y * l.y);
      if (r > most) {
        most = r;
        _side = math.atan2(l.y, l.x);
      }
    }
    for (final t in {_samples.first, _samples.last}) {
      if (_off(t) < 1e-7 * most) poles.add(t);
    }
    if (curve case LineCurve(:final origin, :final direction)) {
      final o = axis.local(origin);
      final d = axis.local(axis.origin + direction);
      final k = d.x * d.x + d.y * d.y;
      if (k > 1e-18) {
        final t = -(o.x * d.x + o.y * d.y) / k;
        if (_off(t) < 1e-7 * most) poles.add(t);
      }
    }
    if (curve is EllipseCurve) {
      // Only one with its centre on the axis reaches it square on.
      for (var i = 0; i < 4; i++) {
        final up = (axis.z * (i.isEven ? 1 : -1)) * most * 2;
        final t = curve.nearest(axis.origin + up * (i < 2 ? 1 : 100));
        if (_off(t) < 1e-7 * most && poles.every((p) => (p - t).abs() > 1e-6)) {
          poles.add(t);
        }
      }
    }
  }

  final Frame3 axis;
  final Curve3 curve;
  final (double, double)? range;
  double _side = 0;

  @override
  final poles = <double>[];

  double _off(double t) {
    final l = axis.local(curve.at(t));
    return math.sqrt(l.x * l.x + l.y * l.y);
  }

  late final List<double> _samples = switch (curve) {
    _ when range != null => [
      for (var i = 0; i <= 32; i++)
        range!.$1 + (range!.$2 - range!.$1) * i / 32,
    ],
    SplineCurve(:final spline) => [
      for (var i = 0; i <= 32; i++)
        spline.from + (spline.to - spline.from) * i / 32,
    ],
    _ => [
      for (var i = 0; i <= 32; i++) (i.isEven ? i : -i - 1) ~/ 2 * math.pi / 16,
    ],
  };

  CadVec3 _turn(CadVec3 p, double angle) {
    final l = axis.local(p), c = math.cos(angle), s = math.sin(angle);
    return axis.at(l.x * c - l.y * s, l.x * s + l.y * c, l.z);
  }

  @override
  CadVec3 at(double u, double v) => _turn(curve.at(v), u);

  @override
  (double, double) foot(CadVec3 p) {
    final l = axis.local(p);
    // Measure from the generator in one atan2. Subtracting two angles
    // puts a seam at the world's negative X axis as well as the model's,
    // leaving sliver triangles near a cone's tip on some platforms.
    final c = math.cos(_side), s = math.sin(_side);
    final u = math.atan2(l.y * c - l.x * s, l.x * c + l.y * s);
    final v = curve.nearest(_turn(p, -u));
    if (curve is! EllipseCurve) return (u, v);
    // A circle across the axis is on both sides of it.
    final w = curve.nearest(_turn(p, -u - math.pi));
    return (at(u, v) - p).length <= (at(u + math.pi, w) - p).length + 1e-9
        ? (u, v)
        : (u + math.pi, w);
  }

  @override
  double get periodU => 2 * math.pi;
  @override
  double? get periodV => _periodOf(curve);
  @override
  bool get straightV => curve is LineCurve;
}

class StepSpline extends StepSurface {
  StepSpline(this.surface) {
    final s = surface;
    var size = 0.0;
    final first = s.poles.first.first;
    for (final c in s.poles) {
      for (final p in c) {
        size = math.max(size, (p - first).length);
      }
    }
    bool same(CadVec3 a, CadVec3 b) => (a - b).length <= 1e-6 * size;
    final us = [
      for (var i = 0; i <= 8; i++) s.fromU + (s.toU - s.fromU) * i / 8,
    ];
    final vs = [
      for (var i = 0; i <= 8; i++) s.fromV + (s.toV - s.fromV) * i / 8,
    ];
    if (vs.every((v) => same(at(s.fromU, v), at(s.toU, v)))) {
      _periodU = s.toU - s.fromU;
    }
    if (us.every((u) => same(at(u, s.fromV), at(u, s.toV)))) {
      _periodV = s.toV - s.fromV;
    }
    for (final v in [s.fromV, s.toV]) {
      if (us.every((u) => same(at(u, v), at(us.first, v)))) poles.add(v);
    }
    for (final u in [s.fromU, s.toU]) {
      if (vs.every((v) => same(at(u, v), at(u, vs.first)))) polesU.add(u);
    }
  }

  /// The surface with its first and last knots as many times as
  /// [SplineSurface] wants them. With a [range], from and to u and then v, only
  /// that part of it.
  static StepSpline? clamped(
    int du,
    List<double> ku,
    int dv,
    List<double> kv,
    List<List<CadVec3>> poles,
    List<List<double>>? weights, [
    (double, double, double, double)? range,
  ]) {
    if (!(ku[du] < ku[poles.length] && kv[dv] < kv[poles.first.length])) {
      return null;
    }
    final (u0, u1, v0, v1) =
        range ?? (ku[du], ku[poles.length], kv[dv], kv[poles.first.length]);
    if (!(u0 < u1 && v0 < v1)) return null;
    bool open(List<double> k, int d, double from, double to) =>
        k[0] != from ||
        k[d] != from ||
        k.last != to ||
        k[k.length - 1 - d] != to;
    if (open(kv, dv, v0, v1)) {
      final rows = [
        for (final (i, r) in poles.indexed)
          BSpline(dv, kv, r, weights?[i]).part(v0, v1),
      ];
      poles = [for (final r in rows) r.poles];
      if (weights != null) weights = [for (final r in rows) r.weights!];
      kv = rows.first.knots;
    }
    if (open(ku, du, u0, u1)) {
      final n = poles.first.length;
      final columns = [
        for (var j = 0; j < n; j++)
          BSpline(
            du,
            ku,
            [for (final r in poles) r[j]],
            [for (var i = 0; i < poles.length; i++) weights?[i][j] ?? 1],
          ).part(u0, u1),
      ];
      poles = [
        for (var i = 0; i < columns.first.poles.length; i++)
          [for (final c in columns) c.poles[i]],
      ];
      if (weights != null) {
        weights = [
          for (var i = 0; i < poles.length; i++)
            [for (final c in columns) c.weights![i]],
        ];
      }
      ku = columns.first.knots;
    }
    return StepSpline(SplineSurface(du, ku, dv, kv, poles, weights));
  }

  final SplineSurface surface;
  double? _periodU, _periodV;

  @override
  final poles = <double>[];
  @override
  final polesU = <double>[];

  /// Within the surface when it goes all the way round.
  double _wrap(double t, double from, double? period) => period == null
      ? t
      : t - period * ((t - from) / period - 1e-12).floorToDouble();

  @override
  CadVec3 at(double u, double v) => surface
      .at(_wrap(u, surface.fromU, _periodU), _wrap(v, surface.fromV, _periodV))
      .p;

  @override
  (double, double) foot(CadVec3 p) {
    final (u, v) = surface.foot(p);
    if (u.isFinite && v.isFinite) return (u, v);
    // It ran into a place where the surface comes to a point. Short steps
    // from the nearest of an even grid don't.
    final s = surface;
    final wide = s.toU - s.fromU, tall = s.toV - s.fromV;
    var best = (s.fromU, s.fromV), least = double.infinity;
    void offer(double a, double b) {
      final x = a.clamp(s.fromU, s.toU), y = b.clamp(s.fromV, s.toV);
      final d = (s.at(x, y).p - p).length;
      if (d < least) {
        least = d;
        best = (x, y);
      }
    }

    for (var i = 0; i <= 24; i++) {
      for (var j = 0; j <= 24; j++) {
        offer(s.fromU + wide * i / 24, s.fromV + tall * j / 24);
      }
    }
    for (var h = 1 / 24; h > 1e-12; h /= 2) {
      for (var again = true; again;) {
        final (a, b) = best;
        for (final (i, j) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          offer(a + i * h * wide, b + j * h * tall);
        }
        again = best != (a, b);
      }
    }
    return best;
  }

  @override
  double? get periodU => _periodU;
  @override
  double? get periodV => _periodV;
}

/// [base] moved along its normal by [distance].
class StepOffset extends StepSurface {
  const StepOffset(this.base, this.distance);

  final StepSurface base;
  final double distance;

  @override
  CadVec3 at(double u, double v) {
    const h = 1e-5;
    return base.at(u, v) + base.normal(u, v, h, h) * distance;
  }

  @override
  (double, double) foot(CadVec3 p) => base.foot(p);

  @override
  double? get periodU => base.periodU;
  @override
  double? get periodV => base.periodV;
  @override
  List<double> get poles => base.poles;
  @override
  List<double> get polesU => base.polesU;
  @override
  bool get straightU => base.straightU;
  @override
  bool get straightV => base.straightV;
}

/// [base] with u and v the other way round, which turns its normal over.
class StepSwapped extends StepSurface {
  const StepSwapped(this.base);

  final StepSurface base;

  @override
  CadVec3 at(double u, double v) => base.at(v, u);

  @override
  (double, double) foot(CadVec3 p) {
    final (u, v) = base.foot(p);
    return (v, u);
  }

  @override
  double? get periodU => base.periodV;
  @override
  double? get periodV => base.periodU;
  @override
  List<double> get poles => base.polesU;
  @override
  List<double> get polesU => base.poles;
  @override
  bool get straightU => base.straightV;
  @override
  bool get straightV => base.straightU;
}

double? _periodOf(Curve3 c) {
  if (c is! SplineCurve) return c.period;
  final s = c.spline;
  return (s.start - s.end).length <= 1e-7 * s.length ? s.to - s.from : null;
}
