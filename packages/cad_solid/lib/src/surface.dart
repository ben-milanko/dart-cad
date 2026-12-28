import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'frame.dart';

/// An exact, unbounded surface that a face of a solid lies on.
///
/// Each surface has a chart: a flat picture of the part around the
/// [frame]'s X axis (around `midTube` as well for a torus). Faces never
/// cover more than about half a turn, so their picture has no seams and no
/// poles, and it is counter-clockwise seen from the [normal]'s side.
sealed class Surface {
  const Surface(this.frame);

  final Frame3 frame;

  /// Signed distance from [p], positive on the side of the [normal].
  double distance(CadVec3 p);

  /// Unit normal at (or nearest to) [p].
  CadVec3 normal(CadVec3 p);

  /// Position in the chart of a point on the surface; z is 0.
  CadVec3 toChart(CadVec3 p);

  /// The point on the surface at [q] in the chart.
  CadVec3 fromChart(CadVec3 q);

  Surface moved(Frame3 m);

  /// The one point where it has no normal, if there is one.
  CadVec3? get tip => null;

  /// The nearest point on the surface.
  CadVec3 project(CadVec3 p) => p - normal(p) * distance(p);
}

class PlaneSurface extends Surface {
  const PlaneSurface(super.frame);

  @override
  double distance(CadVec3 p) => (p - frame.origin).dot(frame.z);

  @override
  CadVec3 normal(CadVec3 p) => frame.z;

  @override
  CadVec3 toChart(CadVec3 p) {
    final d = p - frame.origin;
    return CadVec3(d.dot(frame.x), d.dot(frame.y));
  }

  @override
  CadVec3 fromChart(CadVec3 q) => frame.at(q.x, q.y);

  @override
  PlaneSurface moved(Frame3 m) => PlaneSurface(m.moveFrame(frame));
}

/// A surface made by turning a line or circle about the [frame]'s Z axis.
sealed class RevolvedSurface extends Surface {
  const RevolvedSurface(super.frame);

  /// Unit vector from the axis towards [p]; X for a point on the axis.
  CadVec3 radial(CadVec3 p) {
    final d = p - frame.origin;
    final x = d.dot(frame.x), y = d.dot(frame.y);
    final r = math.sqrt(x * x + y * y);
    return r == 0 ? frame.x : frame.x * (x / r) + frame.y * (y / r);
  }

  /// Distance from the axis and height along it.
  (double, double) profile(CadVec3 p) {
    final d = p - frame.origin;
    final x = d.dot(frame.x), y = d.dot(frame.y);
    return (math.sqrt(x * x + y * y), d.dot(frame.z));
  }

  /// Angle about the axis from X, in -pi to pi.
  double turn(CadVec3 p) {
    final d = p - frame.origin;
    return math.atan2(d.dot(frame.y), d.dot(frame.x));
  }

  CadVec3 _atTurn(double angle, double r, double z) =>
      frame.at(r * math.cos(angle), r * math.sin(angle), z);
}

class CylinderSurface extends RevolvedSurface {
  const CylinderSurface(super.frame, this.radius);

  final double radius;

  @override
  double distance(CadVec3 p) => profile(p).$1 - radius;

  @override
  CadVec3 normal(CadVec3 p) => radial(p);

  @override
  CadVec3 toChart(CadVec3 p) => CadVec3(turn(p) * radius, profile(p).$2);

  @override
  CadVec3 fromChart(CadVec3 q) => _atTurn(q.x / radius, radius, q.y);

  @override
  CylinderSurface moved(Frame3 m) =>
      CylinderSurface(m.moveFrame(frame), radius);
}

/// One side of a cone, from its tip outwards: [radius] at the frame's
/// origin, growing along Z with the tangent of [slope]. The slope is
/// negative for a cone that narrows upwards, and never 0.
class ConeSurface extends RevolvedSurface {
  const ConeSurface(super.frame, this.radius, this.slope);

  final double radius, slope;

  double get _sin => math.sin(slope.abs());

  @override
  CadVec3 get tip => frame.at(0, 0, -radius / math.tan(slope));

  @override
  double distance(CadVec3 p) {
    final (r, z) = profile(p);
    return (r - radius) * math.cos(slope) - z * math.sin(slope);
  }

  @override
  CadVec3 normal(CadVec3 p) =>
      radial(p) * math.cos(slope) - frame.z * math.sin(slope);

