import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// A 3D affine transform stored row-major as a 3x4 matrix:
///
///     | a b c tx |
///     | d e f ty |
///     | g h i tz |
class CadMatrix {
  const CadMatrix(
    this.a,
    this.b,
    this.c,
    this.tx,
    this.d,
    this.e,
    this.f,
    this.ty,
    this.g,
    this.h,
    this.i,
    this.tz,
  );

  static const identity = CadMatrix(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0);

  final double a, b, c, tx, d, e, f, ty, g, h, i, tz;

  factory CadMatrix.translation(double x, double y, [double z = 0]) =>
      CadMatrix(1, 0, 0, x, 0, 1, 0, y, 0, 0, 1, z);

  factory CadMatrix.scale(double sx, double sy, [double sz = 1]) =>
      CadMatrix(sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, sz, 0);

  /// Rotation about Z by [radians].
  factory CadMatrix.rotationZ(double radians) {
    final c = math.cos(radians), s = math.sin(radians);
    return CadMatrix(c, -s, 0, 0, s, c, 0, 0, 0, 0, 1, 0);
  }

  /// The OCS-to-WCS rotation for an extrusion [normal], using AutoCAD's
  /// arbitrary axis algorithm (also used by DXF).
  factory CadMatrix.ocs(CadVec3 normal) {
    if (normal.isUnitZ) return identity;
    final n = normal.normalized();
    const limit = 1.0 / 64;
    final ax = (n.x.abs() < limit && n.y.abs() < limit)
        ? const CadVec3(0, 1, 0).cross(n).normalized()
        : CadVec3.unitZ.cross(n).normalized();
    final ay = n.cross(ax).normalized();
    return CadMatrix(
      ax.x,
      ay.x,
      n.x,
      0,
      ax.y,
      ay.y,
      n.y,
      0,
      ax.z,
      ay.z,
      n.z,
      0,
    );
  }

  bool get isIdentity => identical(this, identity);

  /// `this * other`: applies [other] first.
  CadMatrix operator *(CadMatrix o) => CadMatrix(
    a * o.a + b * o.d + c * o.g,
    a * o.b + b * o.e + c * o.h,
    a * o.c + b * o.f + c * o.i,
    a * o.tx + b * o.ty + c * o.tz + tx,
    d * o.a + e * o.d + f * o.g,
    d * o.b + e * o.e + f * o.h,
    d * o.c + e * o.f + f * o.i,
    d * o.tx + e * o.ty + f * o.tz + ty,
    g * o.a + h * o.d + i * o.g,
    g * o.b + h * o.e + i * o.h,
    g * o.c + h * o.f + i * o.i,
    g * o.tx + h * o.ty + i * o.tz + tz,
  );

  double mapX(double x, double y, double z) => a * x + b * y + c * z + tx;
  double mapY(double x, double y, double z) => d * x + e * y + f * z + ty;
  double mapZ(double x, double y, double z) => g * x + h * y + i * z + tz;

  CadVec3 map(CadVec3 p) => CadVec3(
    a * p.x + b * p.y + c * p.z + tx,
    d * p.x + e * p.y + f * p.z + ty,
    g * p.x + h * p.y + i * p.z + tz,
  );

  /// Maps a direction (no translation).
  CadVec3 mapVector(CadVec3 v) => CadVec3(
    a * v.x + b * v.y + c * v.z,
    d * v.x + e * v.y + f * v.z,
    g * v.x + h * v.y + i * v.z,
  );

  /// Approximate uniform scale of the XY projection, for sizing text and
  /// choosing tessellation density.
  double get planarScale {
    final sx = math.sqrt(a * a + d * d);
    final sy = math.sqrt(b * b + e * e);
    return math.sqrt((sx * sy).abs());
  }

  double get determinant =>
      a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);

  /// Approximate uniform scale in space.
  double get spatialScale => math.pow(determinant.abs(), 1 / 3).toDouble();

  /// What undoes this. The [identity] when nothing does, because this
  /// flattens everything.
  CadMatrix inverted() {
    final det = determinant;
    if (det == 0 || !det.isFinite) return identity;
    final k = 1 / det;
    final ia = (e * i - f * h) * k, ib = (c * h - b * i) * k;
    final ic = (b * f - c * e) * k, id = (f * g - d * i) * k;
    final ie = (a * i - c * g) * k, jf = (c * d - a * f) * k;
    final ig = (d * h - e * g) * k, ih = (b * g - a * h) * k;
    final ii = (a * e - b * d) * k;
    return CadMatrix(
      ia,
      ib,
      ic,
      -(ia * tx + ib * ty + ic * tz),
      id,
      ie,
      jf,
      -(id * tx + ie * ty + jf * tz),
      ig,
      ih,
      ii,
      -(ig * tx + ih * ty + ii * tz),
    );
  }

  /// True when the XY projection mirrors (negative determinant).
  bool get mirrors => a * e - b * d < 0;
}
