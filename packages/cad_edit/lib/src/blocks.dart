import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'affine.dart';
import 'entity_ops.dart';

/// [e] placed anew: each given value replaces its own, and the attributes
/// keep their place on the block. [rotation] is in radians. A [scaleX] or
/// [scaleY] of zero is ignored, as nothing would be left to see or pick.
///
/// For references in the drawing plane: [e] comes back as it is when its
/// normal isn't +Z.
CadInsert placeInsert(
  CadInsert e, {
  double? x,
  double? y,
  double? scaleX,
  double? scaleY,
  double? rotation,
}) {
  if (!e.normal.isUnitZ) return e;
  double usable(double? v, double or) => v == null || v == 0 ? or : v;
  final p = e.position, s = e.scale;
  final to = CadVec3(x ?? p.x, y ?? p.y, p.z);
  final scale = CadVec3(usable(scaleX, s.x), usable(scaleY, s.y), s.z);
  final turned = rotation ?? e.rotation;
  final m =
      CadMatrix.translation(to.x, to.y) *
      CadMatrix.rotationZ(turned) *
      CadMatrix.scale(
        s.x == 0 ? 1 : scale.x / s.x,
        s.y == 0 ? 1 : scale.y / s.y,
      ) *
      CadMatrix.rotationZ(-e.rotation) *
      CadMatrix.translation(-p.x, -p.y);
  return CadInsert(
    e.props,
    block: e.block,
    position: to,
    scale: scale,
    rotation: turned,
    columns: e.columns,
    rows: e.rows,
    columnSpacing: e.columnSpacing,
    rowSpacing: e.rowSpacing,
    attributes: [
      for (final a in e.attributes) transformAffine(a, m)!.single as CadText,
    ],
    normal: e.normal,
    clip: [for (final c in e.clip) m.map(c)],
  );
}

/// [e] with the text of its attributes replaced: [values] goes by position
/// in [CadInsert.attributes], and null leaves that one alone.
CadInsert withAttributeValues(CadInsert e, List<String?> values) =>
    withAttributes(e, [
      for (final (i, a) in e.attributes.indexed)
        switch (i < values.length ? values[i] : null) {
          final v? when v != a.text => copyText(a, text: v),
          _ => a,
        },
    ]);
