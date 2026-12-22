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