  // The cone rolled out flat about its tip, with the frame's origin height
  // at x = 0.
  @override
  CadVec3 toChart(CadVec3 p) {
    final (r, z) = profile(p);
    final up = slope.sign;
    final along = z * math.cos(slope) * up + (r - radius) * _sin;
    final a = turn(p) * _sin, s0 = radius / _sin;
    final h = math.sin(a / 2);
    return CadVec3(
      along * math.cos(a) - 2 * s0 * h * h,
      -up * (along + s0) * math.sin(a),
    );
  }

  @override
  CadVec3 fromChart(CadVec3 q) {
    final s0 = radius / _sin, x = q.x + s0;
    final s = math.sqrt(x * x + q.y * q.y);
    // s - s0 without cancellation when the cone is almost a cylinder.
    final along = s + s0 == 0
        ? 0.0
        : (q.x * (q.x + 2 * s0) + q.y * q.y) / (s + s0);
    final a = s == 0 ? 0.0 : math.atan2(-slope.sign * q.y, x) / _sin;
    return _atTurn(
      a,
      radius + along * _sin,
      along * math.cos(slope) * slope.sign,
    );
  }

  @override
  ConeSurface moved(Frame3 m) => ConeSurface(m.moveFrame(frame), radius, slope);
}

class SphereSurface extends RevolvedSurface {
  const SphereSurface(super.frame, this.radius);

  final double radius;

  @override
  double distance(CadVec3 p) => (p - frame.origin).length - radius;

  @override
  CadVec3 normal(CadVec3 p) {
    final d = p - frame.origin;
    return d.length == 0 ? frame.x : d.normalized();
  }

  // Seen from the point opposite X, which keeps circles round and has no
  // poles on this side.
  @override
  CadVec3 toChart(CadVec3 p) {
    final n = normal(p);
    final k = 2 * radius / math.max(1 + n.dot(frame.x), 1e-12);
    return CadVec3(n.dot(frame.y) * k, n.dot(frame.z) * k);
  }

  @override
  CadVec3 fromChart(CadVec3 q) {
    final y = q.x / (2 * radius), z = q.y / (2 * radius);
    final d = y * y + z * z, k = radius / (1 + d);
    return frame.at((1 - d) * k, 2 * y * k, 2 * z * k);
  }

  @override
  SphereSurface moved(Frame3 m) => SphereSurface(m.moveFrame(frame), radius);
}

/// A ring: a tube of radius [tube] whose centre line has radius [radius].
/// [midTube] is the angle around the tube at the middle of the chart, 0
/// being the outside and a quarter turn the top.
class TorusSurface extends RevolvedSurface {
  const TorusSurface(super.frame, this.radius, this.tube, this.midTube);

  final double radius, tube, midTube;

  @override
  double distance(CadVec3 p) {
    final (r, z) = profile(p);
    final d = r - radius;
    return math.sqrt(d * d + z * z) - tube;
  }

  @override
  CadVec3 normal(CadVec3 p) {
    final (r, z) = profile(p);
    final v = math.atan2(z, r - radius);
    return radial(p) * math.cos(v) + frame.z * math.sin(v);
  }

  @override
  CadVec3 toChart(CadVec3 p) {
    final (r, z) = profile(p);
    var v = math.atan2(z, r - radius) - midTube;
    v -= 2 * math.pi * (v / (2 * math.pi)).round();
    return CadVec3(turn(p) * radius, v * tube);
  }

  @override
  CadVec3 fromChart(CadVec3 q) {
    final v = q.y / tube + midTube;
    return _atTurn(
      q.x / radius,
      radius + tube * math.cos(v),
      tube * math.sin(v),
    );
  }

  @override
  TorusSurface moved(Frame3 m) =>
      TorusSurface(m.moveFrame(frame), radius, tube, midTube);
}

/// A straight side or an arc of up to a third of a turn, from [a] to [b] in
/// the XY plane, with the bulge of a polyline.
///
/// It is walked at the pace of a rational curve, from 0 to 1, and carries on
/// straight beyond both ends.
class LoftSide {
  LoftSide(this.a, this.b, this.bulge)
    : weight = (1 - bulge * bulge) / (1 + bulge * bulge) {
    final k = bulge / (1 - bulge * bulge);
    pole = CadVec3(
      (a.x + b.x) / 2 + (b.y - a.y) * k,
      (a.y + b.y) / 2 - (b.x - a.x) * k,
    );
  }

