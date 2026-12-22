import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';

import 'outlines.dart';

/// Outlines from a drawing to make solids from, and the line to turn them
/// about, moved so that their lower left corner is at zero.
class SolidSketch {
  SolidSketch._(this.outlines, this.axis);

  /// Null when [entities] hold no closed outline.
  static SolidSketch? from(Iterable<CadEntity> entities) {
    final (:outlines, :lines) = findOutlines(entities);
    if (outlines.isEmpty) return null;
    final origin = lowerLeft([for (final o in outlines) o.outline]);
    CadVec3 moved(CadVec3 p) => CadVec3(p.x - origin.x, p.y - origin.y);
    final line = lines.firstOrNull;
    return SolidSketch._(
      [
        for (final o in outlines)
          (
            outline: movedLoop(o.outline, origin),
            holes: [for (final h in o.holes) movedLoop(h, origin)],
          ),
      ],
      line == null
          // Their left side.
          ? (CadVec3.zero, const CadVec3(0, 1))
          : (moved(line.start), moved(line.end)),
    );
  }

  final List<Outline> outlines;
  final (CadVec3, CadVec3) axis;
}

/// A set of solids being edited, with its own undo.
class SolidModel extends ChangeNotifier {
  SolidModel({this.units = CadUnits.millimeters});

  /// Reads a file of solids. Throws a [FormatException] or a
  /// [SolidException].
  factory SolidModel.decode(Uint8List bytes) {
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, Object?> ||
        json['version'] != 1 ||
        json['solids'] is! List) {
      throw const FormatException('Not a file of solids this app knows');
    }
    final m = SolidModel(
      units: CadUnits.values.asNameMap()[json['units']] ?? CadUnits.millimeters,
    );
    m._solids = [
      for (final s in json['solids']! as List) SolidFeature.fromJson(s),
    ];
    m._solids.forEach(m.meshOf);
    m._saved = true;
    return m;
  }

  Uint8List encode() => utf8.encode(
    jsonEncode({
      'version': 1,
      'units': units.name,
      'solids': [for (final s in _solids) s.toJson()],
    }),
  );

  final CadUnits units;

  List<SolidFeature> _solids = const [];
  List<SolidFeature> get solids => _solids;

  final _built = Expando<Solid>();
  final _meshes = Expando<TriMesh>();

  Solid solidOf(SolidFeature f) => _built[f] ??= f.build();

  TriMesh meshOf(SolidFeature f) => _meshes[f] ??= () {
    final solid = solidOf(f);
    // Fine enough for its size, so that large solids don't take forever.
    return meshSolid(
      solid,
      tolerance: math.max(
        0.02 * unitsPerMm(units),
        solid.bounds.diagonal / 5000,
      ),
    );
  }();

  /// All the solids, one after another.
  TriMesh get mesh => TriMesh.joined(_solids.map(meshOf));

  /// Which of [solids] face [face] of [mesh] is on.
  int solidAt(int face) {
    var next = 0;
    return _solids.indexWhere((s) => face < (next += meshOf(s).faceCount));
  }

  /// Why the latest change was refused, in English, or null.
  String? get error => _error;
  String? _error;

  int? _selected;

  /// Index of the solid being edited.
  int? get selected => _selected;
  set selected(int? i) {
    _selected = i;
    _error = null;
    notifyListeners();
  }

  final _undo = <List<SolidFeature>>[];
  final _redo = <List<SolidFeature>>[];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Whether closing would lose anything.
  bool get dirty => !_saved && (_undo.isNotEmpty || _redo.isNotEmpty);
  bool _saved = false;

  void markSaved(List<SolidFeature> solids) {
    if (!identical(solids, _solids)) return;
    _saved = true;
    notifyListeners();
  }

  /// Shows [solids], or keeps what there is and sets [error] when one can't
  /// be made. [make] may throw a [SolidException] too.
  void _change(List<SolidFeature> Function() make, int? select) {
    try {
      final next = make();
      next.forEach(meshOf);
      _undo.add(_solids);
      _redo.clear();
      _solids = next;
      _selected = select;
      _error = null;
      _saved = false;
    } on SolidException catch (e) {
      _error = e.message;
    }
    notifyListeners();
  }

  /// Adds a solid of [kind] beside the others and selects it.
  void add(SolidKind kind) {
    final mm = unitsPerMm(units);
    _addAll([
      SolidFeature(
        kind: kind,
        sizes: {
          for (final s in kind.sizes)
            s: switch (s) {
              SolidSize.length => 60 * mm,
              SolidSize.width || SolidSize.height => 40 * mm,
              SolidSize.radius => 20 * mm,
              SolidSize.topRadius => 0,
              SolidSize.tube => 5 * mm,
              SolidSize.angle => 2 * math.pi,
            },
        },
      ),
    ]);
  }

  /// Adds the outlines of [sketch] moved up 10 mm.
  void extrude(SolidSketch sketch) => _addAll([
    for (final o in sketch.outlines)
      SolidFeature(
        kind: SolidKind.extrusion,
        sizes: {SolidSize.height: 10 * unitsPerMm(units)},
        outline: o.outline,
        holes: o.holes,
      ),
  ]);

  /// Adds the outlines of [sketch] turned about its axis.
  void revolve(SolidSketch sketch) => _addAll([
    for (final o in sketch.outlines)
      SolidFeature(
        kind: SolidKind.revolution,
        sizes: const {SolidSize.angle: 2 * math.pi},
        outline: o.outline,
        holes: o.holes,
        axis: sketch.axis,
      ),
  ]);

  void _addAll(List<SolidFeature> added) => _change(() {
    if (_solids.isEmpty) return added;
    // Clear of what is there already, keeping their places to each other.
    final used = mesh.bounds.$2.x;
    final left = added
        .map((f) => meshOf(f).bounds.$1.x)
        .reduce((a, b) => math.min(a, b));
    final by = CadVec3(used - left + 10 * unitsPerMm(units), 0);
    return [
      ..._solids,
      for (final f in added) f.copyWith(position: f.position + by),
    ];
  }, _solids.length + added.length - 1);

  /// Applies [change] to the selected solid.
  void update(SolidFeature Function(SolidFeature) change) {
    final i = _selected;
    if (i == null) return;
    _change(
      () => [for (final (j, s) in _solids.indexed) j == i ? change(s) : s],
      i,
    );
  }

  void deleteSelected() {
    final i = _selected;
    if (i == null) return;
    _change(() => [..._solids]..removeAt(i), null);
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void _step(List<List<SolidFeature>> from, List<List<SolidFeature>> to) {
    if (from.isEmpty) return;
    to.add(_solids);
    _solids = from.removeLast();
    // It may not exist in that state, or be another one.
    _selected = null;
    _error = null;
    _saved = false;
    notifyListeners();
  }

  /// The solids with exact faces for another CAD program, in mm.
  Uint8List encodeStepFile(String Function(int index) nameOf) => utf8.encode(
    encodeStep([
      for (final (i, s) in _solids.indexed)
        (name: nameOf(i), solid: solidOf(s)),
    ], scale: 1 / unitsPerMm(units)),
  );

  /// The solids as triangles for a 3D printer, in mm.
  Uint8List encodeStlFile() => encodeStl(mesh, scale: 1 / unitsPerMm(units));
}
