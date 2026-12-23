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

/// [e] as a reference to [block].
CadInsert referenceTo(CadInsert e, String block) => CadInsert(
  e.props,
  block: block,
  position: e.position,
  scale: e.scale,
  rotation: e.rotation,
  columns: e.columns,
  rows: e.rows,
  columnSpacing: e.columnSpacing,
  rowSpacing: e.rowSpacing,
  attributes: e.attributes,
  normal: e.normal,
  clip: e.clip,
);

/// [e] with every mention of the block [from] (in any case) changed to [to],
/// also as an arrowhead, or [e] itself when there is none.
CadEntity withBlockRenamed(CadEntity e, String from, String to) {
  bool named(String block) => block.toUpperCase() == from.toUpperCase();
  switch (e) {
    case CadInsert() when named(e.block):
      return referenceTo(e, to);
    case CadLeader() when named(e.arrowBlock):
      return e.copyWith(arrowBlock: to);
    case CadDimension():
      final style = withArrowRenamed(e.style, from, to);
      final picture = [
        for (final part in e.picture) withBlockRenamed(part, from, to),
      ];
      final same = picture.indexed.every(
        (x) => identical(x.$2, e.picture[x.$1]),
      );
      if (identical(style, e.style) && same) return e;
      return e.copyWith(style: style, picture: same ? null : picture);
    default:
      return e;
  }
}

/// [s] with the arrowheads that are the block [from] called [to], or [s]
/// itself when there are none.
CadDimStyle withArrowRenamed(CadDimStyle s, String from, String to) =>
    s.withValues({
      for (var code = CadDimVar.leaderBlock; code <= CadDimVar.block2; code++)
        if (s.string(code).toUpperCase() == from.toUpperCase()) code: to,
    });

/// [name] as a block's name, or null when it can't be one: it is empty, or
/// has a character that DWG and DXF files keep for themselves.
String? blockNameOf(String name) {
  final n = name.trim();
  return n.isEmpty || n.length > 255 || n.contains(RegExp(r'[<>/\\":;?*|,=`]'))
      ? null
      : n;
}

/// The blocks AutoCAD puts in a drawing for the arrowheads of dimensions.
const _arrowheads = {
  '_ARCHTICK',
  '_BOXBLANK',
  '_BOXFILLED',
  '_CLOSED',
  '_CLOSEDBLANK',
  '_DATUMBLANK',
  '_DATUMFILLED',
  '_DOT',
  '_DOTBLANK',
  '_DOTSMALL',
  '_INTEGRAL',
  '_NONE',
  '_OBLIQUE',
  '_OPEN',
  '_OPEN30',
  '_OPEN90',
  '_ORIGIN',
  '_ORIGIN2',
  '_SMALL',
};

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
          !_arrowheads.contains(b.name.toUpperCase()) &&
          !identical(b.entities, drawing.modelSpace) &&
          !layouts.contains(b.name.toUpperCase()))
        b,
  ]..sort((a, b) => a.name.toUpperCase().compareTo(b.name.toUpperCase()));
}

/// How many references there are of each block of [drawing], in its spaces and
/// in other blocks, by upper-case name. An array counts once.
Map<String, int> blockReferences(CadDrawing drawing) {
  final out = <String, int>{};
  final lists = Set<List<CadEntity>>.identity()
    ..add(drawing.modelSpace)
    ..addAll([
      for (final b in drawing.blocks.values)
        // A view has the same ones once more.
        if (b.viewOf == null) b.entities,
    ]);
  for (final list in lists) {
    for (final e in list) {
      if (e is! CadInsert) continue;
      out.update(e.block.toUpperCase(), (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return out;
}

/// Upper-case names of the blocks that show the block [name]: its own, and
/// those with a reference of it in them, however deep.
Set<String> blocksShowing(CadDrawing drawing, String name) {
  final inside = <String, Set<String>>{};
  for (final b in drawing.blocks.values) {
    for (final e in b.entities) {
      if (e is! CadInsert) continue;
      (inside[e.block.toUpperCase()] ??= {}).add(b.name.toUpperCase());
    }
  }
  final out = <String>{};
  void add(String key) {
    if (out.add(key)) inside[key]?.forEach(add);
  }

  add(name.toUpperCase());
  return out;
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
}) => _withValues(
  CadInsert(
    props,
    block: block.name,
    position: position,
    scale: CadVec3(scale, scale, scale),
    rotation: rotation,
  ),
  block,
  (d) => values[d],
);

/// [e], a reference of [block], with the attributes its block defines: each
/// in its place, with what [value] gives or the default.
CadInsert _withValues(
  CadInsert e,
  CadBlock block,
  String? Function(CadAttributeDefinition) value,
) {
  final p = e.position, b = block.basePoint;
  final m =
      CadMatrix.ocs(e.normal) *
      CadMatrix.translation(p.x, p.y, p.z) *
      CadMatrix.rotationZ(e.rotation) *
      CadMatrix.scale(e.scale.x, e.scale.y, e.scale.z) *
      CadMatrix.translation(-b.x, -b.y, -b.z);
  return withAttributes(e, [
    for (final d in block.attributeDefinitions)
      if (!d.constant) transformAffine(d.value(value(d)), m)!.single as CadText,
  ]);
}

/// The references of [block] in [entities], each with the version of it that
/// has the attributes the block defines now. Values stay with their tag;
/// ones the block no longer asks for go.
Map<CadInsert, CadInsert> syncAttributes(
  CadBlock block,
  Iterable<CadEntity> entities,
) {
  final key = block.name.toUpperCase();
  final out = Map<CadInsert, CadInsert>.identity();
  for (final e in entities) {
    if (e is! CadInsert || e.block.toUpperCase() != key) continue;
    if (e.attributes.isEmpty && block.attributeDefinitions.isEmpty) continue;
    final values = {
      for (final a in e.attributes)
        if (a is CadAttribute) a.tag.toUpperCase(): a.text,
    };
    out[e] = _withValues(e, block, (d) => values[d.tag.toUpperCase()]);
  }
  return out;
}