  final CadVec3 a, b;
  final double bulge;

  /// Where the tangents at the ends meet, and how strongly the curve is
  /// drawn there.
  late final CadVec3 pole;
  final double weight;

  /// The point, first and second derivative at [u].
  (CadVec3, CadVec3, CadVec3) at(double u) {
    final t = u.clamp(0.0, 1.0), s = 1 - t;
    final m = pole - a, e = b - a;
    // From a, which keeps the rounding small.
    final n = m * (2 * t * s * weight) + e * (t * t);
    final n1 = m * (2 * (s - t) * weight) + e * (2 * t);
    final n2 = m * (-4 * weight) + e * 2;
    final d = s * s + 2 * t * s * weight + t * t;
    final d1 = 2 * (s - t) * weight + 2 * (t - s);
    final d2 = 4 - 4 * weight;
    final p = n * (1 / d), v = (n1 - p * d1) * (1 / d);
    if (t != u) return (a + p + v * (u - t), v, CadVec3.zero);
    return (a + p, v, (n2 - v * (2 * d1) - p * d2) * (1 / d));
  }
}

/// The straight lines that join a side at the frame's origin, [low], to one
/// [height] further along its Z axis, [high]: a twisted plane, a slanted
/// cone, or what lies between a line and an arc.
///
/// Above and below, the surface soon turns straight up and down.
class LoftSurface extends Surface {
  LoftSurface(super.frame, this.height, this.low, this.high);

  final double height;
  final LoftSide low, high;

  /// The section that counts at a fraction [t] of the height, and how fast
  /// that changes. The lines may cross not far beyond their ends, so they
  /// are bent away from there.
  static (double, double) _level(double t) {
    const room = 0.05;
    final over = t - t.clamp(0.0, 1.0);
    if (over == 0) return (t, 1);
    final k = math.exp(-over.abs() / room);
    return (t - over + over.sign * room * (1 - k), k);
  }

  /// The curve at a fraction [t] of the height, as [LoftSide.at].
  (CadVec3, CadVec3, CadVec3) section(double u, double t) {
    final k = _level(t).$1;
    final (p, v, a) = low.at(u);
    final (q, w, b) = high.at(u);
    return (p + (q - p) * k, v + (w - v) * k, a + (b - a) * k);
  }

  static const _pieces = 8;

  /// Points and directions of both sides in even steps.
  late final _steps = [
    for (var i = 0; i <= _pieces; i++)
      (low.at(i / _pieces), high.at(i / _pieces)),
  ];

  /// The place on the section at [t] nearest to [q].
  double _foot(CadVec3 q, double t) {
    final level = _level(t).$1;
    // Uphill or downhill after each step, and how fast that changes on a
    // straight line.
    (double, double) coarse(int i) {
      final ((p0, v0, _), (p1, v1, _)) = _steps[i];
      final x = p0.x + (p1.x - p0.x) * level - q.x;
      final y = p0.y + (p1.y - p0.y) * level - q.y;
      final u = v0.x + (v1.x - v0.x) * level;
      final v = v0.y + (v1.y - v0.y) * level;
      return (x * u + y * v, u * u + v * v);
    }

    var (f, g) = coarse(0);
    if (low.bulge == 0 && high.bulge == 0) return -f / g;
    var best = 0.0, least = double.infinity;
    void offer(double u) {
      final d = section(u, t).$1 - q;
      if (d.dot(d) < least) {
        least = d.dot(d);
        best = u;
      }
    }

    const n = _pieces;
    if (f > 0) offer(-f / g);
    for (var i = 0; i < n; i++) {
      final (f1, g1) = coarse(i + 1);
      if (f <= 0 && f1 >= 0) {
        var lo = i / n, hi = (i + 1) / n;
        var u = f1 == f ? lo : lo - f * (hi - lo) / (f1 - f);
        for (var k = 0; k < 60; k++) {
          final (p, v, a) = section(u, t);
          final h = (p - q).dot(v), dh = v.dot(v) + (p - q).dot(a);
          if (h < 0) {
            lo = u;
          } else {
            hi = u;
          }
          var next = dh > 0 ? u - h / dh : lo;
          if (next <= lo || next >= hi) next = (lo + hi) / 2;
          final done = (next - u).abs() < 1e-15 || hi - lo < 1e-15;
          u = next;
          if (done) break;
        }
        offer(u);
      }
      (f, g) = (f1, g1);
    }
    if (f < 0) offer(1 - f / g);
    return best;
  }

