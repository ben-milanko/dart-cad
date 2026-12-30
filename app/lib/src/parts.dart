import 'package:cad_edit/cad_edit.dart' show XrefContents, blockNameOf;
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';

import 'assembly_model.dart';

/// Whether [d] can keep parts: a DGN file has no place for their design.
bool keepsParts(CadDrawing d) =>
    d.format != CadFormat.dgnV7 && d.format != CadFormat.dgnV8;

/// The part among [entities], when a single one is there. One read from
/// another program's file has no design until [recognizePart] finds it.
PartSource? partIn(CadDrawing d, Iterable<CadEntity> entities) {
  final sources = {
    for (final e in entities)
      if (e is CadInsert)
        if (PartSource.decode(d.block(e.block)?.source) case final s?
            when s.kind != PartSource.importedKind)
          s.id: s,
  };
  return sources.length == 1 ? sources.values.first : null;
}

/// The part of [d] with this [id], or null when it isn't shown anywhere, as
/// deleting it leaves its block behind. Not one in a file that [d] references,
/// as that can only be changed there.
PartSource? partWithId(CadDrawing d, String? id) {
  if (id == null) return null;
  for (final (block, part) in partsOf(d)) {
    if (block.fromXref) continue;
    if (part.id == id && _shown(d, block.name)) return part;
  }
  return null;
}

/// The reference to another file that the last of [path] is in, or is itself;
/// the outermost where files reference others.
CadBlock? linkedIn(CadDrawing d, Iterable<CadInsert> path) => path
    .map((e) => d.block(e.block))
    .nonNulls
    .where((b) => b.isXref && !b.fromXref)
    .firstOrNull;

bool _shown(CadDrawing d, String block) =>
    [d.modelSpace, for (final b in d.blocks.values) b.entities].any(
      (list) => list.any(
        (e) => e is CadInsert && e.block.toUpperCase() == block.toUpperCase(),
      ),
    );

/// Another program's solid, and the part that has its shape.
class RecognizedPart {
  const RecognizedPart(this.block, this.part, {this.squared = false});

  /// What the drawing has until the part is changed.
  final CadBlock block;
  final PartSource part;

  /// See [SheetRecognition.squared].
  final bool squared;

  /// Whether [d] still shows the solid, and not the part.
  bool isIn(CadDrawing d) =>
      identical(d.block(block.name), block) && _shown(d, block.name);
}

/// What [recognizePart] found, as looking takes a while: a double-click asks
/// more than once.
final _found = Expando<(CadUnits, RecognizedPart?, SheetMetalException?)>();

/// The sheet metal part with the shape of the solid among [entities], such as
/// one made in nanoCAD, or null when a single solid isn't there. Throws a
/// [SheetMetalException] when it has another shape.
RecognizedPart? recognizePart(CadDrawing d, Iterable<CadEntity> entities) {
  final solids = {
    for (final e in entities)
      if (e is CadInsert)
        if (d.block(e.block) case final b? when isForeignSolid(b)) b,
  };
  if (solids.length != 1) return null;
  final block = solids.first;
  var known = _found[block];
  if (known == null || known.$1 != d.units) {
    try {
      known = (d.units, _recognize(block, d.units), null);
    } on SheetMetalException catch (e) {
      known = (d.units, null, e);
    }
    _found[block] = known;
  }
  if (known.$3 case final why?) throw why;
  return known.$2;
}

RecognizedPart _recognize(CadBlock block, CadUnits units) {
  final (part, :squared) = recognizeBlock(block, units);
  return RecognizedPart(block, part, squared: squared);
}

/// Changes [part] in the drawing of [c] as one step to undo: in place of the
/// one with its id, wherever that is shown, or of the solid it was
/// [recognized] in. Not a step when it is there already as it is. False when
/// the drawing shows neither.
bool putPart(
  CadViewController c,
  PartSource part, {
  required String label,
  RecognizedPart? recognized,
}) {
  final d = c.drawing;
  if (recognized != null &&
      recognized.part.id == part.id &&
      recognized.isIn(d)) {
    final solid = recognized.block;
    if (recognized.part.encode() != part.encode()) {
      final props = solid.entities.firstOrNull?.props;
      final block = part.block(
        solid.name,
        props: props ?? const CadEntityProps(),
      );
      final follows = block == null
          ? null
          : DrawingAssembly.of(d).follow(
              d,
              (p) => p.block?.toUpperCase() == block.name.toUpperCase()
                  ? block
                  : null,
              (e, from, to) => moveInsert(d, e, from, to),
            );
      c.session.redefine(
        [?block, ?follows?.block],
        replace: follows?.replace ?? const {},
        label: label,
      );
    }
    return true;
  }
  final old = partWithId(d, part.id);
  if (old == null) return false;
  if (old.encode() != part.encode()) {
    final change = changePart(
      d,
      part,
      builders: {
        ...workshopBuilders(d),
        ...assemblyBuilders(
          d,
          move: (e, from, to) => moveInsert(d, e, from, to),
        ),
      },
    );
    c.session.redefine(change.blocks, replace: change.replace, label: label);
  }
  return true;
}

