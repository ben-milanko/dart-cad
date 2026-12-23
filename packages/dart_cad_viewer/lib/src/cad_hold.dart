import 'dart:ui';

import 'package:cad_model/cad_model.dart';

import 'cad_lens.dart';

/// What a command keeps the pointer to in space: a line, or a plane.
sealed class CadHold {
  const CadHold(this.at, this.direction);

  /// A point on it.
  final CadVec3 at;

  /// Along the line, or square to the plane. Its length is 1.
  final CadVec3 direction;

  /// The point of it nearest to [p].
  CadVec3 nearest(CadVec3 p);

  /// The point of it under [screen], or null when it is seen from so near
  /// its end or edge that there is no telling. Without a [lens] the drawing
  /// is seen from above, with [plan] under the pointer.
  CadVec3? under(CadLens? lens, Offset screen, Offset plan);

  static (CadVec3, CadVec3) _ray(CadLens? lens, Offset screen, Offset plan) =>
      lens?.ray(screen) ?? (CadVec3(plan.dx, plan.dy), CadVec3.unitZ);
}

class CadLineHold extends CadHold {
  const CadLineHold(super.at, super.direction);

  @override
  CadVec3 nearest(CadVec3 p) => at + direction * (p - at).dot(direction);

  @override
  CadVec3? under(CadLens? lens, Offset screen, Offset plan) {
    final (from, ray) = CadHold._ray(lens, screen, plan);
    final across = direction.dot(ray);
    final d = 1 - across * across;
    // Within two degrees of looking along it.
    if (d < 0.0012) return null;
    final w = from - at;
    return at + direction * ((w.dot(direction) - w.dot(ray) * across) / d);
  }
}

class CadPlaneHold extends CadHold {
  const CadPlaneHold(super.at, super.direction);

  @override
  CadVec3 nearest(CadVec3 p) => p - direction * (p - at).dot(direction);

  @override
  CadVec3? under(CadLens? lens, Offset screen, Offset plan) {
    final (from, ray) = CadHold._ray(lens, screen, plan);
    final across = direction.dot(ray);
    if (across.abs() < 0.035) return null;
    return from + ray * ((at - from).dot(direction) / across);
  }
}