  /// Unit normal, in the frame, at [u] on the section at [t].
  CadVec3 _normal(double u, double t) {
    final v = section(u, t).$2;
    final lean = (high.at(u).$1 - low.at(u).$1) * _level(t).$2;
    return CadVec3(
      v.y * height,
      -v.x * height,
      v.x * lean.y - v.y * lean.x,
    ).normalized();
  }

  @override
  double distance(CadVec3 p) {
    final l = frame.local(p), t = l.z / height, q = CadVec3(l.x, l.y);
    final u = _foot(q, t);
    return (q - section(u, t).$1).dot(_normal(u, t));
  }

  @override
  CadVec3 normal(CadVec3 p) {
    final l = frame.local(p), t = l.z / height;
    return frame.moveVector(_normal(_foot(CadVec3(l.x, l.y), t), t));
  }

  double get _width => (low.b - low.a).length + (high.b - high.a).length;

  @override
  CadVec3 toChart(CadVec3 p) {
    final l = frame.local(p);
    return CadVec3(_foot(CadVec3(l.x, l.y), l.z / height) * _width / 2, l.z);
  }

  @override
  CadVec3 fromChart(CadVec3 q) {
    final p = section(2 * q.x / _width, q.y / height).$1;
    return frame.at(p.x, p.y, q.y);
  }

  @override
  LoftSurface moved(Frame3 m) =>
      LoftSurface(m.moveFrame(frame), height, low, high);
}

/// The end of a bend that isn't square to it: a straight line through the
/// sheet, square to the [frame]'s Z axis and pointing away from it, that
/// climbs along the axis as it goes round.
///
/// It is made for one bend, from [inner] to [outer] and as far as half of
/// [angle] on both sides of the X axis.
class BendEndSurface extends Surface {
  const BendEndSurface(
    super.frame, {
    required this.inner,
    required this.outer,
    required this.angle,
    required this.flare,
    required this.miter,
  });

  final double inner, outer, angle;

  /// How much it climbs for each radian, and how much more by the sine of
  /// what is turned since the start of the bend.
  final double flare, miter;

  /// How far up it is at [turn] from X, and how fast that changes. 0 where
  /// the bend starts.
  (double, double) climb(double turn) {
    final a = turn + angle / 2;
    return (flare * a + miter * math.sin(a), flare + miter * math.cos(a));
  }

  @override
  double distance(CadVec3 p) {
    final l = frame.local(p);
    final (z, k) = climb(math.atan2(l.y, l.x));
    final r2 = l.x * l.x + l.y * l.y, s = r2 + k * k;
    return s == 0 ? l.z - z : (l.z - z) * math.sqrt(r2 / s);
  }

  @override
  CadVec3 normal(CadVec3 p) {
    final l = frame.local(p), r = math.sqrt(l.x * l.x + l.y * l.y);
    if (r == 0) return frame.z;
    final k = climb(math.atan2(l.y, l.x)).$2 / r;
    return frame.moveVector(CadVec3(k * l.y, -k * l.x, r).normalized());
  }

  // Seen along the axis.
  @override
  CadVec3 toChart(CadVec3 p) {
    final l = frame.local(p);
    return CadVec3(l.x, l.y);
  }

  @override
  CadVec3 fromChart(CadVec3 q) =>
      frame.at(q.x, q.y, climb(math.atan2(q.y, q.x)).$1);

  @override
  BendEndSurface moved(Frame3 m) => BendEndSurface(
    m.moveFrame(frame),
    inner: inner,
    outer: outer,
    angle: angle,
    flare: flare,
    miter: miter,
  );
}

/// What [curve], in the XY plane of the [frame], covers when it is moved along
/// Z. The normal is on its right.
class ExtrudedSurface extends Surface {
  ExtrudedSurface(super.frame, this.curve);

  final BSpline curve;

  /// Chart units for each unit of the curve's parameter.
  late final double _pace = curve.length / (curve.to - curve.from);

  double _foot(CadVec3 local) => curve.nearest(CadVec3(local.x, local.y));

  static CadVec3 _right(CadVec3 v) => CadVec3(v.y, -v.x).normalized();

  @override
  double distance(CadVec3 p) {
    final l = frame.local(p);
    final (c, v, _) = curve.at(_foot(l));
    return (CadVec3(l.x, l.y) - c).dot(_right(v));
  }

