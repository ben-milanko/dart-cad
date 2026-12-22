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
