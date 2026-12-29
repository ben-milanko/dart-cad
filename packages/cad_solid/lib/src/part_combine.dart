import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'frame.dart';
import 'part_source.dart';
import 'sheet_history.dart';
import 'sheet_metal.dart';
import 'solid_feature.dart';

/// A part where an insert puts it.
sealed class PlacedDesign {
  const PlacedDesign._(this.insert, this.source, this._place, this._scale);

  final CadInsert insert;
  final PartSource source;

  /// Takes the part's own coordinates, times [_scale], to those the insert
  /// is in.
  final Frame3 _place;
  final double _scale;

  /// Where [p] of the part is in the space that the insert is in.
  CadVec3 toSpace(CadVec3 p) => _place.movePoint(p * _scale);

  /// Where [p] of that space is in the part.
  CadVec3 fromSpace(CadVec3 p) => _place.local(p) * (1 / _scale);

  /// What [insert] shows in [d], or null when that isn't a sheet metal part
  /// or one made of solids, or is one that it mirrors, stretches, repeats or
  /// clips.
  static PlacedDesign? of(CadDrawing d, CadInsert insert) {
    final block = d.block(insert.block);
    final source = PartSource.decode(block?.source);
    if (block == null || source == null) return null;
    final k = insert.scale.x;
    if (k <= 0 ||
        (insert.scale.y / k - 1).abs() > 1e-9 ||
        (insert.scale.z / k - 1).abs() > 1e-9 ||
        insert.columns > 1 ||
        insert.rows > 1 ||
        insert.clip.isNotEmpty) {
      return null;
    }
    // The part is scaled first, and then moved.
    final own = source.frame;
    final place = placeOfInsert(
      CadInsert(
        insert.props,
        block: insert.block,
        position: insert.position,
        rotation: insert.rotation,
        normal: insert.normal,
      ),
      block.basePoint * k,
    )!.moveFrame(Frame3(own.origin * k, own.x, own.y, own.z));
    try {
      if (source.sheetHistory case final history?) {
        return PlacedSheet._(insert, source, place, k, history);
      }
      final solids = source.solids;
      return solids == null || solids.isEmpty
          ? null
          : PlacedSolids._(insert, source, place, k, solids);
    } on FormatException {
      return null;
    } on SheetMetalException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// The solids of a part where an insert puts them.
class PlacedSolids extends PlacedDesign {
  PlacedSolids._(
    super.insert,
    super.source,
    super._place,
    super._scale,
    this.solids,
  ) : super._();

  /// In the part's own coordinates.
  final List<SolidFeature> solids;

  /// The same as they are shown, one perhaps rolled back.
  late final List<SolidFeature> shown = PartSource.shown(solids, source.rolled);

  /// How much larger they are in the space that the insert is in.
  double get scale => _scale;

  /// [solids] in the own coordinates of [other]. Formulas go when they are
  /// scaled.
  List<SolidFeature> seenFrom(PlacedDesign other) {
    if (identical(this, other)) return solids;
    final way = other._place.inverse.moveFrame(_place);
    final moved = Frame3(way.origin * (1 / other._scale), way.x, way.y, way.z);
    return [
      for (final s in solids) s.scaled(_scale / other._scale).moved(moved),
    ];
  }
}

/// A sheet metal part where an insert puts it.
class PlacedSheet extends PlacedDesign {
  const PlacedSheet._(
    super.insert,
    super.source,
    super._place,
    super._scale,
    this.history,
  ) : super._();

  final SheetHistory history;
}

SolidFeature _joined(SolidKind kind, List<SolidFeature> all) => all.length == 1
    ? all.single
    : SolidFeature(kind: kind, sizes: const {}, parts: all);

/// The design of [sheet] with [solids] joined to it, each as a step at the end
/// of its history, on the piece it touches most. It stays sheet metal with
/// the same flat pattern, and keeps its id unless it is to be [separate].
///
/// Throws a [SheetMetalException] when one of them doesn't touch it.
PartSource joinToSheetPart(
  PlacedSheet sheet,
  List<PlacedSolids> solids, {
  bool separate = false,
}) {
  final history = sheet.history;
  _checkFolded(history);
  final built = history.build(), part = built.part;
  final base = history.steps.first.id;
  final on = {
    for (final MapEntry(key: id, value: p) in built.places.entries)
      if (p.index == null) p.path.join('.'): id,
  };
  return _withSteps(sheet, [
    for (final s in solids)
      () {
        final body = part.bodyFrom(
          _joined(SolidKind.union, s.seenFrom(sheet)).withoutFormulas(),
        );
        return (on[body.path.join('.')] ?? base, BodyShape(body));
      }(),
  ], separate);
}

/// The design of [sheet] with [tools] cut out of it, each as a step at the
/// end of its history. It stays sheet metal, and keeps its id unless it is
/// to be [separate].
///
/// Throws a [SheetMetalException] when one of them can't be cut out.
PartSource cutSheetPart(
  PlacedSheet sheet,
  List<PlacedSolids> tools, {
  bool separate = false,
}) {
  _checkFolded(sheet.history);
  final base = sheet.history.steps.first.id;
  return _withSteps(sheet, [
    for (final t in tools)
      (
        base,
        // The part has names of its own.
        CutShape(
          SheetCut(
            _joined(SolidKind.union, t.seenFrom(sheet)).withoutFormulas(),
          ),
        ),
      ),
  ], separate);
}

/// Throws when some of the part is unbent.
void _checkFolded(SheetHistory history) {
  bool opened(SheetStep s) => switch (s.shape) {
    FlangeShape(:final flange) => flange.unbent,
    UnfoldShape() => true,
    _ => false,
  };
  if (history.steps.any((s) => !s.suppressed && opened(s))) {
    // It isn't where it will be in the finished part.
    throw SheetMetalException('Fold the unbent flanges first');
  }
}

PartSource _withSteps(
  PlacedSheet sheet,
  List<(int on, SheetShape shape)> shapes,
  bool separate,
) {
  final steps = sheet.history.steps;
  var next = steps.fold(0, (m, s) => s.id > m ? s.id : m) + 1;
  final added = [
    for (final (on, shape) in shapes)
      SheetStep(id: next++, on: on, shape: shape),
  ];
  final history = SheetHistory([
    ...steps,
    ...added,
  ], parameters: sheet.history.parameters);
  final old = sheet.source;
  final errors = history.build(tolerance: 0.05 * unitsPerMm(old.units)).errors;
  for (final s in added) {
    if (errors[s.id] case final why?) throw SheetMetalException(why);
  }
  return remade(
    old,
    PartSource.sheetHistory(history, units: old.units),
    separate,
  );
}

/// [made] in the place of [old], or as a part of its own.
PartSource remade(PartSource old, PartSource made, bool separate) => PartSource(
  id: separate ? made.id : old.id,
  kind: made.kind,
  data: made.data,
  units: old.units,
  name: old.name,
  material: old.material,
  density: old.density,
  look: old.look,
  frame: old.frame,
);

/// The design of the first of [parts] with all of them combined by [kind]:
/// a union, an intersection, or a subtraction, which cuts [tools] away from
/// them. The solids of one part count as one. Building it throws a
/// `SolidException` when nothing is left.
///
/// It keeps the id, so that it takes the place of that part everywhere.
/// With [separate] it is a new part.
PartSource combineParts(
  SolidKind kind,
  List<PlacedSolids> parts, {
  List<PlacedSolids> tools = const [],
  bool separate = false,
}) {
  final first = parts.first;
  // Names that mean something else in the first part go from the others.
  var names = first.source.parameters;
  final seen = <PlacedSolids, List<SolidFeature>>{};
  for (final p in [...parts, ...tools]) {
    final solids = p.seenFrom(first);
    final used = solids.any((s) => s.allFormulas.isNotEmpty);
    final both = used ? names.joined(p.source.parameters) : names;
    seen[p] = both == null
        ? [for (final s in solids) s.withoutFormulas()]
        : solids;
    names = both ?? names;
  }

  List<SolidFeature> all(List<PlacedSolids> parts) => [
    for (final p in parts) ...seen[p]!,
  ];

  final whole = switch (kind) {
    SolidKind.intersection => _joined(kind, [
      for (final p in parts) _joined(SolidKind.union, seen[p]!),
    ]),
    SolidKind.subtraction => _joined(kind, [
      _joined(SolidKind.union, all(parts)),
      ...all(tools),
    ]),
    _ => _joined(SolidKind.union, all(parts)),
  };
  final old = first.source;
  return remade(
    old,
    PartSource.solids([whole], units: old.units, parameters: names),
    separate,
  );
}

/// How many times the drawing shows the block called [name].
int timesShown(CadDrawing d, String name) {
  final key = name.toUpperCase();
  var n = 0;
  for (final list in [
    d.modelSpace,
    for (final b in d.blocks.values) b.entities,
  ]) {
    for (final e in list) {
      if (e is CadInsert && e.block.toUpperCase() == key) {
        n += e.columns * e.rows;
      }
    }
  }
  return n;
}
