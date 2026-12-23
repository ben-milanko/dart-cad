import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';

import 'named_sizes.dart';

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

typedef _State = (List<SolidFeature>, (int, int)?, Parameters);

/// A set of solids being edited, with its own undo.
class SolidModel extends ChangeNotifier with NamedSizes {
  SolidModel({this.units = CadUnits.millimeters});

  /// The solids a drawing keeps as [source]. Throws a [FormatException] or
  /// a [SolidException].
  factory SolidModel.from(PartSource source) {
    final m = SolidModel(units: source.units)
      .._source = source
      .._parameters = source.parameters
      .._set(source.solids!, source.rolled);
    return m;
  }

  PartSource? _source;

  /// The solids as a drawing keeps them, always with the same id.
  PartSource get source {
    final now = PartSource.solids(
      _solids,
      rolled: _rolled,
      id: _source?.id,
      units: units,
      parameters: _parameters,
    );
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
    m._set([
      for (final s in json['solids']! as List) SolidFeature.fromJson(s),
    ], null);
    m._parameters = Parameters.fromJson(json['parameters']);
    m._saved = true;
    return m;
  }

  Uint8List encode() => utf8.encode(
    jsonEncode({
      'version': 1,
      'units': units.name,
      'solids': [for (final s in _solids) s.toJson()],
      if (!_parameters.isEmpty) 'parameters': _parameters.toJson(),
    }),
  );

  final CadUnits units;

  Parameters _parameters = Parameters.none;
  @override
  Parameters get parameters => _parameters;

  List<SolidFeature> _solids = const [];
  List<SolidFeature> get solids => _solids;

  List<SolidFeature> _shown = const [];

  /// [solids] as the view shows them: one may be [rolled] back.
  List<SolidFeature> get shown => _shown;

  (int, int)? _rolled;

  /// The solid that is rolled back, and to how many steps of its history.
  /// What is added to it comes after those.
  (int, int)? get rolled => _rolled;

  /// Shows solid number [solid] as it was after [count] steps of its
  /// [SolidHistory.history], or whole again when null.
  void rollBack(int solid, int? count) {
    final all = count == null || count >= _solids[solid].history.length;
    _error = null;
    try {
      _set(_solids, all ? null : (solid, math.max(count, 1)));
    } on SolidException catch (e) {
      _error = e.message;
    }
    notifyListeners();
  }

  /// Goes over to [solids]. Throws a [SolidException], and changes nothing,
  /// when one can't be made.
  void _set(List<SolidFeature> solids, (int, int)? rolled) {
    final shown = PartSource.shown(solids, rolled);
    solids.forEach(meshOf);
    shown.forEach(meshOf);
    _solids = solids;
    _shown = shown;
    _rolled = rolled;
  }

  final _meshes = Expando<TriMesh>();

  /// Its triangles, none when all of it is left out.
  TriMesh meshOf(SolidFeature f) => _meshes[f] ??= () {
    if (f.isOut) return TriMesh.joined(const []);
    return meshFeature(f, tolerance: 0.02 * unitsPerMm(units));
  }();

