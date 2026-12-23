import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';

import 'assembly_model.dart';

/// Whether [d] can keep parts: a DGN file has no place for their design.
bool keepsParts(CadDrawing d) =>
    d.format != CadFormat.dgnV7 && d.format != CadFormat.dgnV8;

/// The part among [entities], when a single one is there.
PartSource? partIn(CadDrawing d, Iterable<CadEntity> entities) {
  final sources = {
    for (final e in entities)
      if (e is CadInsert)
        for (final s in [?PartSource.decode(d.block(e.block)?.source)]) s.id: s,
  };
  return sources.length == 1 ? sources.values.first : null;
}

/// The part of [d] with this [id], or null when it isn't shown anywhere, as
/// deleting it leaves its block behind.
PartSource? partWithId(CadDrawing d, String? id) {
  if (id == null) return null;
  for (final (block, part) in partsOf(d)) {
    if (part.id == id && _shown(d, block.name)) return part;
  }
  return null;
}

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
        if (d.block(e.block) case final b? when b.hasSurfaces) b,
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
  final found = recognizeSheetMetal(
    block.surfaces,
    tolerance: 0.01 * unitsPerMm(units),
    history: block.history,
  );
  final part = found.part;
  if (part == null) throw SheetMetalException(found.problem!.reason);
  final frame = found.frame!;
  return RecognizedPart(
    block,
    PartSource.sheetHistory(
      sheetHistoryFrom(
        part,
        frame,
        block.history,
        tolerance: 0.02 * unitsPerMm(units),
      ),
      units: units,
    ).copyWith(frame: frame),
    squared: found.squared,
  );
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
        ...modelViewBuilders(d),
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
/// right of everything, or with its origin [at]. Selects it when nothing else
/// is.
void keepPart(
  CadViewController c,
  PartSource part, {
  required String label,
  RecognizedPart? recognized,
  CadVec3? at,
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
  var name = partsOf(d).where((p) => p.$2.id == part.id).firstOrNull?.$1.name;
  for (var i = 1; name == null; i++) {
    if (d.block('PART$i') == null) name = 'PART$i';
  }
  final block = part.block(name);
  if (block == null) return;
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
    c.newProps,
    block: block.name,
    position: at,
    scale: CadVec3(scale, scale, scale),
  );
  c.session.change(c.entities, add: [insert], blocks: [block], label: label);
  if (c.selection.isEmpty) c.select([insert]);
  c.zoomExtents();
}
