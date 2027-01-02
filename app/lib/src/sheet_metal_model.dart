import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';

import 'named_sizes.dart';

export 'package:dart_cad_viewer/dart_cad_viewer.dart' show partOutline;

/// A sheet metal part being edited, with its own undo.
class SheetMetalModel extends ChangeNotifier with NamedSizes {
  SheetMetalModel(
    SheetMetalPart part, {
    CadUnits units = CadUnits.millimeters,
    PartSource? source,
  }) : this.of(SheetHistory.of(part), units: units, source: source);

  /// Rolled back to the first [end] steps, if given.
  SheetMetalModel.of(
    this._history, {
    int? end,
    this.units = CadUnits.millimeters,
    this._source,
  }) : _opened = _history {
    if (end != null && end < _history.steps.length) _end = end;
    _openedEnd = _end;
    _build = _history.build(count: _end, tolerance: _tolerance);
    _flat = part.flatPattern(tolerance: _tolerance);
    _step = _history.steps.first.id;
  }

  /// The part a drawing keeps as [source]. Throws a [FormatException] or a
  /// [SheetMetalException].
  factory SheetMetalModel.from(PartSource source) => SheetMetalModel.of(
    source.sheetHistory!,
    end: source.sheetEnd,
    units: source.units,
    source: source,
  );

  /// What new parts bend by, as in nanoCAD.
  static const _nanoRule = KFactorRule(0.4);

  PartSource? _source;

  /// What [_source] describes, so that just looking at a part doesn't
  /// change how the drawing has it.
  SheetHistory _opened;
  int? _openedEnd;

  /// The part as a drawing keeps it, always with the same id.
  PartSource get source {
    final old = _source;
    if (old != null && identical(_opened, _history) && _openedEnd == _end) {
      return old;
    }
    _opened = _history;
    _openedEnd = _end;
    return _source =
        old?.withHistory(_history, end: _end) ??
        PartSource.sheetHistory(_history, end: _end, units: units);
  }

  /// Starts a plate from [entities] of a drawing in [units], 2 mm thick.
  /// Null when they hold no closed outline.
  static SheetMetalModel? fromEntities(
    Iterable<CadEntity> entities,
    CadUnits units,
  ) => fromDrawing(entities, units)?.model;

  /// Remember the placement and exactly which objects make up the blank, so
  /// the drawing can swap them for the finished part in a single edit.
  static ({SheetMetalModel model, CadVec3 at, List<CadEntity> used})?
  fromDrawing(Iterable<CadEntity> entities, CadUnits units) {
    final used = <CadEntity>[];
    final found = partOutline(entities, used: used);
    if (found == null) return null;
    // The part gets its own origin: drawings can be far from theirs, where
    // STL's single precision runs out.
    final origin = lowerLeft([found.outline]);
    double height(CadEntity e) => switch (e) {
      CadPolyline(:final elevation) => elevation,
      CadCircle(:final center) || CadArc(:final center) => center.z,
      CadLine(:final start) => start.z,
      _ => 0,
    };
    final z = height(used.first);
    if (used.any(
      (e) =>
          (height(e) - z).abs() > 1e-6 ||
          e is CadLine && (e.end.z - z).abs() > 1e-6,
    )) {
      throw SheetMetalException(
        'Put the outline and holes at the same elevation first.',
      );
    }
    final model = SheetMetalModel(
      SheetMetalPart(
        outline: movedLoop(found.outline, origin),
        holes: [for (final h in found.holes) movedLoop(h, origin)],
        thickness: 2 * unitsPerMm(units),
        rule: _nanoRule,
      ),
      units: units,
    );
    return (model: model, at: CadVec3(origin.x, origin.y, z), used: used);
  }

