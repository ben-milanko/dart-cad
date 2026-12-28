import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// A right-handed coordinate system in space.
class Frame3 {
  const Frame3(this.origin, this.x, this.y, this.z);

  static const world = Frame3(
    CadVec3.zero,
    CadVec3(1, 0, 0),
    CadVec3(0, 1, 0),
    CadVec3.unitZ,
  );

  final CadVec3 origin;

  /// Unit axes.
  final CadVec3 x, y, z;

  /// The point at local coordinates [px], [py], [pz].
  CadVec3 at(double px, double py, [double pz = 0]) =>
      origin + x * px + y * py + z * pz;
}

/// A [Frame3] used as a rigid motion: it takes the world's axes to its own.
extension RigidMotion on Frame3 {
  CadVec3 movePoint(CadVec3 p) => at(p.x, p.y, p.z);

  CadVec3 moveVector(CadVec3 v) => x * v.x + y * v.y + z * v.z;

  Frame3 moveFrame(Frame3 f) => Frame3(
    movePoint(f.origin),
    moveVector(f.x),
    moveVector(f.y),
    moveVector(f.z),
  );

  /// The motion that undoes this one.
  Frame3 get inverse {
    final o = origin * -1;
    return Frame3(
      CadVec3(o.dot(x), o.dot(y), o.dot(z)),
      CadVec3(x.x, y.x, z.x),
      CadVec3(x.y, y.y, z.y),
      CadVec3(x.z, y.z, z.z),
    );
  }

  /// [p] in this frame's coordinates.
  CadVec3 local(CadVec3 p) {
    final d = p - origin;
    return CadVec3(d.dot(x), d.dot(y), d.dot(z));
  }
}

/// The frame at [origin] with Z along [z] and X as near [x] as it can be.
/// Without [x], or with one along [z], the X axis is arbitrary.
Frame3 frameAt(CadVec3 origin, CadVec3 z, [CadVec3? x]) {
  final up = z.normalized();
  var side = x == null ? CadVec3.zero : x - up * x.dot(up);
  if (x == null || side.length < 1e-9 * x.length) side = ocsAxes(up).$1;
  side = side.normalized();
  return Frame3(origin, side, up.cross(side).normalized(), up);
}

/// The motion that turns things by [angle] radians about the line through
/// [point] along [axis], counter-clockwise seen from the end it points to.
Frame3 turnAbout(CadVec3 point, CadVec3 axis, double angle) {
  final k = axis.normalized();
  final c = math.cos(angle), s = math.sin(angle);
  CadVec3 turn(CadVec3 v) => v * c + k.cross(v) * s + k * (k.dot(v) * (1 - c));
  final x = turn(Frame3.world.x).normalized();
  final z = turn(Frame3.world.z);
  final up = (z - x * z.dot(x)).normalized();
  return Frame3(point - turn(point), x, up.cross(x), up);
}

/// A plane that things are mirrored in.
class MirrorPlane {
  MirrorPlane(this.origin, CadVec3 normal) : normal = normal.normalized();

  /// Any point on it.
  final CadVec3 origin;

  /// Square to it, one long. Either side will do.
  final CadVec3 normal;

  CadVec3 point(CadVec3 p) => p - normal * (2 * (p - origin).dot(normal));

  CadVec3 vector(CadVec3 v) => v - normal * (2 * v.dot(normal));

  /// This plane in the coordinates of [f].
  MirrorPlane within(Frame3 f) =>
      MirrorPlane(f.local(origin), f.inverse.moveVector(normal));

  /// Where a thing in [f] goes, if in its own coordinates it is mirrored
  /// along X: mirroring alone would leave its axes left-handed.
  Frame3 alongX(Frame3 f) =>
      Frame3(point(f.origin), vector(f.x) * -1, vector(f.y), vector(f.z));

  /// Likewise for a thing that is mirrored along Y.
  Frame3 alongY(Frame3 f) =>
      Frame3(point(f.origin), vector(f.x), vector(f.y) * -1, vector(f.z));

  /// Likewise for a thing that is mirrored along Z.
  Frame3 alongZ(Frame3 f) =>
      Frame3(point(f.origin), vector(f.x), vector(f.y), vector(f.z) * -1);
}