  @override
  CadVec3 normal(CadVec3 p) =>
      frame.moveVector(_right(curve.at(_foot(frame.local(p))).$2));

  @override
  CadVec3 toChart(CadVec3 p) {
    final l = frame.local(p);
    return CadVec3((_foot(l) - curve.from) * _pace, l.z);
  }

  @override
  CadVec3 fromChart(CadVec3 q) {
    final p = curve.at(curve.from + q.x / _pace).$1;
    return frame.at(p.x, p.y, q.y);
  }

  @override
  ExtrudedSurface moved(Frame3 m) => ExtrudedSurface(m.moveFrame(frame), curve);
}

/// What [curve] covers when it is turned about the [frame]'s Z axis. It has
/// the distance from the axis as x and the height as y, and can touch the
/// axis at one end. The normal is on its right.
class TurnedSurface extends Surface {
  TurnedSurface(super.frame, this.curve);

  final BSpline curve;

  late final double _pace = curve.length / (curve.to - curve.from);

  /// Which end is on the axis: -1 for the start, 1 for the end, 0 for none.
  late final int _pole = curve.start.x == 0
      ? -1
      : curve.end.x == 0
      ? 1
      : 0;

  bool get hasPole => _pole != 0;

  /// How wide a radian is in the chart, without an end on the axis.
  late final double wide =
      curve.poles.fold(0.0, (s, p) => s + p.x) / curve.poles.length;

  @override
  late final CadVec3? tip = () {
    if (_pole == 0) return null;
    final end = _pole < 0 ? curve.from : curve.to;
    final (p, v, _) = curve.at(end);
    // Smooth where it reaches the axis square to it.
    if (v.y.abs() < 1e-9 * v.length) return null;
    return frame.at(0, 0, p.y);
  }();

  /// Distance from the axis and height along it.
  CadVec3 _profile(CadVec3 local) =>
      CadVec3(math.sqrt(local.x * local.x + local.y * local.y), local.z);

  @override
  double distance(CadVec3 p) {
    final q = _profile(frame.local(p));
    final (c, v, _) = curve.at(curve.nearest(q));
    return (q - c).dot(ExtrudedSurface._right(v));
  }

  @override
  CadVec3 normal(CadVec3 p) {
    final l = frame.local(p), q = _profile(l);
    final n = ExtrudedSurface._right(curve.at(curve.nearest(q)).$2);
    return frame.moveVector(
      q.x == 0
          ? CadVec3(n.x, 0, n.y).normalized()
          : CadVec3(n.x * l.x / q.x, n.x * l.y / q.x, n.y),
    );
  }

  // Angle and way along the curve, or seen along the axis when it reaches
  // that.
  @override
  CadVec3 toChart(CadVec3 p) {
    final l = frame.local(p), turn = math.atan2(l.y, l.x);
    final u = curve.nearest(_profile(l));
    if (_pole == 0) return CadVec3(turn * wide, (u - curve.from) * _pace);
    final r = math.max(0.0, _pole < 0 ? u - curve.from : curve.to - u) * _pace;
    return CadVec3(r * math.cos(turn), _pole * r * math.sin(turn));
  }

  @override
  CadVec3 fromChart(CadVec3 q) {
    final double turn, u;
    if (_pole == 0) {
      turn = q.x / wide;
      u = curve.from + q.y / _pace;
    } else {
      turn = math.atan2(_pole * q.y, q.x);
      final r = math.sqrt(q.x * q.x + q.y * q.y) / _pace;
      u = _pole < 0 ? curve.from + r : curve.to - r;
    }
    final p = curve.at(u).$1;
    return frame.at(p.x * math.cos(turn), p.x * math.sin(turn), p.y);
  }

  @override
  TurnedSurface moved(Frame3 m) => TurnedSurface(m.moveFrame(frame), curve);
}

/// A free surface: free curves along v whose poles run along free curves in
/// u. Beyond its ends it carries on straight.
///
/// The sides of what is swept along a curve, and of smooth lofts.
class SplineSurface extends Surface {
  /// [poles] are by u and then by v, and so are the [weights].
  SplineSurface(
    this.degreeU,
    this.knotsU,
    this.degreeV,
    this.knotsV,
    this.poles, [
    this.weights,
  ]) : super(Frame3.world);

