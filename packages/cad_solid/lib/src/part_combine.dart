import 'package:cad_model/cad_model.dart';

import 'assembly.dart';
import 'frame.dart';
import 'part_source.dart';
import 'solid_feature.dart';

/// The solids of a part where an insert puts them.
class PlacedSolids {
  const PlacedSolids._(
    this.insert,
    this.source,
    this.solids,
    this._place,
    this._scale,
  );

  /// What [insert] shows in [d], or null when that isn't a part made of
  /// solids, or is one that it mirrors, stretches, repeats or clips.
  static PlacedSolids? of(CadDrawing d, CadInsert insert) {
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
    final List<SolidFeature>? solids;
    try {
      solids = source.solids;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
    if (solids == null || solids.isEmpty) return null;
    // The solids are scaled first, and then moved.
    final place = placeOfInsert(
      CadInsert(
        insert.props,
        block: insert.block,
        position: insert.position,
        rotation: insert.rotation,
        normal: insert.normal,
      ),
      block.basePoint * k,
    )!;
    final own = source.frame;
    return PlacedSolids._(
      insert,
      source,
      solids,
      place.moveFrame(Frame3(own.origin * k, own.x, own.y, own.z)),
      k,
    );
  }

  final CadInsert insert;
  final PartSource source;

  /// In the part's own coordinates.
  final List<SolidFeature> solids;

  /// Takes the part's own coordinates, times [_scale], to those the insert
  /// is in.
  final Frame3 _place;
  final double _scale;

  /// [solids] in the own coordinates of [other]. Formulas go when they are
  /// scaled.
  List<SolidFeature> seenFrom(PlacedSolids other) {
    if (identical(this, other)) return solids;
    final way = other._place.inverse.moveFrame(_place);
    final moved = Frame3(way.origin * (1 / other._scale), way.x, way.y, way.z);
    return [
      for (final s in solids) s.scaled(_scale / other._scale).moved(moved),
    ];
  }
}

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
  SolidFeature joined(SolidKind kind, List<SolidFeature> all) => all.length == 1
      ? all.single
      : SolidFeature(kind: kind, sizes: const {}, parts: all);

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
    SolidKind.intersection => joined(kind, [
      for (final p in parts) joined(SolidKind.union, seen[p]!),
    ]),
    SolidKind.subtraction => joined(kind, [
      joined(SolidKind.union, all(parts)),
      ...all(tools),
    ]),
    _ => joined(SolidKind.union, all(parts)),
  };
  final old = first.source;
  final made = PartSource.solids([whole], units: old.units, parameters: names);
  return PartSource(
    id: separate ? made.id : old.id,
    kind: made.kind,
    data: made.data,
    units: old.units,
    name: old.name,
    material: old.material,
    density: old.density,
    frame: old.frame,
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