  /// The edges of the selected solid that can be rounded or cut off: not
  /// those within a round face. None for part of another solid, as the view
  /// shows only the whole.
  List<SolidEdge> get edges {
    final on = _selected;
    if (on == null || on.length != 1 || _pending != null) return const [];
    if (_shown[on.single].isOut) return const [];
    final solid = _shown[on.single].build();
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
  /// so, by 2 mm to start with. Or puts threads on from there, of the metric
  /// size that fits best.
  void blend(SolidKind kind, Set<int> picked) {
    final path = _selected, all = edges;
    if (path == null || picked.isEmpty) return;
    _grow(path.single, (part) {
      final solid = part.build();
      if (kind == SolidKind.thread) {
        final mm = unitsPerMm(units);
        final f = SolidFeature(
          kind: kind,
          sizes: const {},
          parts: [part],
          edges: [for (final i in picked) EdgeMark.of(solid, all[i])],
        );
        final fits = f.threadSizes(mm);
        if (fits.isEmpty) {
          throw const SolidException(
            'No metric thread fits a hole or a bar of this diameter.',
          );
        }
        return f.withThreadSize(fits.first, mm);
      }
      return SolidFeature(
        kind: kind,
        sizes: {for (final s in kind.sizes) s: 2 * unitsPerMm(units)},
        parts: [part],
        edges: [for (final i in picked) EdgeMark.of(solid, all[i])],
      );
    });
  }

  /// Adds the steps that [change] adds to solid number [solid], as shown,
  /// where it is rolled back to or at its end, and selects the last. False
  /// when they can't be made, see [error].
  bool _grow(
    int solid,
    SolidFeature Function(SolidFeature) change, {
    Parameters? parameters,
  }) {
    final path = [solid];
    final count = _countOf(solid);
    var rolled = _rolled;
    return _change(
      () {
        final names = parameters ?? _parameters;
        final all = _calculated(names);
        final shown = identical(all, _solids)
            ? _shown[solid]
            : PartSource.shown([
                for (final s in all) s.fitted(),
              ], _rolled)[solid];
        final start = change(shown);
        final added = start.history.length - shown.history.length;
        final next = count == null ? start : all[solid].continued(count, start);
        final at = (count ?? next.history.length - added) + added;
        if (count != null) rolled = (solid, at);
        path.addAll(next.history[at - 1].path);
        return _replace(all, [solid], (_) => [next]);
      },
      path,
      edited: path,
      rolled: () => rolled,
      parameters: parameters,
    );
  }

  int? _countOf(int solid) => _rolled?.$1 == solid ? _rolled!.$2 : null;

  /// All that is [shown], one after another.
  TriMesh get mesh => TriMesh.joined(_shown.map(meshOf));

  /// Which of [solids] face [face] of [mesh] is on.
  int solidAt(int face) {
    var next = 0;
    return _shown.indexWhere((s) => face < (next += meshOf(s).faceCount));
  }

  @override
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

  final _undo = <_State>[], _redo = <_State>[];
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

  /// Goes over to what [make] gives, or keeps what there is and sets [error]
  /// when it can't be made. [make] may throw a [SolidException] too. What is
  /// sketched on faces goes along with them.
  ///
  /// Parts that no longer fit are left out, which their
  /// [SolidFeature.problem] says. Only when that is the one at [edited] is
  /// the change refused.
  ///
  /// One solid stays rolled back as [rolled] says, or as it was while no
  /// solid gets more or fewer steps. With [parameters], those take the place
  /// of the named sizes there are; [make] has to calculate with them.
  bool _change(
    List<SolidFeature> Function() make,
    List<int>? select, {
    List<int>? edited,
    (int, int)? Function()? rolled,
    Parameters? parameters,
  }) {
    _pending = null;
    final last = (_solids, _rolled, _parameters);
    try {
      final next = [for (final s in make()) s.fitted()];
      if (edited != null) {
        if (_problemAt(next, edited) case final why?) {
          throw SolidException(why);
        }
      }
      final same =
          next.length == _solids.length &&
          next.indexed.every(
            (e) => e.$2.history.length == _solids[e.$1].history.length,
          );
      _set(next, rolled == null ? (same ? _rolled : null) : rolled());
      _parameters = parameters ?? _parameters;
      _undo.add(last);
      _redo.clear();
      _selected = select;
      _error = null;
      _saved = false;
    } on SolidException catch (e) {
      _error = e.message;
    } on FormulaException catch (e) {
      _error = e.message;
    }
    notifyListeners();
    return _error == null;
  }

  /// Why what is at [path] doesn't fit, or a part it belongs to because of
  /// it, unless that was so before.
  String? _problemAt(List<SolidFeature> solids, List<int> path) {
    var list = solids;
    SolidFeature? before;
    List<SolidFeature>? old = _solids;
    for (final (depth, i) in path.indexed) {
      final s = list[i];
      before = old != null && i < old.length ? old[i] : null;
      old = before?.parts;
      // A blend that fails because of what it is on is one of the others.
      if (depth == path.length - 1 || !s.kind.isBlend) {
        if (s.problem != null && before?.problem == null) return s.problem;
      }
      list = s.parts;
    }
    // With a blend of its own, the reason is with the solid under that.
    while (list.length == 1) {
      final s = list.single;
      before = before != null && before.parts.length == 1
          ? before.parts.single
          : null;
      if (s.problem != null && before?.problem == null) return s.problem;
      list = s.parts;
    }
    return null;
  }

  @override
  void refuse(String why) {
    _error = why;
    notifyListeners();
  }

  /// All solids calculated again from [next].
  List<SolidFeature> _calculated(Parameters next) {
    if (identical(next, _parameters)) return _solids;
    next.checkFor(_solids.expand((s) => s.allFormulas), before: _parameters);
    return [for (final s in _solids) s.recalculated(next)];
  }

  @override
  bool applyParameters(Parameters next) =>
      _change(() => _calculated(next), _selected, parameters: next);

  @override
  bool renameParameter(String from, String to) {
    final Parameters next;
    try {
      next = _parameters.rename(from, to);
    } on FormulaException catch (e) {
      refuse(e.message);
      return false;
    }
    return _change(
      () => [
        for (final s in _solids)
          s.withFormulas((f) => Formula.rename(f, from, to)),
      ],
      _selected,
      parameters: next,
    );
  }

  /// Calculates one of the [SolidFeature.numbers] of the selected solid from
  /// what was typed. A new name can come with it, as in
  /// `height = width / 2`.
  bool setFormula(String number, String typed) {
    final path = _selected;
    if (path == null) return false;
    final String formula;
    final Parameters names;
    try {
      (formula, names) = _parameters.typed(typed);
    } on FormulaException catch (e) {
      refuse(e.message);
      return false;
    }
    return _change(
      () => _replace(
        _calculated(names),
        path,
        (s) => [s.withFormula(number, formula, names)],
      ),
      path,
      edited: path,
      parameters: names,
    );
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
                SolidSize.diameter => 6 * mm,
                SolidSize.pitch => 1 * mm,
                SolidSize.topRadius || SolidSize.taper => 0,
                SolidSize.tube ||
                SolidSize.distance ||
                SolidSize.secondDistance => 5 * mm,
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
  bool addSketch(Sketch drawn, {Parameters? parameters}) {
    _addAll(
      parameters: parameters,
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
  bool applySketch(List<int> path, Sketch drawn, {Parameters? parameters}) =>
      _change(
        () => _replace(
          _calculated(parameters ?? _parameters),
          path,
          (s) => [s.withSketch(drawn)],
        ),
        path,
        edited: path,
        parameters: parameters,
      );

  /// Adds what [drawn] on face [face] of solid number [solid] makes, 10 mm
  /// up, or with [cut] takes it away, right through, and selects it. False
  /// when that can't be done, see [error].
  bool addOnFace(
    int solid,
    int face,
    Frame3 frame,
    Sketch drawn, {
    required bool cut,
    Parameters? parameters,
  }) => _grow(
    solid,
    (s) => s.withSketchOn(
      face,
      // New sizes may have moved the face.
      identical(s, _shown[solid]) ? frame : s.sketchOn(face)!.frame,
      drawn,
      height: 10 * unitsPerMm(units),
      cut: cut,
      through: cut,
    ),
    parameters: parameters,
  );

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
      final m? when !m.lost && !at([...path]..last = m.part).isOut => groundOf(
        at([...path]..last = m.part),
        m.index,
        s.frame,
      ),
      _ => const [],
    };
  }

  void _addAll(List<SolidFeature> Function() make, {Parameters? parameters}) {
    final last = [0];
    _change(parameters: parameters, () {
      final added = make();
      final solids = _calculated(parameters ?? _parameters);
      last.first = solids.length + added.length - 1;
      // Clear of what is there already, keeping their places to each other.
      final there = TriMesh.joined(solids.map(meshOf));
      if (there.points.isEmpty) return [...solids, ...added];
      final used = there.bounds.$2.x;
      final left = added
          .map((f) => meshOf(f).bounds.$1.x)
          .reduce((a, b) => math.min(a, b));
      final by = CadVec3(used - left + 10 * unitsPerMm(units), 0);
      return [
        ...solids,
        for (final f in added) f.copyWith(position: f.position + by),
      ];
    }, last);
  }

  /// Applies [change] to the selected solid.
  void update(SolidFeature Function(SolidFeature) change) {
    final path = _selected;
    if (path == null) return;
    _change(
      () => _replace(_solids, path, (s) => [change(s)]),
      path,
      edited: path,
    );
  }

  /// Names what is at [path]. For a step of a solid's history, that is its
  /// [SolidStep.owner].
  void rename(List<int> path, String name) => _change(
    () => _replace(_solids, path, (s) => [s.copyWith(name: name.trim())]),
    _selected,
  );

  /// Leaves out what is at [path] with all that is sketched on it, or puts it
  /// back. For a step of a solid's history, that is its [SolidStep.owner].
  void suppress(List<int> path, bool suppressed) => _change(
    () => _replace(_solids, path, (s) => [s.copyWith(suppressed: suppressed)]),
    _selected,
  );

  /// Moves step [from] in the history of solid number [solid] to place [to],
  /// or as near to it as it can go, and selects it.
  void moveStep(int solid, int from, int to) {
    final path = [solid];
    _change(() {
      final (first, last) = _solids[solid].stepRange(from);
      final next = _solids[solid].withStepMoved(from, to);
      path.addAll(next.history[to.clamp(first, last)].path);
      return _replace(_solids, [solid], (_) => [next]);
    }, path);
  }

  /// Takes step [index] out of the history of solid number [solid].
  void removeStep(int solid, int index) {
    final at = _rolled;
    _change(
      () => _replace(_solids, [solid], (s) => [s.withoutStep(index)]),
      [solid],
      rolled: () => at != null && at.$1 == solid && index < at.$2
          ? (solid, math.max(1, at.$2 - 1))
          : at,
    );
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
    final at = other < on ? on - 1 : on;
    _change(
      () => [
        for (final (i, s) in _solids.indexed)
          if (i == on) whole else if (i != other) s,
      ],
      [at],
      edited: [at, whole.parts.length - 1],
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

  /// Differs after each change of what a drawing keeps.
  Object get version => (_solids, _rolled, _parameters);

  /// Shows the solids as a drawing has them after an edit there, such as
  /// undoing one of these. The drawing is what remembers those. [error] is
  /// why it had to go back. Throws like [SolidModel.from].
  void adopt(PartSource source, {String? error}) {
    _set(source.solids!, source.rolled);
    _source = source;
    _parameters = source.parameters;
    _undo.clear();
    _redo.clear();
    if (_selected case final path? when !_exists(path)) _selected = null;
    _pending = null;
    _error = error;
    _saved = true;
    notifyListeners();
  }

  bool _exists(List<int> path) {
    var list = _solids;
    for (final i in path) {
      if (i >= list.length) return false;
      list = list[i].parts;
    }
    return true;
  }

  /// The solid that is shown at [p], or nearest to it, and which of its faces
  /// that is. Null when none is.
  (int, int)? faceNear(CadVec3 p) {
    (int, int)? best;
    var least = double.infinity;
    for (final (i, s) in _shown.indexed) {
      final m = meshOf(s);
      for (var t = 0; t < m.triangles.length; t += 3) {
        final away = _awayFrom(
          p,
          m.points[m.triangles[t]],
          m.points[m.triangles[t + 1]],
          m.points[m.triangles[t + 2]],
        );
        if (away < least) {
          least = away;
          best = (i, m.faces[t ~/ 3]);
        }
      }
    }
    return best;
  }

  /// Face number [face] of shown solid number [solid], three corners each.
  List<CadVec3> trianglesOf(int solid, int face) {
    final m = meshOf(_shown[solid]);
    return [
      for (var i = 0; i < m.triangles.length; i++)
        if (m.faces[i ~/ 3] == face) m.points[m.triangles[i]],
    ];
  }

  /// What the solids that the one at [path] is part of do to its place.
  Frame3 _around(List<int> path) {
    var f = Frame3.world;
    for (var n = path.length - 1; n > 0; n--) {
      f = at(path.sublist(0, n)).frame.moveFrame(f);
    }
    return f;
  }

  /// Where the solid at [path] is drawn, in the whole.
  Frame3 frameAt(List<int> path) => _around(path).moveFrame(at(path).frame);

  /// Around what is at [path], where that is in the whole: also of what was
  /// cut away. None when it can't be made.
  List<List<CadVec3>> linesAt(List<int> path) {
    final s = at(path);
    if (s.isOut) return const [];
    final Solid solid;
    try {
      solid = s.build();
    } on SolidException {
      return const [];
    }
    final around = _around(path);
    return [
      for (final e in solid.edges)
        if (!solid.seams.contains(e))
          [for (final p in lineOf(e)) around.movePoint(p)],
    ];
  }

  /// What [step] of solid number [solid] made, to light up in the view: what
  /// it adds or takes away, or the faces where it rounded or cut edges.
  CadHighlight highlightOf(int solid, SolidStep step) {
    final f = step.feature, path = [solid, ...step.path];
    if (f.isOut) return const CadHighlight();
    try {
      final blend = step.combined == null && f.kind.isBlend;
      final around = _around(path), mesh = meshOf(f);
      final made = blend ? _newFaces(mesh, meshOf(f.parts.single)) : null;
      final built = blend ? null : f.build();
      return CadHighlight(
        triangles: [
          for (final (i, p) in mesh.triangles.indexed)
            if (f.kind != SolidKind.thread &&
                (made?.contains(mesh.faces[i ~/ 3]) ?? true))
              around.movePoint(mesh.points[p]),
        ],
        lines: [
          if (blend && f.kind == SolidKind.thread)
            for (final line in f.threads.expand((t) => t.lines))
              [for (final p in line) around.movePoint(p)],
          if (built != null)
            for (final e in built.edges)
              if (!built.seams.contains(e))
                [for (final p in lineOf(e)) around.movePoint(p)],
        ],
      );
    } on SolidException {
      return const CadHighlight();
    }
  }

  /// The faces of [mesh] that aren't in [before], or part of one there.
  Set<int> _newFaces(TriMesh mesh, TriMesh before) {
    final faces = <int, List<int>>{};
    for (var i = 0; i < mesh.triangleCount; i++) {
      (faces[mesh.faces[i]] ??= []).add(i);
    }
    // Round faces are made of flat ones, not the same in both.
    final near = 0.05 * unitsPerMm(units);
    CadVec3 at(TriMesh m, int i) => m.points[m.triangles[i]];
    bool isNew(int i) {
      final p =
          (at(mesh, 3 * i) + at(mesh, 3 * i + 1) + at(mesh, 3 * i + 2)) *
          (1 / 3);
      for (var j = 0; j < 3 * before.triangleCount; j += 3) {
        final (a, b, c) = (at(before, j), at(before, j + 1), at(before, j + 2));
        if (_awayFrom(p, a, b, c) < near) return false;
      }
      return true;
    }

    // Next to what was there a rounding is all but on it, so one place says
    // little; a few spread over the face are enough.
    return {
      for (final MapEntry(key: face, value: all) in faces.entries)
        if ([
          for (var n = 0; n < math.min(8, all.length); n++)
            all[n * all.length ~/ math.min(8, all.length)],
        ].any(isNew))
          face,
    };
  }

  /// How far [p] is from the triangle [a], [b], [c].
  static double _awayFrom(CadVec3 p, CadVec3 a, CadVec3 b, CadVec3 c) {
    final n = (b - a).cross(c - a);
    if (n.length > 0 &&
        [
          (a, b),
          (b, c),
          (c, a),
        ].every((e) => (e.$2 - e.$1).cross(p - e.$1).dot(n) >= 0)) {
      return (p - a).dot(n).abs() / n.length;
    }
    double toLine(CadVec3 a, CadVec3 b) {
      final d = b - a, l = d.dot(d);
      final t = l == 0 ? 0.0 : ((p - a).dot(d) / l).clamp(0.0, 1.0);
      return (a + d * t - p).length;
    }

    return math.min(toLine(a, b), math.min(toLine(b, c), toLine(c, a)));
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void _step(List<_State> from, List<_State> to) {
    if (from.isEmpty) return;
    to.add((_solids, _rolled, _parameters));
    final (solids, rolled, parameters) = from.removeLast();
    _set(solids, rolled);
    _parameters = parameters;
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
      for (final (i, s) in _solids.indexed)
        if (!s.isOut) (name: nameOf(i), solid: s.build()),
    ], scale: 1 / unitsPerMm(units)),
  );

  /// The solids as triangles for a 3D printer, in mm.
  Uint8List encodeStlFile() => encodeStl(
    TriMesh.joined(_solids.map(meshOf)),
    scale: 1 / unitsPerMm(units),
  );
}