  /// What the flat curve [side] passes over when its plane moves: the plane's
  /// [origin], and its [x] and [y] directions there, which have the same
  /// knots.
  factory SplineSurface.swept(
    BSpline side,
    BSpline origin,
    BSpline x,
    BSpline y,
  ) => SplineSurface(
    side.degree,
    side.knots,
    origin.degree,
    origin.knots,
    [
      for (final p in side.poles)
        [
          for (final (j, o) in origin.poles.indexed)
            o + x.poles[j] * p.x + y.poles[j] * p.y,
        ],
    ],
    side.weights == null
        ? null
        : [for (final w in side.weights!) List.filled(origin.poles.length, w)],
  );

  final int degreeU, degreeV;
  final List<double> knotsU, knotsV;
  final List<List<CadVec3>> poles;
  final List<List<double>>? weights;

  double get fromU => knotsU.first;
  double get toU => knotsU.last;
  double get fromV => knotsV.first;
  double get toV => knotsV.last;

  static List<double> _stops(List<double> knots) => [
    for (var i = 0; i < knots.length; i++)
      if (i == 0 || knots[i] > knots[i - 1]) knots[i],
  ];

  late final List<double> stopsU = _stops(knotsU), stopsV = _stops(knotsV);

  /// Bezier points of the patch in each stretch of u and v, times their
  /// weight, and the weight, by u and then by v.
  late final List<List<Float64List>> _patches = () {
    List<List<CadVec3>> cut(int degree, List<double> knots, List<CadVec3> p) {
      final c = BSpline(degree, knots, p), s = c.stops;
      return [
        for (var i = 0; i + 1 < s.length; i++) c.part(s[i], s[i + 1]).poles,
      ];
    }

    // [stretch of u][stretch of v][point by u][point by v]
    List<List<List<List<CadVec3>>>> patches(
      CadVec3 Function(int i, int j) pole,
    ) {
      final rows = [
        for (var i = 0; i < poles.length; i++)
          cut(degreeV, knotsV, [
            for (var j = 0; j < poles[i].length; j++) pole(i, j),
          ]),
      ];
      final out = [
        for (var a = 0; a + 1 < stopsU.length; a++)
          [
            for (var b = 0; b + 1 < stopsV.length; b++)
              [for (var i = 0; i <= degreeU; i++) <CadVec3>[]],
          ],
      ];
      for (var b = 0; b + 1 < stopsV.length; b++) {
        for (var j = 0; j <= degreeV; j++) {
          final columns = cut(degreeU, knotsU, [for (final r in rows) r[b][j]]);
          for (final (a, c) in columns.indexed) {
            for (var i = 0; i <= degreeU; i++) {
              out[a][b][i].add(c[i]);
            }
          }
        }
      }
      return out;
    }

    final w = weights;
    final points = patches((i, j) => poles[i][j] * (w?[i][j] ?? 1));
    final heavy = w == null ? null : patches((i, j) => CadVec3(w[i][j], 0));
    return [
      for (final (a, column) in points.indexed)
        [
          for (final (b, patch) in column.indexed)
            Float64List.fromList([
              for (final (i, row) in patch.indexed)
                for (final (j, p) in row.indexed) ...[
                  p.x,
                  p.y,
                  p.z,
                  heavy?[a][b][i][j].x ?? 1,
                ],
            ]),
        ],
    ];
  }();

  static int _find(List<double> stops, double t) {
    var lo = 0, hi = stops.length - 2;
    while (lo < hi) {
      final m = (lo + hi + 1) >> 1;
      stops[m] <= t ? lo = m : hi = m - 1;
    }
    return lo;
  }

  /// How much each Bezier point counts at [s], and the first and second
  /// derivative of that for a stretch [h] long.
  static List<Float64List> _shares(int degree, double s, double h) {
    var b = Float64List(degree + 1)..[0] = 1;
    final d = Float64List(degree + 1), e = Float64List(degree + 1);
    for (var r = 1; r <= degree; r++) {
      if (r == degree - 1) {
        final k = degree * (degree - 1) / (h * h);
        for (var i = 0; i < r; i++) {
          e[i] += b[i] * k;
          e[i + 1] -= 2 * b[i] * k;
          e[i + 2] += b[i] * k;
        }
      }
      if (r == degree) {
        for (var i = 0; i < r; i++) {
          d[i] -= b[i] * degree / h;
          d[i + 1] += b[i] * degree / h;
        }
      }
      for (var i = r; i >= 0; i--) {
        b[i] = (i < r ? b[i] * (1 - s) : 0) + (i > 0 ? b[i - 1] * s : 0);
      }
    }
    return [b, d, e];
  }

