import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';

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

/// Puts [part] into the drawing of [c] as one step to undo: in place of the
/// one with its id, wherever that is shown, or else to the right of
/// everything. Not a step when it is there already as it is. Selects it when
/// nothing else is.
void keepPart(CadViewController c, PartSource part, {required String label}) {
  final d = c.drawing;
  final old = partWithId(d, part.id);
  if (old != null) {
    if (old.encode() != part.encode()) {
      final change = changePart(d, part);
      c.session.redefine(change.blocks, replace: change.replace, label: label);
    }
    if (c.selection.isEmpty) {
      final shown = c.entities.where((e) => partIn(d, [e])?.id == part.id);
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
  final at = used.isEmpty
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
