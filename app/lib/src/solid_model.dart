import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';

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

  /// The solids a drawing keeps as [source]. Throws a [FormatException] or
  /// a [SolidException].
  factory SolidModel.from(PartSource source) {
    final m = SolidModel(units: source.units)
      .._source = source
      .._solids = source.solids!;
    m._solids.forEach(m.meshOf);
    return m;
  }

  PartSource? _source;

  /// The solids as a drawing keeps them, always with the same id.
  PartSource get source {
    final now = PartSource.solids(_solids, id: _source?.id, units: units);
    return _source = _source?.copyWith(data: now.data) ?? now;
  }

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

  final _meshes = Expando<TriMesh>();

  TriMesh meshOf(SolidFeature f) => _meshes[f] ??= () {
    return meshFeature(f, tolerance: 0.02 * unitsPerMm(units));
  }();

  /// The edges of the selected solid that can be rounded or cut off: not
  /// those within a round face. None for part of another solid, as the view
  /// shows only the whole.
  List<SolidEdge> get edges {
    final on = _selected;
    if (on == null || on.length != 1 || _pending != null) return const [];
    final solid = _solids[on.single].build();
    return [
      for (final e in solid.edges)
        if (!solid.seams.contains(e)) e,
    ];
  }

  /// [e] as a row of points to draw.
  List<CadVec3> lineOf(SolidEdge e) => [
    e.at(0),
    for (final t in edgeStops(e, tolerance: 0.02 * unitsPerMm(units)))
      e.curve.at(t),
    e.at(1),
  ];

  /// Rounds the [edges] numbered [picked], or cuts them off when [kind] says
  /// so, by 2 mm to start with.
  void blend(SolidKind kind, Set<int> picked) {
    final path = _selected, all = edges;
    if (path == null || picked.isEmpty) return;
    final part = _solids[path.single];
    final solid = part.build();
    _change(
      () => _replace(
        _solids,
        path,
        (_) => [
          SolidFeature(
            kind: kind,
            sizes: {for (final s in kind.sizes) s: 2 * unitsPerMm(units)},
            parts: [part],
            edges: [for (final i in picked) EdgeMark.of(solid, all[i])],
          ),
        ],
      ),
      path,
    );
  }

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

  List<int>? _selected;

  /// Path of the solid being edited: its index in [solids], then for part
  /// of a combination its index in that, and so on.
  List<int>? get selected => _selected;
  set selected(List<int>? path) {
    _selected = path;
    _pending = null;
    _error = null;
    notifyListeners();
  }

  SolidKind? _pending;

  /// The combination waiting for a second solid, see [combineWith].
  SolidKind? get pending => _pending;

  /// Starts combining the selected solid.
  set pending(SolidKind? kind) {
    _pending = _selected?.length == 1 && _solids.length > 1 ? kind : null;
    _error = null;
    notifyListeners();
  }

  /// Every solid with its path, combinations before their parts.
  List<(List<int>, SolidFeature)> get rows {
    final out = <(List<int>, SolidFeature)>[];
    void visit(List<SolidFeature> list, List<int> path) {
      for (final (i, s) in list.indexed) {
        final p = [...path, i];
        out.add((p, s));
        visit(s.parts, p);
      }
    }

    visit(_solids, const []);
    return out;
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
  /// be made. [make] may throw a [SolidException] too. What is sketched on
  /// faces goes along with them.
  void _change(List<SolidFeature> Function() make, List<int>? select) {
    _pending = null;
    try {
      final next = [for (final s in make()) s.followFaces()];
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
    _addAll(
      () => [
        SolidFeature(
          kind: kind,
          sizes: {
            for (final s in kind.sizes)
              s: switch (s) {
                SolidSize.length => 60 * mm,
                SolidSize.width || SolidSize.height => 40 * mm,
                SolidSize.radius => 20 * mm,
                SolidSize.topRadius || SolidSize.taper => 0,
                SolidSize.tube || SolidSize.distance => 5 * mm,
                SolidSize.angle => 2 * math.pi,
              },
          },
        ),
      ],
    );
  }

  /// Adds the outlines of [sketch] moved up 10 mm.
  void extrude(SolidSketch sketch) => _addAll(
    () => [
      for (final o in sketch.outlines)
        SolidFeature(
          kind: SolidKind.extrusion,
          sizes: {SolidSize.height: 10 * unitsPerMm(units), SolidSize.taper: 0},
          outline: o.outline,
          holes: o.holes,
        ),
    ],
  );

  /// Adds the outlines of [sketch] turned about its axis.
  void revolve(SolidSketch sketch) => _addAll(
    () => [
      for (final o in sketch.outlines)
        SolidFeature(
          kind: SolidKind.revolution,
          sizes: const {SolidSize.angle: 2 * math.pi},
          outline: o.outline,
          holes: o.holes,
          axis: sketch.axis,
        ),
    ],
  );

  /// Adds the outlines of [drawn] moved up 10 mm. False when that can't be
  /// done, see [error].
  bool addSketch(Sketch drawn) {
    _addAll(
      () => [
        SolidFeature(
          kind: SolidKind.extrusion,
          sizes: {SolidSize.height: 10 * unitsPerMm(units), SolidSize.taper: 0},
        ).withSketch(drawn),
      ],
    );
    return _error == null;
  }

  /// Makes the solid at [path] from [drawn] instead. False when that can't
  /// be done, see [error].
  bool applySketch(List<int> path, Sketch drawn) {
    _change(() => _replace(_solids, path, (s) => [s.withSketch(drawn)]), path);
    return _error == null;
  }

  /// Adds what [drawn] on face [face] of solid number [solid] makes, 10 mm
  /// up, or with [cut] takes it away, right through, and selects it. False
  /// when that can't be done, see [error].
  bool addOnFace(
    int solid,
    int face,
    Frame3 frame,
    Sketch drawn, {
    required bool cut,
  }) {
    final path = [solid, 0];
    _change(
      () => _replace(_solids, [solid], (s) {
        final whole = s.withSketchOn(
          face,
          frame,
          drawn,
          height: 10 * unitsPerMm(units),
          cut: cut,
          through: cut,
        );
        path.last = whole.parts.length - 1;
        return [whole];
      }),
      path,
    );
    return _error == null;
  }

  /// The face number [face] of [on], drawn in [frame], to sketch over.
  List<List<(double, double)>> groundOf(
    SolidFeature on,
    int face,
    Frame3 frame,
  ) => [
    for (final l in on.build().faces[face].loops)
      [
        for (final u in l)
          for (final p in u.reversed ? lineOf(u.edge).reversed : lineOf(u.edge))
            switch (frame.local(p)) {
              CadVec3(:final x, :final y) => (x, y),
            },
      ],
  ];

  /// The same for the face that the solid at [path] is sketched on.
  List<List<(double, double)>> groundUnder(List<int> path) {
    final s = at(path);
    return switch (s.face) {
      final m? when !m.lost => groundOf(
        at([...path]..last = m.part),
        m.index,
        s.frame,
      ),
      _ => const [],
    };
  }

  void _addAll(List<SolidFeature> Function() make) {
    final last = [0];
    _change(() {
      final added = make();
      last.first = _solids.length + added.length - 1;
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
    }, last);
  }

  /// Applies [change] to the selected solid.
  void update(SolidFeature Function(SolidFeature) change) {
    final path = _selected;
    if (path == null) return;
    _change(() => _replace(_solids, path, (s) => [change(s)]), path);
  }

  static List<SolidFeature> _replace(
    List<SolidFeature> list,
    List<int> path,
    List<SolidFeature> Function(SolidFeature) by,
  ) => [
    for (final (i, s) in list.indexed)
      if (i != path.first)
        s
      else if (path.length == 1)
        ...by(s)
      else
        s.copyWith(parts: _replace(s.parts, path.sublist(1), by)),
  ];

  /// Combines the selected solid with number [other], as [pending] says.
  /// Cancels when that is the same one.
  void combineWith(int other) {
    final kind = _pending, on = _selected?.single;
    if (kind == null || on == null || on == other) {
      pending = null;
      return;
    }
    final first = _solids[on];
    // Cutting several holes makes one list of them, not a nest.
    final add =
        first.kind == kind &&
        first.position == CadVec3.zero &&
        first.rotation == CadVec3.zero;
    final whole = SolidFeature(
      kind: kind,
      sizes: const {},
      parts: [
        ...add ? first.parts : [first],
        _solids[other],
      ],
    );
    _change(
      () => [
        for (final (i, s) in _solids.indexed)
          if (i == on) whole else if (i != other) s,
      ],
      [other < on ? on - 1 : on],
    );
  }

  /// Whether the selected solid can be taken apart: not where only one can
  /// take its place.
  bool get canSeparate {
    final path = _selected;
    if (path == null) return false;
    final s = at(path);
    return s.kind.hasParts &&
        (s.kind.isBlend ||
            path.length == 1 ||
            !at(path.sublist(0, path.length - 1)).kind.isBlend);
  }

  SolidFeature at(List<int> path) =>
      path.skip(1).fold(_solids[path.first], (s, i) => s.parts[i]);

  /// Takes the selected combination apart again, or gives a solid its edges
  /// back.
  void separate() {
    final path = _selected;
    if (path == null || !canSeparate) return;
    _change(() => _replace(_solids, path, (s) => s.separate()), null);
  }

  /// Deletes the selected solid. A combination with one part left becomes
  /// that part, and what rounds or cuts its edges goes with it.
  void deleteSelected() {
    var path = _selected;
    if (path == null) return;
    while (path!.length > 1 &&
        at(path.sublist(0, path.length - 1)).kind.isBlend) {
      path = path.sublist(0, path.length - 1);
    }
    final gone = path;
    _change(() {
      if (gone.length == 1) return _replace(_solids, gone, (_) => const []);
      return _replace(_solids, gone.sublist(0, gone.length - 1), (whole) {
        final left = whole.withoutPart(gone.last);
        return left.parts.length > 1 ? [left] : left.separate();
      });
    }, null);
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void _step(List<List<SolidFeature>> from, List<List<SolidFeature>> to) {
    if (from.isEmpty) return;
    to.add(_solids);
    _solids = from.removeLast();
    // It may not exist in that state, or be another one.
    _selected = null;
    _pending = null;
    _error = null;
    _saved = false;
    notifyListeners();
  }

  /// The solids with exact faces for another CAD program, in mm.
  Uint8List encodeStepFile(String Function(int index) nameOf) => utf8.encode(
    encodeStep([
      for (final (i, s) in _solids.indexed) (name: nameOf(i), solid: s.build()),
    ], scale: 1 / unitsPerMm(units)),
  );

  /// The solids as triangles for a 3D printer, in mm.
  Uint8List encodeStlFile() => encodeStl(mesh, scale: 1 / unitsPerMm(units));
}