  /// The point at [u] and [v] and its derivatives.
  ({CadVec3 p, CadVec3 u, CadVec3 v, CadVec3 uu, CadVec3 uv, CadVec3 vv}) at(
    double u,
    double v,
  ) {
    final cu = u.clamp(fromU, toU), cv = v.clamp(fromV, toV);
    final a = _find(stopsU, cu), b = _find(stopsV, cv);
    final hu = stopsU[a + 1] - stopsU[a], hv = stopsV[b + 1] - stopsV[b];
    final su = _shares(degreeU, (cu - stopsU[a]) / hu, hu);
    final sv = _shares(degreeV, (cv - stopsV[b]) / hv, hv);
    final patch = _patches[a][b];
    (CadVec3, double) sum(int k, int l) {
      final f = su[k], g = sv[l];
      var x = 0.0, y = 0.0, z = 0.0, w = 0.0, n = 0;
      for (var i = 0; i < f.length; i++) {
        for (var j = 0; j < g.length; j++) {
          final s = f[i] * g[j];
          x += patch[n] * s;
          y += patch[n + 1] * s;
          z += patch[n + 2] * s;
          w += patch[n + 3] * s;
          n += 4;
        }
      }
      return (CadVec3(x, y, z), w);
    }

    final (p0, w) = sum(0, 0);
    final p = p0 * (1 / w);
    final (pu, wu) = sum(1, 0);
    final (pv, wv) = sum(0, 1);
    final du = (pu - p * wu) * (1 / w), dv = (pv - p * wv) * (1 / w);
    final (puv, wuv) = sum(1, 1);
    final duv = (puv - du * wv - dv * wu - p * wuv) * (1 / w);
    final x = u - cu, y = v - cv;
    if (x != 0 || y != 0) {
      return (
        p: p + du * x + dv * y + duv * (x * y),
        u: du + duv * y,
        v: dv + duv * x,
        uu: CadVec3.zero,
        uv: duv,
        vv: CadVec3.zero,
      );
    }
    final (puu, wuu) = sum(2, 0);
    final (pvv, wvv) = sum(0, 2);
    return (
      p: p,
      u: du,
      v: dv,
      uu: (puu - du * (2 * wu) - p * wuu) * (1 / w),
      uv: duv,
      vv: (pvv - dv * (2 * wv) - p * wvv) * (1 / w),
    );
  }

  /// The line of the surface with all of its u, or all of its v, at a
  /// [fraction] of the other.
  BSpline _line(double fraction, {required bool acrossV}) {
    final n = acrossV ? poles.length : poles.first.length;
    final m = acrossV ? poles.first.length : poles.length;
    final knots = acrossV ? knotsV : knotsU;
    final degree = acrossV ? degreeV : degreeU;
    final t = knots.first + (knots.last - knots.first) * fraction;
    double weight(int i, int k) =>
        (weights == null
            ? null
            : acrossV
            ? weights![i][k]
            : weights![k][i]) ??
        1;
    CadVec3 pole(int i, int k) => acrossV ? poles[i][k] : poles[k][i];
    final out = <CadVec3>[], heavy = <double>[];
    for (var i = 0; i < n; i++) {
      final w = [for (var k = 0; k < m; k++) weight(i, k)];
      final p = [for (var k = 0; k < m; k++) pole(i, k)];
      out.add(BSpline(degree, knots, p, w).at(t).$1);
      heavy.add(
        BSpline(degree, knots, [for (final v in w) CadVec3(v, 0)]).at(t).$1.x,
      );
    }
    return BSpline(
      acrossV ? degreeU : degreeV,
      acrossV ? knotsU : knotsV,
      out,
      weights == null ? null : heavy,
    );
  }

  /// Lines along u at [n] + 1 even places in v.
  List<BSpline> across(int n) => [
    for (var i = 0; i <= n; i++) _line(i / n, acrossV: true),
  ];

  /// Lines along v at [n] + 1 even places in u.
  List<BSpline> along(int n) => [
    for (var i = 0; i <= n; i++) _line(i / n, acrossV: false),
  ];

  static List<double> _nodes(int degree, List<double> stops) {
    final each = degree == 1 ? 2 : math.max(3, (12 / stops.length).ceil());
    return [
      for (var i = 0; i + 1 < stops.length; i++)
        for (var k = 0; k < each; k++)
          stops[i] + (stops[i + 1] - stops[i]) * k / each,
      stops.last,
    ];
  }

