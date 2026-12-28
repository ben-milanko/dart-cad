import 'dart:math' as math;

/// A 3D point or vector in drawing units.
class CadVec3 {
  const CadVec3(this.x, this.y, [this.z = 0]);

  static const zero = CadVec3(0, 0, 0);
  static const unitZ = CadVec3(0, 0, 1);

  final double x;
  final double y;
  final double z;

  CadVec3 operator +(CadVec3 o) => CadVec3(x + o.x, y + o.y, z + o.z);
  CadVec3 operator -(CadVec3 o) => CadVec3(x - o.x, y - o.y, z - o.z);
  CadVec3 operator *(double s) => CadVec3(x * s, y * s, z * s);

  double dot(CadVec3 o) => x * o.x + y * o.y + z * o.z;
  CadVec3 cross(CadVec3 o) =>
      CadVec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get length => math.sqrt(x * x + y * y + z * z);

  CadVec3 normalized() {
    final l = length;
    return l == 0 ? this : CadVec3(x / l, y / l, z / l);
  }

  /// True when this is the default +Z extrusion, so OCS == WCS.
  bool get isUnitZ => x == 0 && y == 0 && (z - 1).abs() < 1e-12;

  @override
  bool operator ==(Object other) =>
      other is CadVec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => '($x, $y, $z)';
}

/// The axes of the object coordinate system for an extrusion [normal]
/// (AutoCAD's arbitrary axis algorithm), as WCS unit vectors.
(CadVec3, CadVec3, CadVec3) ocsAxes(CadVec3 normal) {
  final n = normal.length == 0 ? CadVec3.unitZ : normal.normalized();
  const limit = 1.0 / 64;
  final x = (n.x.abs() < limit && n.y.abs() < limit)
      ? const CadVec3(0, 1, 0).cross(n).normalized()
      : CadVec3.unitZ.cross(n).normalized();
  return (x, n.cross(x).normalized(), n);
}

/// The WCS point or vector [p] in the OCS of [normal].
CadVec3 wcsToOcs(CadVec3 normal, CadVec3 p) {
  if (normal.isUnitZ) return p;
  final (x, y, z) = ocsAxes(normal);
  return CadVec3(p.dot(x), p.dot(y), p.dot(z));
}

/// The point or vector [p] in the OCS of [normal], in WCS.
CadVec3 ocsToWcs(CadVec3 normal, CadVec3 p) {
  if (normal.isUnitZ) return p;
  final (x, y, z) = ocsAxes(normal);
  return x * p.x + y * p.y + z * p.z;
}

/// An axis-aligned 2D bounding box. Empty until something is added.
class CadBounds {
  CadBounds();

  double minX = double.infinity;
  double minY = double.infinity;
  double maxX = double.negativeInfinity;
  double maxY = double.negativeInfinity;

  bool get isEmpty => minX > maxX || minY > maxY;
  double get width => isEmpty ? 0 : maxX - minX;
  double get height => isEmpty ? 0 : maxY - minY;

  void add(double x, double y) {
    if (!x.isFinite || !y.isFinite) return;
    if (x < minX) minX = x;
    if (x > maxX) maxX = x;
    if (y < minY) minY = y;
    if (y > maxY) maxY = y;
  }

  void addBounds(CadBounds o) {
    if (o.isEmpty) return;
    add(o.minX, o.minY);
    add(o.maxX, o.maxY);
  }

  @override
  String toString() =>
      isEmpty ? 'CadBounds.empty' : 'CadBounds($minX, $minY, $maxX, $maxY)';
}
