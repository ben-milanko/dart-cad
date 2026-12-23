import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'formula.dart';
import 'frame.dart';
import 'mesh.dart';
import 'sheet_history.dart';
import 'sheet_metal.dart';
import 'solid.dart';
import 'solid_feature.dart';
import 'solid_mesh.dart';
import 'thread.dart';
import 'solid_outline.dart';
import 'solid_steps.dart';

/// Drawing units in a millimetre; drawings without units count as mm.
double unitsPerMm(CadUnits units) => switch (units) {
  CadUnits.inches => 1 / 25.4,
  CadUnits.feet => 1 / 304.8,
  CadUnits.miles => 1 / 1609344,
  CadUnits.centimeters => 0.1,
  CadUnits.meters => 0.001,
  CadUnits.kilometers => 1e-6,
  CadUnits.unitless || CadUnits.millimeters => 1,
};

/// The design a block's entities are made from, as [CadBlock.source] holds
/// it. It is what counts: to change a part, change this and build the block
/// again with [block].
class PartSource {
  const PartSource({
    required this.id,
    required this.kind,
    required this.data,
    this.units = CadUnits.millimeters,
    this.uses = const [],
    this.name = '',
    this.material = '',
    this.density,
    this.look,
    this.frame = Frame3.world,
  });

  /// A sheet metal part. Without an [id] it gets a new one.
  factory PartSource.sheetMetal(
    SheetMetalPart part, {
    String? id,
    CadUnits units = CadUnits.millimeters,
  }) => PartSource(
    id: id ?? newId(),
    kind: sheetMetalKind,
    units: units,
    data: part.toJson(),
  );

  /// A sheet metal part that remembers how it was made, rolled back to its
  /// first [end] steps, if given.
  factory PartSource.sheetHistory(
    SheetHistory history, {
    int? end,
    String? id,
    CadUnits units = CadUnits.millimeters,
  }) => PartSource(
    id: id ?? newId(),
    kind: sheetMetalKind,
    units: units,
    data: {...history.toJson(), 'end': ?end},
    frame: history.shellFrame ?? Frame3.world,
  );

  /// This sheet metal part made as [history] says. A ruled shell stays on its
  /// bottom outline, although the face it is folded from moves.
  PartSource withHistory(SheetHistory history, {int? end}) {
    final from = sheetHistory?.shellFrame, to = history.shellFrame;
    return copyWith(
      data: {...history.toJson(), 'end': ?end},
      frame: from == null || to == null || _sameFrame(from, to)
          ? null
          : frame.moveFrame(from.inverse).moveFrame(to),
    );
  }

  static bool _sameFrame(Frame3 a, Frame3 b) =>
      a.origin == b.origin && a.x == b.x && a.y == b.y && a.z == b.z;

  /// Solids kept together as one part, one of which may be [rolled] back.
  factory PartSource.solids(
    List<SolidFeature> solids, {
    (int, int)? rolled,
    Parameters parameters = Parameters.none,
    String? id,
    CadUnits units = CadUnits.millimeters,
  }) => PartSource(
    id: id ?? newId(),
    kind: solidsKind,
    units: units,
    data: {
      'solids': [for (final s in solids) s.toJson()],
      if (rolled case (final solid, final count)?) 'end': [solid, count],
      if (!parameters.isEmpty) 'parameters': parameters.toJson(),
    },
  );

  /// A shape read from a file of the kind [from]. The triangles in its block
  /// are in order of the faces of the solid they are on, and [faces] says how
  /// many each has.
  factory PartSource.imported({
    required String from,
    required List<int> faces,
    String name = '',
    CadUnits units = CadUnits.millimeters,
  }) => PartSource(
    id: newId(),
    kind: importedKind,
    units: units,
    name: name,
    data: {'from': from, 'faces': faces},
  );

  /// How many triangles each face has, of [PartSource.imported].
  List<int> get importedFaces => switch (data['faces']) {
    final List<Object?> n when n.every((v) => v is int && v >= 0) => n.cast(),
    _ => const [],
  };

  static const sheetMetalKind = 'sheetMetal';
  static const solidsKind = 'solids';

  /// A shape from another program's file. The block's entities are all there
  /// is of it.
  static const importedKind = 'imported';
  static const _version = 1;

