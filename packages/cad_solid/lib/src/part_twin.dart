import 'package:cad_model/cad_model.dart';

import 'foreign_solid.dart';
import 'frame.dart';
import 'part_source.dart';
import 'sheet_metal.dart';
import 'sheet_recognize.dart';
import 'sheet_steps.dart';

/// The sheet metal part with the shape of the solid that [block] shows, such
/// as one made in nanoCAD, in a drawing in [units], and whether its corners
/// are cut square where they weren't. Throws a [SheetMetalException] when it
/// has another shape.
(PartSource, {bool squared}) recognizeBlock(CadBlock block, CadUnits units) {
  final found = recognizeSheetMetal(
    surfacesOf(block),
    tolerance: 0.01 * unitsPerMm(units),
    history: block.history,
  );
  final part = found.part;
  if (part == null) throw SheetMetalException(found.problem!.reason);
  final frame = found.frame!;
  final source = PartSource.sheetHistory(
    sheetHistoryFrom(
      part,
      frame,
      block.history,
      tolerance: 0.02 * unitsPerMm(units),
    ),
    units: units,
  ).copyWith(frame: frame, name: PartSource.decode(block.source)?.name);
  return (source, squared: found.squared);
}

/// The opposite hand of a part, or the part in another size: a design of its
/// own, and where to put it.
class PartTwin {
  PartTwin._(this.source, this._of, this._scale, this._up);

  /// The design of the other hand of [part]. Null when it is neither sheet
  /// metal nor solids. Throws what building the part does.
  static PartTwin? mirrored(PartSource part) {
    if (part.sheetHistory case final history?) {
      final sheet = part.sheetMetal;
      if (sheet == null) return null;
      // It is turned over through the middle of the sheet.
      return PartTwin._(
        _as(part, history.mirrored.toJson()),
        part.frame,
        1,
        sheet.thickness,
      );
    }
    if (part.solids case final all?) {
      final level = MirrorPlane(CadVec3.zero, CadVec3.unitZ);
      return PartTwin._(
        _as(part, {
          'solids': [for (final s in all) s.mirrored(level).toJson()],
        }),
        part.frame,
        1,
        0,
      );
    }
    return null;
  }

  /// The design of [part] made [by] times as large, with an id of its own
  /// unless [same]. Null unless it is solids: sheet metal would get another
  /// thickness.
  static PartTwin? scaled(PartSource part, double by, {bool same = false}) {
    final all = part.solids;
    if (all == null) return null;
    return PartTwin._(
      _as(part, {
        'solids': [for (final s in all) s.scaled(by).toJson()],
      }, id: same ? part.id : null),
      part.frame,
      by,
      null,
    );
  }

  static PartSource _as(
    PartSource part,
    Map<String, Object?> data, {
    String? id,
  }) => PartSource(
    id: id ?? PartSource.newId(),
    kind: part.kind,
    units: part.units,
    // It is rolled back as far as [part] is.
    data: {...data, 'end': ?part.data['end']},
    name: part.name,
    material: part.material,
    density: part.density,
    look: part.look,
  );

  /// Has its own coordinates for those of its block.
  final PartSource source;

  final Frame3 _of;
  final double _scale;

  /// When mirrored, how high the part's own zero is in the other hand.
  final double? _up;

  /// Where a block of [source] goes so that it looks like what the part's
  /// block shows at [place] once [map] is applied, which has to mirror or
  /// scale as this does.
  Frame3 at(Frame3 place, CadVec3 Function(CadVec3) map) {
    final f = place.moveFrame(_of);
    final up = _up;
    final from = up == null ? f.origin : f.at(0, 0, up);
    final o = map(from);
    CadVec3 along(CadVec3 v) => (map(from + v) - o) * (1 / _scale);
    return Frame3(
      o,
      along(f.x),
      along(f.y),
      up == null ? along(f.z) : along(f.z) * -1,
    );
  }
}