  late final List<double> _nodesU = _nodes(degreeU, stopsU);
  late final List<double> _nodesV = _nodes(degreeV, stopsV);

  /// Points at the nodes, to start looking for the nearest one from.
  late final List<List<CadVec3>> _grid = [
    for (final u in _nodesU) [for (final v in _nodesV) at(u, v).p],
  ];

  CadVec3? _last;
  late (double, double) _lastFoot;

  /// Where the surface is nearest to [p].
  (double, double) foot(CadVec3 p) {
    if (_last == p) return _lastFoot;
    var least = double.infinity, u = fromU, v = fromV;
    for (final (i, column) in _grid.indexed) {
      for (var j = 0; j < column.length; j++) {
        final q = column[j];
        final x = q.x - p.x, y = q.y - p.y, z = q.z - p.z;
        final d = x * x + y * y + z * z;
        if (d < least) {
          least = d;
          u = _nodesU[i];
          v = _nodesV[j];
        }
      }
    }
    final wide = toU - fromU, long = toV - fromV;
    var s = at(u, v);
    for (var i = 0; i < 60; i++) {
      final r = s.p - p;
      final gu = r.dot(s.u), gv = r.dot(s.v);
      final uu = s.u.dot(s.u), uv = s.u.dot(s.v), vv = s.v.dot(s.v);
      var a = uu + r.dot(s.uu), b = uv + r.dot(s.uv), c = vv + r.dot(s.vv);
      if (!(a > 0.1 * uu && c > 0.1 * vv && a * c - b * b > 0.01 * a * c)) {
        // Leaving out the curvature, which would point uphill.
        (a, b, c) = (uu, uv, vv);
      }
      final det = a * c - b * b;
      var du = -(c * gu - b * gv) / det, dv = -(a * gv - b * gu) / det;
      if (du.abs() <= 1e-15 * wide && dv.abs() <= 1e-15 * long) break;
      var next = at(u + du, v + dv);
      for (var k = 0; k < 30; k++) {
        final e = next.p - p, d = e.dot(e);
        if (d <= least * (1 + 1e-12)) {
          least = math.min(least, d);
          break;
        }
        du /= 2;
        dv /= 2;
        next = at(u + du, v + dv);
      }
      u += du;
      v += dv;
      s = next;
      if (du.abs() <= 1e-13 * wide && dv.abs() <= 1e-13 * long) break;
    }
    _last = p;
    return _lastFoot = (u, v);
  }

  @override
  double distance(CadVec3 p) {
    final (u, v) = foot(p);
    final s = at(u, v);
    return (p - s.p).dot(s.u.cross(s.v).normalized());
  }

  @override
  CadVec3 normal(CadVec3 p) {
    final (u, v) = foot(p);
    final s = at(u, v);
    return s.u.cross(s.v).normalized();
  }

  double _pace(CadVec3 Function(int i) at, int n, double span) {
    var l = 0.0;
    for (var i = 1; i < n; i++) {
      l += (at(i) - at(i - 1)).length;
    }
    return l / span;
  }

  /// Sizes of the chart: how far a step of 1 goes, half way across.
  late final double paceU = _pace(
    (i) => _grid[i][_nodesV.length ~/ 2],
    _nodesU.length,
    toU - fromU,
  );
  late final double paceV = _pace(
    (i) => _grid[_nodesU.length ~/ 2][i],
    _nodesV.length,
    toV - fromV,
  );

  @override
  CadVec3 toChart(CadVec3 p) {
    final (u, v) = foot(p);
    return CadVec3((u - fromU) * paceU, (v - fromV) * paceV);
  }

  @override
  CadVec3 fromChart(CadVec3 q) =>
      at(fromU + q.x / paceU, fromV + q.y / paceV).p;

  /// [normal] at the point that is at [q] in the chart, which is quicker.
  CadVec3 normalAt(CadVec3 q) {
    final s = at(fromU + q.x / paceU, fromV + q.y / paceV);
    return s.u.cross(s.v).normalized();
  }

  @override
  SplineSurface moved(Frame3 m) =>
      SplineSurface(degreeU, knotsU, degreeV, knotsV, [
        for (final c in poles) [for (final p in c) m.movePoint(p)],
      ], weights);
}
