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

/// [name] as a block's name, or null when it can't be one: it is empty, or
/// has a character that DWG and DXF files keep for themselves.
String? blockNameOf(String name) {
  final n = name.trim();
  return n.isEmpty || n.length > 255 || n.contains(RegExp(r'[<>/\\":;?*|,=`]'))
      ? null
      : n;
}

/// The blocks of [drawing] that can be inserted by name, sorted: not the
/// ones made for one object, the layouts, or what belongs to another file.
List<CadBlock> insertableBlocks(CadDrawing drawing) {
  final layouts = {for (final l in drawing.layouts) l.block.toUpperCase()};
  return [
    for (final b in drawing.blocks.values)
      if (!b.isAnonymous &&
          !b.isXref &&
          !b.fromXref &&
          b.viewOf == null &&
          !identical(b.entities, drawing.modelSpace) &&
          !layouts.contains(b.name.toUpperCase()))
        b,
  ]..sort((a, b) => a.name.toUpperCase().compareTo(b.name.toUpperCase()));
}

/// Whether [entities] show the block [name], themselves or through the
/// blocks they reference. Such entities can't become part of it.
bool showsBlock(CadDrawing drawing, Iterable<CadEntity> entities, String name) {
  final seen = {name.toUpperCase()};
  bool shows(Iterable<CadEntity> es) {
    for (final e in es) {
      if (e is! CadInsert) continue;
      final key = e.block.toUpperCase();
      if (key == name.toUpperCase()) return true;
      if (seen.add(key) && shows(drawing.block(key)?.entities ?? const [])) {
        return true;
      }
    }
    return false;
  }

  return shows(entities);
}

/// A reference of [block] at [position], turned by [rotation] radians and
/// scaled evenly, with a value for each attribute that can have one: the
/// one in [values], or the default.
CadInsert insertOf(
  CadBlock block,
  CadEntityProps props, {
  required CadVec3 position,
  double scale = 1,
  double rotation = 0,
  Map<CadAttributeDefinition, String> values = const {},
}) {
  final m =
      CadMatrix.translation(position.x, position.y, position.z) *
      CadMatrix.rotationZ(rotation) *
      CadMatrix.scale(scale, scale, scale) *
      CadMatrix.translation(
        -block.basePoint.x,
        -block.basePoint.y,
        -block.basePoint.z,
      );
  return CadInsert(
    props,
    block: block.name,
    position: position,
    scale: CadVec3(scale, scale, scale),
    rotation: rotation,
    attributes: [
      for (final d in block.attributeDefinitions)
        if (!d.constant)
          transformAffine(d.value(values[d]), m)!.single as CadText,
    ],
  );
}