/// Puts [part] into the drawing of [c] as [putPart] does, or else to the
/// right of everything, or with its origin [at]. When converting a sketch,
/// [outline] is replaced by the new part. Selects it when nothing else
/// is.
void keepPart(
  CadViewController c,
  PartSource part, {
  required String label,
  RecognizedPart? recognized,
  CadVec3? at,
  List<CadEntity> outline = const [],
}) {
  final d = c.drawing;
  if (putPart(c, part, label: label, recognized: recognized)) {
    if (c.selection.isEmpty) {
      final solid = recognized != null && recognized.isIn(d)
          ? recognized.block.name
          : null;
      final shown = c.entities.where(
        (e) => solid == null
            ? partIn(d, [e])?.id == part.id
            : e is CadInsert && d.block(e.block)?.name == solid,
      );
      c.select([...shown.take(1)]);
    }
    return;
  }
  // The block it had before it was deleted, or else a new one.
  var name = partsOf(d)
      .where((p) => p.$2.id == part.id && !p.$1.fromXref)
      .firstOrNull
      ?.$1
      .name;
  for (var i = 1; name == null; i++) {
    if (d.block('PART$i') == null) name = 'PART$i';
  }
  final block = part.block(name);
  if (block == null) {
    if (outline.isNotEmpty) {
      throw SheetMetalException(
        'The outline made an empty part. Check its dimensions.',
      );
    }
    return;
  }
  final size = CadBounds();
  for (final f in block.entities.cast<CadFace>()) {
    for (final p in f.corners) {
      size.add(p.x, p.y);
    }
  }
  final used = c.displayList.bounds;
  final scale = unitsPerMm(d.units) / unitsPerMm(part.units);
  at ??= used.isEmpty
      ? CadVec3.zero
      : CadVec3(
          used.maxX + (size.width * 0.1 - size.minX) * scale,
          used.minY - size.minY * scale,
        );
  final insert = CadInsert(
    outline.isEmpty
        ? c.newProps
        : CadEntityProps(layer: outline.first.props.layer),
    block: block.name,
    position: at,
    scale: CadVec3(scale, scale, scale),
  );
  c.session.change(
    c.entities,
    remove: outline,
    add: [insert],
    blocks: [block],
    label: label,
  );
  if (outline.isNotEmpty || c.selection.isEmpty) c.select([insert]);
  if (outline.isEmpty) c.zoomExtents();
}

/// What [block] is called when it shows a part or holds some, or null when
/// only the program that made it knows it by its name.
String? nameOfPart(CadBlock block) =>
    switch (PartSource.decode(block.source)?.name) {
      final n? when n.isNotEmpty => n,
      _ => block.isAnonymous ? null : block.name,
    };

/// Calls [block], which is another program's solid or has parts in it, by
/// [name] as one step to undo. The solid stays as it is and only remembers
/// the name. Others are blocks with that name from then on, so no other
/// block can have it and [blockNameOf] must take it.
void renamePart(
  CadViewController c,
  CadBlock block,
  String name, {
  required String label,
}) {
  final d = c.drawing;
  if (isForeignSolid(block)) {
    final source =
        PartSource.decode(block.source) ??
        PartSource.imported(from: d.format.name, faces: const []);
    c.session.redefine([
      block.copyWith(source: source.copyWith(name: name.trim()).encode()),
    ], label: label);
    return;
  }
  final to = blockNameOf(name)!;
  c.session.renameBlock(
    block.name,
    to,
    also: designsNaming(d, block.name, to),
    label: label,
  );
}

/// Shows in the drawing of [c] what was [read] again from files that it
/// references, by the name of the reference, and draws again what was made
/// from the parts in them, such as flat patterns, as a step to undo.
void showLinks(
  CadViewController c,
  Map<String, XrefContents> read, {
  required String label,
}) {
  final d = c.drawing;
  Map<String, PartSource> linked() => {
    for (final (block, part) in partsOf(d))
      if (block.fromXref && partWithId(d, part.id) == null) part.id: part,
  };
  final before = linked();
  final builders = {
    if (before.isNotEmpty) ...workshopBuilders(d),
    if (before.isNotEmpty)
      ...assemblyBuilders(d, move: (e, from, to) => moveInsert(d, e, from, to)),
  };
  c.showXrefs(read);
  for (final part in linked().values) {
    final old = before[part.id];
    if (old == null || old.encode() == part.encode()) continue;
    final change = changePart(d, part, builders: builders);
    if (change.blocks.isEmpty) continue;
    c.session.redefine(change.blocks, replace: change.replace, label: label);
  }
}