  /// Never changes, so that others can refer to this however its block is
  /// renamed.
  final String id;

  /// What [data] is. Others than those here belong to whoever builds them.
  final String kind;

  final Map<String, Object?> data;
  final CadUnits units;

  /// Ids of the sources this one is made from: a view names its part, an
  /// assembly all of its parts. It is built again when one changes.
  final List<String> uses;

  /// For parts lists. [density] is in grams per cubic centimetre.
  final String name, material;
  final double? density;

  /// How it looks in views that show materials.
  final CadMaterial? look;

  /// Where the design's own coordinates are in the block. The world's unless
  /// the block was there before the design, as with a part recognised in
  /// another program's solid.
  final Frame3 frame;

  static final _random = math.Random.secure();

  static String newId() => [
    for (var i = 0; i < 16; i++)
      _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();

  PartSource copyWith({
    Map<String, Object?>? data,
    List<String>? uses,
    String? name,
    String? material,
    double? density,
    Frame3? frame,
  }) => PartSource(
    id: id,
    kind: kind,
    units: units,
    data: data ?? this.data,
    uses: uses ?? this.uses,
    name: name ?? this.name,
    material: material ?? this.material,
    density: density ?? this.density,
    look: look,
    frame: frame ?? this.frame,
  );

  /// This made of something else, which can be nothing known.
  PartSource madeOf(String material, {double? density, CadMaterial? look}) =>
      PartSource(
        id: id,
        kind: kind,
        units: units,
        data: data,
        uses: uses,
        name: name,
        material: material,
        density: density,
        look: look,
        frame: frame,
      );

  String encode() => jsonEncode({
    'dartcad': _version,
    'id': id,
    'kind': kind,
    'units': units.name,
    if (uses.isNotEmpty) 'uses': uses,
    if (name.isNotEmpty) 'name': name,
    if (material.isNotEmpty) 'material': material,
    'density': ?density,
    if (look case final l?)
      'look': {'color': ?l.color, 'finish': l.finish.name},
    if (!identical(frame, Frame3.world))
      'frame': [
        for (final v in [frame.origin, frame.x, frame.z]) ...[v.x, v.y, v.z],
      ],
    'data': data,
  });

  /// The source [text] holds, or null when it is none, or one from a later
  /// version that this one could spoil.
  static PartSource? decode(String? text) {
    if (text == null) return null;
    try {
      final m = jsonDecode(text);
      if (m is! Map<String, Object?> || m['dartcad'] != _version) return null;
      return PartSource(
        id: m['id'] as String,
        kind: m['kind'] as String,
        units: CadUnits.values.byName(m['units'] as String),
        uses: (m['uses'] as List? ?? const []).cast<String>().toList(),
        name: m['name'] as String? ?? '',
        material: m['material'] as String? ?? '',
        density: (m['density'] as num?)?.toDouble(),
        look: switch (m['look']) {
          final Map<String, Object?> l => CadMaterial(
            color: l['color'] as int?,
            finish: CadFinish.named('${l['finish']}') ?? CadFinish.plain,
          ),
          _ => null,
        },
        frame: switch (m['frame']) {
          final List<Object?> n => () {
            CadVec3 at(int i) => CadVec3(
              (n[i] as num).toDouble(),
              (n[i + 1] as num).toDouble(),
              (n[i + 2] as num).toDouble(),
            );
            return frameAt(at(0), at(6), at(3));
          }(),
          _ => Frame3.world,
        },
        data: m['data'] as Map<String, Object?>,
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      // Also for a list that is too short.
      return null;
    }
  }

  /// The part this describes, null for another [kind]. Throws a
  /// [SheetMetalException] or a [FormatException] for a broken one, and so
  /// on for [solids] and [mesh].
  SheetMetalPart? get sheetMetal => sheetHistory
      ?.build(count: sheetEnd, tolerance: 0.05 * unitsPerMm(units))
      .part;

  /// How many of the steps of [sheetHistory] the part is rolled back to, or
  /// null for all.
  int? get sheetEnd => switch (data['end']) {
    final int n when n > 0 => n,
    _ => null,
  };

  /// How the sheet metal part this describes is made, or null.
  SheetHistory? get sheetHistory =>
      kind == sheetMetalKind ? SheetHistory.fromJson(data) : null;

  List<SolidFeature>? get solids => kind == solidsKind
      ? [for (final s in data['solids'] as List) SolidFeature.fromJson(s)]
      : null;

  /// The named sizes that formulas in it can use.
  Parameters get parameters => Parameters.fromJson(data['parameters']);

  /// Which of [solids] is shown as it was after its first steps, and how many
  /// of them. Null when all are whole.
  (int, int)? get rolled => switch (data['end']) {
    [final int solid, final int count] => (solid, count),
    _ => null,
  };

  /// [all] with the one that is [rolled] back as it was then.
  static List<SolidFeature> shown(List<SolidFeature> all, (int, int)? rolled) =>
      rolled == null
      ? all
      : [
          for (final (i, s) in all.indexed)
            i == rolled.$1 ? s.rolledBack(rolled.$2).fitted() : s,
        ];

  /// Its shape in the block, in [units], or null when it isn't a part
  /// itself.
  TriMesh? mesh() => _placed(sheetMetal);

  TriMesh? _placed(SheetMetalPart? part) {
    final m = _mesh(part);
    return m == null || identical(frame, Frame3.world)
        ? m
        : TriMesh(
            [for (final p in m.points) frame.movePoint(p)],
            m.triangles,
            m.faces,
            seams: m.seams,
            allSeams: m.allSeams,
            smoothFaces: m.smoothFaces,
          );
  }

  TriMesh? _mesh(SheetMetalPart? part) {
    final fine = 0.02 * unitsPerMm(units);
    if (part != null) return part.mesh(tolerance: 2.5 * fine);
    if (solids case final all?) {
      return TriMesh.joined([
        for (final s in shown(all, rolled))
          if (!s.isOut) meshFeature(s, tolerance: fine),
      ]);
    }
    return null;
  }

  /// The threads on it, where they are in the block.
  List<PartThread> get threads => _threads(sheetMetal);

  List<PartThread> _threads(SheetMetalPart? part) => [
    for (final t in part?.threads ?? const <PartThread>[]) t.moved(frame),
    for (final s in shown(solids ?? const [], rolled))
      for (final t in s.threads) t.moved(frame),
  ];

  /// The solids that [mesh] is of, for views of it to have exact outlines.
  /// Null for sheet metal. They lie as on the part's own page, whatever the
  /// [frame].
  RoundSides? get rounds {
    final own = solids;
    if (own == null) return null;
    final all = [
      for (final s in shown(own, rolled))
        if (!s.isOut) s.build(),
    ];
    final fine = 0.02 * unitsPerMm(units);
    return RoundSides(
      all,
      tolerance: all.map((s) => _finenessOf(s, fine)).fold(0, math.max),
    );
  }

  /// A block of this part, as faces that draw only the part's real edges.
  /// Null when it isn't a part itself.
  CadBlock? block(
    String name, {
    CadEntityProps props = const CadEntityProps(),
    CadVec3 basePoint = CadVec3.zero,
  }) {
    final part = sheetMetal, m = _placed(part);
    return m == null
        ? null
        : CadBlock(
            name,
            basePoint: basePoint,
            entities: [
              ...meshFaces(m, props),
              for (final line in _threads(part).expand((t) => t.lines))
                CadPolyline(
                  props,
                  is3d: true,
                  vertices: [
                    for (final p in line) CadPolylineVertex(p.x, p.y, z: p.z),
                  ],
                ),
            ],
            source: encode(),
          );
  }
}

/// [s] as triangles, fine enough for its size, so that a large one doesn't
/// take forever.
TriMesh meshFeature(SolidFeature s, {required double tolerance}) {
  final solid = s.build();
  return meshSolid(solid, tolerance: _finenessOf(solid, tolerance));
}

double _finenessOf(Solid s, double tolerance) =>
    math.max(tolerance, s.bounds.diagonal / 5000);

/// The triangles of [m] as faces, showing only its edges worth drawing.
/// [colorOf] gives the colour of a face of it, instead of that in [props].
List<CadFace> meshFaces(
  TriMesh m,
  CadEntityProps props, {
  CadColor Function(int face)? colorOf,
}) {
  final shown = m.creases().toSet();
  final painted = <int, CadEntityProps>{};
  int hidden(int a, int b) => shown.contains(a < b ? (a, b) : (b, a)) ? 0 : 1;
  return [
    for (var i = 0; i < m.triangles.length; i += 3)
      () {
        final [a, b, c] = m.triangles.sublist(i, i + 3);
        return CadFace(
          colorOf == null
              ? props
              : painted[m.faces[i ~/ 3]] ??= props.copyWith(
                  color: colorOf(m.faces[i ~/ 3]),
                ),
          corners: [m.points[a], m.points[b], m.points[c], m.points[c]],
          // The third edge has no length.
          hiddenEdges: hidden(a, b) | hidden(b, c) << 1 | 4 | hidden(c, a) << 3,
        );
      }(),
  ];
}

/// The blocks of [d] that have a source this version knows, also those in
/// files it references.
Iterable<(CadBlock, PartSource)> partsOf(CadDrawing d) sync* {
  for (final b in d.blocks.values) {
    if (PartSource.decode(b.source) case final s?) yield (b, s);
  }
}

/// What building a source again gives: its new block, and entities
/// elsewhere (dimensions on a view, say) to replace, by the list they are
/// in.
class PartRebuild {
  const PartRebuild(this.block, {this.replace = const {}});

  final CadBlock block;
  final Map<List<CadEntity>, Map<CadEntity, CadEntity>> replace;
}

/// Builds [old] again after something it uses changed. [sourceOf] and
/// [blockOf] give the newest source and block with an id. Null leaves it.
typedef PartBuilder = PartRebuild? Function(
  CadBlock old,
  PartSource source,
  PartSource? Function(String id) sourceOf,
  CadBlock? Function(String id) blockOf,
);

/// Everything in [d] to replace so that the part with the id of [changed]
/// becomes that: its own blocks, and with [builders], by
/// [PartSource.kind], whatever is made from it, and from that in turn.
/// What belongs to a file that [d] references stays as it is.
/// Throws what [PartSource.mesh] and the builders do.
({
  List<CadBlock> blocks,
  Map<List<CadEntity>, Map<CadEntity, CadEntity>> replace,
})
changePart(
  CadDrawing d,
  PartSource changed, {
  Map<String, PartBuilder> builders = const {},
}) {
  final parts = [...partsOf(d)];
  final sources = {for (final (_, s) in parts) s.id: s, changed.id: changed};
  final newest = {for (final (b, s) in parts) s.id: b};
  final blocks = <CadBlock>[];
  final replace = Map<List<CadEntity>, Map<CadEntity, CadEntity>>.identity();

  void put(PartSource s, PartRebuild made) {
    blocks.add(made.block);
    newest[s.id] = made.block;
    for (final MapEntry(key: list, value: swaps) in made.replace.entries) {
      (replace[list] ??= Map.identity()).addAll(swaps);
    }
  }

  PartRebuild? build(CadBlock old, PartSource s) =>
      builders[s.kind]?.call(old, s, (id) => sources[id], (id) => newest[id]);

  for (final (old, s) in parts) {
    if (s.id != changed.id || old.fromXref) continue;
    final props = old.entities.firstOrNull?.props ?? const CadEntityProps();
    final own = changed.block(old.name, props: props, basePoint: old.basePoint);
    if (own != null) {
      put(changed, PartRebuild(own));
    } else if (build(old, changed) case final made?) {
      put(changed, made);
    }
  }

  // Each after everything it uses. One that uses itself is left alone.
  final touched = {changed.id};
  final waiting = [
    for (final p in parts)
      if (p.$2.id != changed.id && !p.$1.fromXref) p,
  ];
  bool reaches(PartSource s, Set<String> seen) => s.uses.any(
    (id) =>
        touched.contains(id) ||
        seen.add(id) && sources[id] != null && reaches(sources[id]!, seen),
  );
  waiting.removeWhere((p) => !reaches(p.$2, {}));
  while (waiting.isNotEmpty) {
    final pending = {for (final (_, s) in waiting) s.id};
    final ready = [
      for (final p in waiting)
        if (!p.$2.uses.any(pending.contains)) p,
    ];
    if (ready.isEmpty) break;
    for (final (old, s) in ready) {
      if (build(old, s) case final made?) put(s, made);
    }
    waiting.removeWhere(ready.contains);
  }
  return (blocks: blocks, replace: replace);
}
