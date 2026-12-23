import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'transform.dart';

/// How brightly a face shows that points in the direction (x, y, z), a unit
/// vector with x to the right, y up and z towards the viewer. Fitted to the
/// four shades of a box in a sheet that nanoCAD plotted: its light comes
/// from the upper left and moves with the view.
double faceBrightness(double x, double y, double z) =>
    CadSeenLight.usual.on(x, y, z);

/// Where the light in a 3D view comes from.
class CadLight {
  const CadLight({
    this.from = _from,
    this.brightness = 1,
    this.withModel = false,
  });

  /// From the upper left, as nanoCAD has it.
  static const usual = CadLight();

  static const _from = CadVec3(-0.30697, 0.375435, 0.874545);

  /// Towards the light, 1 long: right, up and towards the viewer, or along
  /// the axes of the drawing for one [withModel].
  final CadVec3 from;

  /// 1 for the usual one.
  final double brightness;

  /// Whether it stays where it is in the drawing when that is turned, or else
  /// before the viewer.
  final bool withModel;

  /// How much light comes from everywhere, and how much from the light.
  static const _all = 0.523, _straight = 0.4528101;

  /// What [side] and [up] in degrees point to. Before the viewer they count
  /// from straight ahead, to the right and up; in the drawing round from X
  /// towards Y, and up from the plan.
  static CadVec3 towards(double side, double up, {required bool withModel}) {
    final a = side * math.pi / 180, b = up * math.pi / 180;
    return withModel
        ? CadVec3(
            math.cos(a) * math.cos(b),
            math.sin(a) * math.cos(b),
            math.sin(b),
          )
        : CadVec3(
            math.sin(a) * math.cos(b),
            math.sin(b),
            math.cos(a) * math.cos(b),
          );
  }

  /// The angles that [towards] takes for [from].
  (double side, double up) get angles {
    final up = withModel ? from.z : from.y;
    final side = withModel
        ? math.atan2(from.y, from.x)
        : math.atan2(from.x, from.z);
    const k = 180 / math.pi;
    return (side * k, math.asin(up.clamp(-1.0, 1.0)) * k);
  }

  /// This as [view] has it, which takes the drawing to a picture with x to
  /// the right, y down and z towards the viewer.
  CadSeenLight seenBy(CadMatrix view) {
    if (this == usual) return CadSeenLight.usual;
    var to = from;
    if (withModel) {
      final m = view, k = 1 / math.sqrt(m.a * m.a + m.b * m.b + m.c * m.c);
      to = CadVec3(
        CadVec3(m.a, m.b, m.c).dot(from) * k,
        -CadVec3(m.d, m.e, m.f).dot(from) * k,
        CadVec3(m.g, m.h, m.i).dot(from) * k,
      );
    }
    to = to * (_straight * brightness);
    return CadSeenLight(to.x, to.y, to.z, _all * brightness);
  }

  CadLight copyWith({CadVec3? from, double? brightness, bool? withModel}) =>
      CadLight(
        from: from ?? this.from,
        brightness: brightness ?? this.brightness,
        withModel: withModel ?? this.withModel,
      );

  @override
  bool operator ==(Object other) =>
      other is CadLight &&
      other.from == from &&
      other.brightness == brightness &&
      other.withModel == withModel;

  @override
  int get hashCode => Object.hash(from, brightness, withModel);
}

/// A [CadLight] in the directions of the viewer: what each part of a face's
/// direction adds to [all] that it has anyway. The shader face.vert does the
/// same sum.
class CadSeenLight {
  const CadSeenLight(this.x, this.y, this.z, this.all);

  static const usual = CadSeenLight(-0.139, 0.170, 0.396, 0.523);

  final double x, y, z, all;

  /// How brightly a face shows that points in the direction ([nx], [ny],
  /// [nz]), 1 long.
  double on(double nx, double ny, double nz) =>
      (all + x * nx + y * ny + z * nz).clamp(0.25, 1.0);
}