  /// Reads a part file. Throws a [FormatException] or a
  /// [SheetMetalException].
  factory SheetMetalModel.decode(Uint8List bytes) {
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not a sheet metal part');
    }
    final units = CadUnits.values.asNameMap()[json['units']];
    return SheetMetalModel.of(
      SheetHistory.fromJson(json['part']),
      units: units ?? CadUnits.millimeters,
    ).._saved = true;
  }

  Uint8List encode() =>
      utf8.encode(jsonEncode({'units': units.name, 'part': _history.toJson()}));

  final CadUnits units;

  double get _tolerance => 0.05 * unitsPerMm(units);

  SheetHistory _history;

  /// How the part is made: its features in order.
  SheetHistory get history => _history;

  late SheetBuild _build;

  /// Why features were left out, by [SheetStep.id].
  Map<int, String> get problems => _build.errors;

  /// The part as far as it is shown.
  SheetMetalPart get part => _build.part;

  int? _end;

  /// How many steps of [history] the part is rolled back to; null for all.
  /// What is added comes after them.
  int? get end => _end;

  /// Shows the part as it was after the step [id], or whole when null.
  void rollBack(int? id) {
    final n = id == null ? null : _history.indexOf(id) + 1;
    _show(_history, n == _history.steps.length ? null : n);
    _error = null;
    notifyListeners();
  }

  late FlatPattern _flat;
  FlatPattern get flat => _flat;

  @override
  String? get error => _error;
  String? _error;

  late int _step;

  /// The feature being edited; the base when nothing else is.
  SheetStep get step => _history.step(_step);
  set step(SheetStep s) {
    _step = s.id;
    _whole = false;
    _error = null;
    notifyListeners();
  }

  bool _whole = false;

  /// Whether all steps in the group of [step] are selected.
  bool get wholeGroup => _whole;

  /// Selects [s] with all steps in its group.
  void selectGroup(SheetStep s) {
    step = s;
    _whole = true;
    notifyListeners();
  }

  /// The step that made the piece at [path].
  SheetStep stepAt(List<int> path) => _history.step(_build.pieceAt(path));

  /// The step that made what is at [p], in the part's own coordinates, or
  /// null when that is nothing, and while the part isn't fully folded.
  SheetStep? stepNear(CadVec3 p) {
    if (_fold != 1) return null;
    final id = _build.stepAt(p, reach: 2 * _tolerance);
    return id == null ? null : _history.step(id);
  }

  /// Whether [s] is in the part, not left out or rolled back.
  bool contains(SheetStep s) =>
      _build.places.containsKey(s.id) || _build.unfolds.contains(s.id);

  /// The number that tells [s] from the others of its sort, from 1.
  int numberOf(SheetStep s) {
    final sort = _sort(s.shape);
    return _history.steps
            .takeWhile((t) => t.id != s.id)
            .where((t) => _sort(t.shape) == sort)
            .length +
        1;
  }

  static Object _sort(SheetShape shape) => switch (shape) {
    FormShape(:final form) => form.runtimeType,
    OtherShape(:final type) => type,
    _ => shape.runtimeType,
  };

  /// Lines around the selected feature in the view; none for the base.
  List<List<CadVec3>> outlineOfStep() => step.on == null
      ? const []
      : [
          for (final s in _whole ? _history.run(_step) : [step])
            ..._build.outline(s, fold: _fold, tolerance: _tolerance),
        ];

  /// What [steps] made, to light up in the view: the faces of the sheet that
  /// are theirs while the part is folded, and lines around them. Of holes and
  /// cutouts, what they took away.
  CadHighlight highlightOf(Iterable<SheetStep> steps) {
    final areas = <List<CadVec3>>[], lines = <List<CadVec3>>[];
    for (final s in steps) {
      final around = _build.outline(s, fold: _fold, tolerance: _tolerance);
      lines.addAll(around);
      if (s.shape is HoleShape || s.shape is CutShape) areas.addAll(around);
    }
    final ids = {for (final s in steps) s.id};
    return CadHighlight(
      triangles: [
        if (_fold == 1)
          if (foldedFaces case (final mesh, final made))
            for (final (i, p) in mesh.triangles.indexed)
              if (ids.contains(made[mesh.faces[i ~/ 3]])) mesh.points[p],
      ],
      areas: areas,
      lines: lines,
    );
  }

  static final _foldedOf = Expando<(TriMesh, List<int?>)>();

  /// The folded part, and the step that made each of its faces, by
  /// [SheetStep.id].
  (TriMesh, List<int?>) get foldedFaces => _foldedOf[_build] ??= () {
    final mesh = this.mesh();
    final out = List<int?>.filled(mesh.faceCount, null);
    final size = List.filled(out.length, 0.0);
    final largest = List.filled(out.length, 0);
    CadVec3 corner(int i) => mesh.points[mesh.triangles[i]];
    for (var i = 0; i < mesh.triangleCount; i++) {
      final a = corner(3 * i), f = mesh.faces[i];
      final area = (corner(3 * i + 1) - a).cross(corner(3 * i + 2) - a).length;
      if (area <= size[f]) continue;
      size[f] = area;
      largest[f] = i;
    }
    for (final (f, i) in largest.indexed) {
      if (size[f] == 0) continue;
      final p =
          (corner(3 * i) + corner(3 * i + 1) + corner(3 * i + 2)) * (1 / 3);
      out[f] = _build.stepAt(p, reach: 2 * _tolerance);
    }
    return (mesh, out);
  }();

  /// Path of the piece being edited, or of the one that the selected hole or
  /// form is in; empty for the base.
  List<int> get selected => _build.places[_step]?.path ?? const [];
  set selected(List<int> path) => step = stepAt(path);

  /// Holes in the selected piece, in its own coordinates: for a flange, X
  /// runs along the bend and Y away from it.
  List<Loop> get holes =>
      selected.isEmpty ? part.holes : part.flangeAt(selected).holes;

  /// Stamps and louvres in the selected piece, likewise.
  List<SheetForm> get forms =>
      selected.isEmpty ? part.forms : part.flangeAt(selected).forms;

  /// What [b] is called in the bend table: the number of its flange, or the
  /// step of a bend across a piece.
  SheetStep stepOfBend(FlatBend b) => switch (b.fold) {
    null => stepAt(b.path),
    // Those of a ruled shell are the base's own.
    final i when b.path.isEmpty && i >= part.folds.length =>
      _history.steps.first,
    final i => _made<FoldShape>(i, on: b.path),
  };

  /// The step that made number [index] of its sort in the selected piece.
  SheetStep _made<T extends SheetShape>(int index, {List<int>? on}) =>
      _history.steps.firstWhere(
        (s) =>
            s.shape is T &&
            _build.places[s.id]?.index == index &&
            listEquals(_build.places[s.id]!.path, on ?? selected),
      );

  /// Which of [holes] is being edited.
  int? get selectedHole =>
      step.shape is HoleShape ? _build.places[_step]?.index : null;
  set selectedHole(int? i) =>
      i == null ? selected = selected : step = _made<HoleShape>(i);

  /// Which of [forms] is being edited.
  int? get selectedForm =>
      step.shape is FormShape ? _build.places[_step]?.index : null;
  set selectedForm(int? i) =>
      i == null ? selected = selected : step = _made<FormShape>(i);

  double get _fold => folding.value;

  /// How far the part is folded in the view, 0 to 1. This is only about how
  /// it is shown, so [folding] tells of it and the model itself doesn't:
  /// building panels again takes longer than there is while it is dragged.
  double get fold => folding.value;
  set fold(double v) => folding.value = v;
  final folding = ValueNotifier<double>(1);

  final _undo = <(SheetHistory, int?)>[];
  final _redo = <(SheetHistory, int?)>[];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Whether closing would lose anything: a part starts unsaved, but
  /// nothing is lost until it has been worked on.
  bool get dirty =>
      !_saved && (_started || _undo.isNotEmpty || _redo.isNotEmpty);
  bool _saved = false;

  /// Drawn here, so that it is lost with the part.
  bool _started = false;

  void markSaved(SheetHistory history) {
    if (!identical(history, _history)) return;
    _saved = true;
    notifyListeners();
  }

  void _show(SheetHistory history, int? end) {
    final build = history.build(count: end, tolerance: _tolerance);
    _flat = build.part.flatPattern(tolerance: _tolerance);
    _build = build;
    _history = history;
    _end = end;
    if (history.indexOf(_step) < 0) {
      _step = history.steps.first.id;
      _whole = false;
    }
  }

  /// Goes over to [next], unless one of the steps in [edited] doesn't fit
  /// that did before: then the part stays and [error] says why. Others that
  /// no longer fit are left out and named in [problems].
  bool _go(SheetHistory next, Set<int> edited) {
    int? end;
    if (_end case final n?) {
      // Up to the first of the steps that were left out before.
      final later = {for (final s in _history.steps.skip(n)) s.id};
      final i = next.steps.indexWhere((s) => later.contains(s.id));
      end = i < 0 ? null : i;
    }
    final before = (_history, _end, _step);
    final failed = problems.keys.toSet();
    _show(next, end);
    for (final MapEntry(key: id, value: why) in problems.entries) {
      if (!edited.contains(id) || failed.contains(id)) continue;
      _step = before.$3;
      _show(before.$1, before.$2);
      _error = why;
      notifyListeners();
      return false;
    }
    _undo.add((before.$1, before.$2));
    _redo.clear();
    _error = null;
    _saved = false;
    notifyListeners();
    return true;
  }

  /// Applies [change], or keeps the part and sets [error] when the result
  /// can't be made. Returns whether it was applied. With [parameters], those
  /// are taken over first.
  bool change(
    SheetMetalPart Function(SheetMetalPart) change, {
    Parameters? parameters,
  }) {
    final SheetHistory next;
    try {
      var history = _history, build = _build;
      if (parameters != null && !identical(parameters, history.parameters)) {
        history = history.withParameters(parameters, tolerance: _tolerance);
        build = history.build(count: _end, tolerance: _tolerance);
      }
      next = history.edited(build, change(build.part), count: _end);
    } on SheetMetalException catch (e) {
      refuse(e.message);
      return false;
    } on FormulaException catch (e) {
      refuse(e.message);
      return false;
    }
    final old = {for (final s in _history.steps) s.id: s};
    return _go(next, {
      for (final s in next.steps)
        if (!identical(s, old[s.id])) s.id,
    });
  }

  @override
  Parameters get parameters => _history.parameters;

  @override
  void refuse(String why) {
    _error = why;
    notifyListeners();
  }

  /// Goes over to what [make] gives, unless it or one of the steps in
  /// [edited] can't be.
  bool _try(SheetHistory Function() make, Set<int> edited) {
    final SheetHistory next;
    try {
      next = make();
    } on SheetMetalException catch (e) {
      refuse(e.message);
      return false;
    } on FormulaException catch (e) {
      refuse(e.message);
      return false;
    }
    return _go(next, edited);
  }

  @override
  bool applyParameters(Parameters next) => _try(
    () => _history.withParameters(next, tolerance: _tolerance),
    const {},
  );

  @override
  bool renameParameter(String from, String to) =>
      _try(() => _history.withNameChanged(from, to), const {});

  /// Calculates a size of the selected step, or of all in its group, from
  /// what was typed, or a size of the step [of]; see [sizesOf]. A new name
  /// can come with it, as in `flange = width / 2`.
  bool setFormula(String size, String typed, {int? of}) {
    final ids = {
      if (of != null)
        of
      else if (_whole)
        for (final s in _history.run(_step)) s.id
      else
        _step,
    };
    return _try(() {
      final (formula, names) = parameters.typed(typed);
      var next = identical(names, parameters)
          ? _history
          : _history.withParameters(names, tolerance: _tolerance);
      for (final id in ids) {
        next = next.withFormula(id, size, formula);
      }
      return next;
    }, ids);
  }

  /// Changes what the selected step makes, also when it isn't in the part.
  void reshape(SheetShape Function(SheetShape) f) {
    final SheetHistory next;
    try {
      next = _history.reshape(_step, f(step.shape));
    } on SheetMetalException catch (e) {
      _error = e.message;
      notifyListeners();
      return;
    }
    _go(next, {_step});
  }

  /// Changes every shape in the selected group, as one step to undo.
  void updateGroup(SheetShape Function(SheetShape) f) {
    final run = _history.run(_step);
    var next = _history;
    try {
      for (final s in run) {
        next = next.reshape(s.id, f(s.shape));
      }
    } on SheetMetalException catch (e) {
      _error = e.message;
      notifyListeners();
      return;
    }
    _go(next, {for (final s in run) s.id});
  }

  void rename(int id, String name) => _go(_history.rename(id, name), const {});

  /// Leaves out a step, or [all] of its group, or puts it back.
  void suppress(int id, bool suppressed, {bool all = false}) =>
      _go(_history.suppress(id, suppressed, all: all), const {});

  /// Moves a step, with its group, to [index] in the history, or as near as
  /// it can go.
  void move(int id, int index) => _go(_history.move(id, index), const {});

  /// Removes a step, or [all] of its group, and all that is on it.
  void remove(int id, {bool all = false}) {
    final on = step.on;
    _go(_history.remove(id, all: all), const {});
    // What the selected one was on, when that went too.
    if (step.on == null && on != null && _history.indexOf(on) > 0) {
      step = _history.step(on);
    }
  }

  /// Starts a plate of the outline in [sketch], or when it is an open run of
  /// lines a part folded along them, 100 mm wide. Either is [thickness]
  /// millimetres thick. Throws a [SheetMetalException] when it is neither.
  factory SheetMetalModel.fromSketch(
    Sketch sketch,
    CadUnits units, {
    double thickness = 2,
    Parameters parameters = Parameters.none,
  }) {
    SheetMetalModel model(SheetMetalPart part) => SheetMetalModel.of(
      SheetHistory(SheetHistory.of(part).steps, parameters: parameters),
      units: units,
    ).._started = true;
    final mm = unitsPerMm(units);
    if (sketch.isChain) {
      final part = foldSheet(
        sketch,
        width: 100 * mm,
        thickness: thickness * mm,
        rule: _nanoRule,
      );
      return model(part);
    }
    // Any plate will do for the sketch to take the place of.
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, mm, mm),
      thickness: thickness * mm,
      rule: _nanoRule,
    );
    return model(part.withSketch(sketch));
  }

  /// The sketch of the selected piece, or a new one for it.
  Sketch get sketch => part.sketchAt(selected);

  /// Whether the selected piece can have a sketch, or else [error] says why
  /// not.
  bool canSketch() {
    if (part.shell == null || selected.isNotEmpty) return true;
    refuse('The blank of a ruled shell comes from its two outlines');
    return false;
  }

  /// Shapes the selected piece with [sketch]. False when it can't be, which
  /// [error] explains.
  bool applySketch(Sketch sketch, {Parameters? parameters}) {
    // The hole being edited may become part of the sketch.
    final path = selected;
    final done = change(
      (p) => p.withSketch(sketch, path: path),
      parameters: parameters,
    );
    if (done) selected = path;
    return done;
  }

  /// Folds the part from [sketch] in place of its profile. False when it
  /// can't be, which [error] explains.
  bool applyProfile(Sketch sketch, {Parameters? parameters}) {
    final done = change(
      (p) => p.withProfile(sketch: sketch),
      parameters: parameters,
    );
    // The pieces may be others now.
    if (done) selected = const [];
    return done;
  }

  /// Adds a flange to an edge, 20 mm long or as long as its bend needs,
  /// and selects it. With [along], only on that stretch of the edge.
  void addFlange(List<int> parent, int edge, {SheetEdge? along}) {
    final mm = unitsPerMm(units);
    final length = math.max(20 * mm, 3 * (part.radius + part.thickness));
    _addFlange(
      parent,
      _along(SheetFlange(edge: edge, length: length), parent, along),
    );
  }

  /// [flange] set in to where [edge] is, when bends across the piece cut the
  /// whole edge up.
  SheetFlange _along(SheetFlange flange, List<int> parent, SheetEdge? edge) {
    if (edge == null) return flange;
    final loop = part.outlineAt(parent);
    final a = loop[edge.edge], b = loop[(edge.edge + 1) % loop.length];
    final whole = CadVec3(b.x - a.x, b.y - a.y).length;
    final left = whole - edge.from - (edge.end - edge.start).length;
    return flange.copyWith(
      startInset: edge.from,
      endInset: left > 1e-6 * whole ? left : 0,
    );
  }

  /// Whether the selected step can bend another edge, or else [error] says
  /// what to do.
  bool canBendAlso() {
    if (step.shape is FlangeShape) return true;
    refuse('Select the flange that is to bend another edge first');
    return false;
  }

  /// Has the selected flange, or group of them, bend the edge [e] as well,
  /// with the same sizes, and selects the group.
  void bendAlso(SheetEdge e) {
    if (!canBendAlso()) return;
    final before = {for (final s in _history.steps) s.id};
    final along = _along(SheetFlange(edge: e.edge, length: 1), e.path, e);
    final SheetHistory next;
    try {
      next = _history.withEdge(
        _step,
        on: _build.pieceAt(e.path),
        edge: e.edge,
        startInset: along.startInset,
        endInset: along.endInset,
      );
    } on SheetMetalException catch (e) {
      return refuse(e.message);
    }
    final added = next.steps.firstWhere((s) => !before.contains(s.id)).id;
    if (_go(next, {added})) selectGroup(_history.run(added).first);
  }

  void _addFlange(List<int> parent, SheetFlange flange) {
    final index = parent.isEmpty
        ? part.flanges.length
        : part.flangeAt(parent).flanges.length;
    final done = change(
      (p) => flange.jog == null
          ? p.addFlange(flange, parent: parent)
          : p.addJog(flange, parent: parent),
    );
    if (done) selected = [...parent, index];
  }

  /// Folds the sheet back over itself at an edge, with a gap as wide as the
  /// sheet is thick, and selects the new flange.
  void addHem(List<int> parent, int edge, {SheetEdge? along}) => _addFlange(
    parent,
    _along(
      SheetFlange(
        edge: edge,
        length: math.max(10 * unitsPerMm(units), 4 * part.thickness),
        angle: math.pi,
        radius: part.thickness / 2,
      ),
      parent,
      along,
    ),
  );

  /// Bends the piece at [path] square along a line beside an edge, 20 mm in
  /// or less where the piece is small, and selects the bend.
  void addBend(List<int> path, int edge) {
    final mm = unitsPerMm(units);
    final piece = HoleSize.of(part.outlineAt(path));
    // In whole mm, where there is room for them.
    final most = 0.3 * math.min(piece.width, piece.height);
    final fold = SheetFold(
      edge: edge,
      distance: math.min(20 * mm, most >= mm ? (most / mm).floor() * mm : most),
    );
    _addTo((p, _) => p.addFold(fold, parent: path));
  }

  /// Applies [f] to the selected bend.
  void updateBend(SheetFold Function(SheetFold) f) {
    if (step.shape case FoldShape(:final fold)) {
      reshape((_) => FoldShape(f(fold)));
    }
  }

  /// The bend that a new stiffener goes on: the selected one, or else the
  /// last one made.
  SheetStep? get bendToStiffen {
    bool fits(SheetStep s) => s.isBend && _build.places.containsKey(s.id);
    if (fits(step)) return step;
    if (step.shape is StiffenerShape) {
      final on = _history.step(step.on!);
      if (fits(on)) return on;
    }
    return _history.steps.where(fits).lastOrNull;
  }

  /// Presses a rib into the widest free stretch of [bendToStiffen], and
  /// selects it.
  void addStiffener() {
    final bend = bendToStiffen;
    if (bend == null) return;
    final place = _build.places[bend.id]!;
    final line = flat.bends.firstWhere(
      (b) => listEquals(b.path, place.path) && b.fold == place.index,
    );
    var from = 0.0, free = 0.0, middle = 0.0;
    final ribs = [
      for (final s in _history.steps)
        if (s.on == bend.id && _build.places.containsKey(s.id))
          (s.shape as StiffenerShape).stiffener,
    ]..sort((a, b) => a.position.compareTo(b.position));
    void upTo(double to) {
      if (to - from > free) (free, middle) = (to - from, (from + to) / 2);
    }

    for (final r in ribs) {
      upTo(r.position - r.width / 2);
      from = r.position + r.width / 2;
    }
    upTo((line.end - line.start).length);
    final mm = unitsPerMm(units), t = part.thickness;
    final sides = [
      HoleSize.of(part.outlineAt(place.path)),
      if (place.index == null)
        HoleSize.of(
          part.outlineAt(place.path.sublist(0, place.path.length - 1)),
        ),
    ];
    final room = sides.fold(
      double.infinity,
      (m, s) => math.min(m, math.min(s.width, s.height)),
    );
    final least = SheetStiffener.leastLength(
      angle: line.angle,
      radius: line.radius,
      thickness: t,
    );
    final length = least + math.min(10 * mm, 0.3 * room);
    // In whole mm, where that is enough.
    double whole(double v, double above) {
      final w = (v / mm).floor() * mm;
      return w > above ? w : v;
    }

    final stiffener = SheetStiffener(
      position: whole(middle, 0),
      width: math.max(math.min(10 * mm, free / 2), 5 * t),
      length: whole(length, least),
    );
    _addTo(
      (p, _) => p.addStiffener(stiffener, path: place.path, fold: place.index),
    );
  }

  /// Applies [f] to the selected stiffener.
  void updateStiffener(SheetStiffener Function(SheetStiffener) f) {
    if (step.shape case StiffenerShape(:final stiffener)) {
      reshape((_) => StiffenerShape(f(stiffener)));
    }
  }

  /// Steps the sheet up along an edge, keeping the size of the part, and
  /// selects the piece beyond.
  void addJog(List<int> parent, int edge) {
    final mm = unitsPerMm(units);
    final piece = HoleSize.of(part.outlineAt(parent));
    _addFlange(
      parent,
      SheetFlange(
        edge: edge,
        length: math.min(20 * mm, 0.3 * math.min(piece.width, piece.height)),
        jog: math.max(10 * mm, 1.5 * (2 * part.radius + part.thickness)),
        position: FlangePosition.materialInside,
      ),
    );
  }

  /// Closes every corner that is still open, leaving 0.2 mm.
  void closeCorners() => change((p) {
    for (final c in p.corners) {
      if (c.joint.style != CornerStyle.open) continue;
      p = p.joinCorner(
        c.first,
        CornerJoint(style: CornerStyle.meet, gap: 0.2 * unitsPerMm(units)),
      );
    }
    return p;
  });

  /// Gives each of [corners] the joint that [joint] says, as one step to undo.
  void joinCorners(
    List<SheetCorner> corners,
    CornerJoint Function(CornerJoint) joint,
  ) => change((p) {
    for (final c in corners) {
      p = p.joinCorner(c.first, joint(c.joint));
    }
    return p;
  });

  /// Where the piece that [s] made is, or null when it isn't in the part.
  List<int>? pathOf(SheetStep s) => _build.places[s.id]?.path;

  void _addTo(SheetMetalPart Function(SheetMetalPart, List<int>) add) {
    final before = {for (final s in _history.steps) s.id};
    final path = selected;
    if (change((p) => add(p, path))) {
      step = _history.steps.firstWhere((s) => !before.contains(s.id));
    }
  }

  /// Cuts a hole in the middle of the selected piece, 10 mm across or less
  /// where that doesn't fit, and selects it.
  void addHole({required bool round}) {
    final piece = HoleSize.of(part.outlineAt(selected));
    final d = math.min(
      10 * unitsPerMm(units),
      0.4 * math.min(piece.width, piece.height),
    );
    final hole = round
        ? circleLoop(piece.x, piece.y, d / 2)
        : rectangleLoop(piece.x - d / 2, piece.y - d / 2, d, d);
    _addTo((p, path) => p.addHole(hole, parent: path));
  }

  /// Moves or resizes the selected hole.
  void updateHole({double? x, double? y, double? width, double? height}) {
    if (step.shape case HoleShape(:final outline)) {
      reshape(
        (s) => (s as HoleShape).withOutline(
          HoleSize.of(outline)
              .apply(outline, x: x, y: y, width: width, height: height),
        ),
      );
    }
  }

  /// The steps that a change goes to: the selected one, or its group.
  List<SheetStep> get _chosen => _whole ? _history.run(_step) : [step];

  /// Whether the selected hole, or every one of the group, is round.
  bool get canThread => _chosen.every(
    (s) => switch (s.shape) {
      HoleShape(:final outline) => HoleSize.of(outline).round,
      _ => false,
    },
  );

  /// The thread in [hole], as a metric size where it is one.
  ThreadSize? threadOf(HoleShape hole) {
    final mm = unitsPerMm(units);
    return switch (hole.thread) {
      null => null,
      (:final diameter, :final pitch) =>
        ThreadSize.of(diameter / mm, pitch / mm) ??
            ThreadSize(diameter / mm, pitch / mm),
    };
  }

  /// The thread that the selected holes have in common, if any.
  ThreadSize? get thread {
    final all = {for (final s in _chosen) (s.shape as HoleShape).thread};
    return all.length > 1 ? null : threadOf(step.shape as HoleShape);
  }

  /// Threads the selected holes, which become as large as is drilled for it.
  /// Null takes their thread away.
  void setThread(ThreadSize? size) {
    final mm = unitsPerMm(units);
    SheetShape cut(SheetShape s) => (s as HoleShape).withThread(
      size == null
          ? null
          : (diameter: size.diameter * mm, pitch: size.pitch * mm),
    );
    _whole ? updateGroup(cut) : reshape(cut);
  }

  /// Threads the selected holes with the usual size nearest to theirs.
  void addThread() {
    final d =
        HoleSize.of((step.shape as HoleShape).outline).width /
        unitsPerMm(units);
    double off(ThreadSize t) => (t.drill - d).abs();
    setThread(
      ThreadSize.metric
          .where((t) => t.coarse)
          .reduce((a, b) => off(b) < off(a) ? b : a),
    );
  }

  /// Bends that suit a new stamp or louvre: 5 mm out at 60 degrees, or
  /// further where the sheet needs it.
  OffsetBend get _wall {
    const angle = math.pi / 3;
    final bends = 2 * part.radius + part.thickness;
    return OffsetBend(
      height: math.max(5 * unitsPerMm(units), 0.75 * bends),
      angle: angle,
      radius: part.radius,
      thickness: part.thickness,
    );
  }

  /// [times] the room that wall takes along the sheet, in whole mm.
  double _room(double times) {
    final mm = unitsPerMm(units);
    return (_wall.run * times / mm).ceil() * mm;
  }

  SheetStamp _stamp(Loop outline, {double cornerRadius = 0}) => SheetStamp(
    outline: outline,
    depth: _wall.height,
    angle: _wall.angle,
    cornerRadius: cornerRadius,
  );

  /// Presses a dish into the middle of the selected piece, and selects it.
  void addStamp({required bool round}) {
    final piece = HoleSize.of(part.outlineAt(selected));
    final d = math.max(
      _room(3),
      math.min(
        30 * unitsPerMm(units),
        0.5 * math.min(piece.width, piece.height),
      ),
    );
    final stamp = round
        ? _stamp(circleLoop(piece.x, piece.y, d / 2))
        : _stamp(
            rectangleLoop(piece.x - d / 2, piece.y - d / 2, d, d),
            cornerRadius: _room(1.2),
          );
    _addTo((p, path) => p.addForm(stamp, parent: path));
  }

  /// Presses a ventilation slot into the middle of the selected piece, and
  /// selects it.
  void addLouvre() {
    final piece = HoleSize.of(part.outlineAt(selected));
    final louvre = SheetLouvre(
      x: piece.x,
      y: piece.y,
      length: math.max(
        _room(4),
        math.min(40 * unitsPerMm(units), 0.6 * piece.width),
      ),
      width: _room(2),
      depth: _wall.height,
      angle: _wall.angle,
      cornerRadius: _room(1.2),
    );
    _addTo((p, path) => p.addForm(louvre, parent: path));
  }

  /// Presses a bead into the middle of the selected piece, along it, and
  /// selects it.
  void addBead() {
    final piece = HoleSize.of(part.outlineAt(selected));
    final width = _room(3), mm = unitsPerMm(units);
    final bead = SheetBead.straight(
      x: piece.x,
      y: piece.y,
      length: math.max(
        2 * width,
        (0.6 * math.max(piece.width, piece.height) / mm).round() * mm,
      ),
      width: width,
      rotation: piece.width >= piece.height ? 0 : math.pi / 2,
      depth: _wall.height,
      angle: _wall.angle,
    );
    _addTo((p, path) => p.addForm(bead, parent: path));
  }

  /// Makes the selected hole, of any shape, the outline of a stamp.
  void stampHole() {
    if (step.shape case HoleShape(:final outline)) {
      reshape((_) => FormShape(_stamp(outline)));
    }
  }

  /// Applies [f] to the selected stamp, louvre or bead.
  void updateForm(SheetForm Function(SheetForm) f) {
    if (step.shape case FormShape(:final form)) {
      reshape((_) => FormShape(f(form)));
    }
  }

  /// The solid that a step of the shape [s] cuts out or joins, if any.
  static SolidFeature? solidOf(SheetShape s) => switch (s) {
    CutShape(:final cut) => cut.solid,
    BodyShape(:final body) => body.solid,
    _ => null,
  };

  /// Changes the [solidOf] the selected step.
  void updateSolid(SolidFeature solid) => reshape(
    (s) => switch (s) {
      BodyShape(:final body) => BodyShape(body.copyWith(solid: solid)),
      _ => CutShape(SheetCut(solid)),
    },
  );

  /// Applies [f] to the selected flange.
  void updateSelected(SheetFlange Function(SheetFlange) f) {
    if (step.shape case FlangeShape(:final flange)) {
      reshape((_) => FlangeShape(f(flange)));
    }
  }

  void deleteSelected() {
    if (step.on != null) remove(_step, all: _whole);
  }

  /// Shows the part as a drawing has it after an edit there, such as undoing
  /// one of this. The drawing is what remembers those. [error] is why it had
  /// to go back.
  void adopt(PartSource source, {String? error}) {
    _show(source.sheetHistory!, source.sheetEnd);
    _source = source;
    _opened = _history;
    _openedEnd = _end;
    _undo.clear();
    _redo.clear();
    _error = error;
    _saved = true;
    notifyListeners();
  }

  void undo() => _back(_undo, _redo);
  void redo() => _back(_redo, _undo);

  void _back(List<(SheetHistory, int?)> from, List<(SheetHistory, int?)> to) {
    if (from.isEmpty) return;
    to.add((_history, _end));
    final (history, end) = from.removeLast();
    _show(history, end);
    _error = null;
    _saved = false;
    notifyListeners();
  }

  /// Every flange with its path, parents before children.
  List<(List<int>, SheetFlange)> get flanges {
    final out = <(List<int>, SheetFlange)>[];
    void visit(List<SheetFlange> list, List<int> path) {
      for (final (i, f) in list.indexed) {
        final p = [...path, i];
        out.add((p, f));
        visit(f.flanges, p);
      }
    }

    visit(part.flanges, const []);
    return out;
  }

  TriMesh mesh({double? fold}) =>
      part.mesh(fold: fold ?? _fold, tolerance: _tolerance);

  /// The same while it is being folded and unfolded, many times a second.
  SheetFolding get foldingMesh => part.folding(tolerance: _tolerance);

  List<SheetEdge> edges() => part.edges(fold: _fold);

  /// The folded part with exact faces for another CAD program, in mm.
  /// Throws a [SheetMetalException] or a [SolidException] when it can't be
  /// made.
  Uint8List encodeStepFile(String name) => utf8.encode(
    encodeStep([
      (name: name, solid: solidOfSheetMetal(part)),
    ], scale: 1 / unitsPerMm(units)),
  );

  /// The folded part for a 3D printer or another CAD program, in mm.
  Uint8List encodeStlFile() =>
      encodeStl(mesh(fold: 1), scale: 1 / unitsPerMm(units));
}
