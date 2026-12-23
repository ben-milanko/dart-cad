import 'dart:math' as math;

import 'geometry.dart';
import 'view_style.dart';

/// How model space was last looked at, which files keep so that it opens
/// the same way again.
class CadModelView {
  const CadModelView({
    this.target = CadVec3.zero,
    this.direction = CadVec3.unitZ,
    this.twist = 0,
    this.center = CadVec3.zero,
    this.height = 1,
    this.aspect = 1.5,
    this.style = CadViewStyle.wireframe,
    this.perspective = false,
  });

  /// The view with these screen axes, unit vectors: to the right, and
  /// towards the viewer. [target] is in the middle.
  factory CadModelView.of({
    required CadVec3 right,
    required CadVec3 back,
    required CadVec3 target,
    required double height,
    double aspect = 1.5,
    CadViewStyle style = CadViewStyle.wireframe,
    bool perspective = false,
  }) {
    final (x, y, _) = ocsAxes(back);
    return CadModelView(
      target: target,
      direction: back,
      twist: math.atan2(-right.dot(y), right.dot(x)),
      height: height,
      aspect: aspect,
      style: style,
      perspective: perspective,
    );
  }

  /// A point looked at, and the way from it to the viewer.
  final CadVec3 target, direction;

  /// How far the picture is turned anticlockwise, in radians.
  final double twist;

  /// What is in the middle, measured on the screen from [target].
  final CadVec3 center;

  /// How much of the drawing is seen from top to bottom, and how many times
  /// as much from side to side.
  final double height, aspect;

  final CadViewStyle style;
  final bool perspective;

  /// Unit vectors in the drawing: right on the screen, up, and towards the
  /// viewer.
  (CadVec3, CadVec3, CadVec3) get axes {
    final (x, y, z) = ocsAxes(direction);
    final c = math.cos(twist), s = math.sin(twist);
    return (x * c - y * s, x * s + y * c, z);
  }

  /// Whether this is what a flat drawing looks like: straight from above,
  /// north up, just lines.
  bool get isPlan {
    final (x, _, z) = axes;
    return style.isWireframe &&
        !perspective &&
        (z - CadVec3.unitZ).length < 1e-6 &&
        (x - const CadVec3(1, 0)).length < 1e-6;
  }
}
