import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// A block reference's boundary is kept in the coordinates of its block
/// (AutoCAD's XCLIP), while [CadInsert.clip] is where it falls in the
/// drawing. These convert one into the other for a reference at
/// [position], in its own plane.
class InsertClip {
  InsertClip(this.position, this.scale, double rotation, this.base)
    : _c = math.cos(rotation),
      _s = math.sin(rotation);

  final CadVec3 position, scale, base;
  final double _c, _s;

  CadVec3 toDrawing(double x, double y) {
    final dx = (x - base.x) * scale.x, dy = (y - base.y) * scale.y;
    return CadVec3(
      position.x + _c * dx - _s * dy,
      position.y + _s * dx + _c * dy,
    );
  }

  CadVec3 toBlock(CadVec3 p) {
    final dx = p.x - position.x, dy = p.y - position.y;
    return CadVec3(
      (_c * dx + _s * dy) / scale.x + base.x,
      (_c * dy - _s * dx) / scale.y + base.y,
    );
  }
}
