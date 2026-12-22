import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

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
