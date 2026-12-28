import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'part_sketch.dart';
import 'parts.dart';
import 'sheet_metal_model.dart';
import 'sheet_part_dialogs.dart';
import 'sheet_tool_actions.dart';
import 'sheet_toolbar.dart';

/// Changes a sheet metal part where it stands in the drawing, among the
/// others: its edges and faces are picked in the 3D view, and every change
/// goes into the drawing at once, as one step to undo there.
class PartEditing extends ChangeNotifier {
  PartEditing(this.sketching, {required this.turn, required this.label}) {
    sketching.addListener(_sketchChanged);
  }

  CadViewController get drawing => sketching.drawing;

  /// Where the part's sketches are drawn.
  final PartSketching sketching;

  /// Shows model space in the 3D view, if it isn't yet, and gives that, with
  /// whether it was the plan before. Null when it can't be shown now.
  final (CadSceneController, {bool wasPlan})? Function() turn;

  /// What Undo calls a change.
  final String Function() label;

  SheetMetalModel? _model;
  CadSceneController? _scene;
  RecognizedPart? _recognized;

  /// The part being changed, or null.
  SheetMetalModel? get model => _model;
  bool get isOpen => _model != null;

  /// The reference that shows it, and those that one is inside of, from the
  /// one in model space.
  List<CadInsert> _path = const [];
  CadInsert? get part => _path.lastOrNull;

  /// What its block had for a source when the two were last the same.
  String? _kept;
  (SheetHistory, int?)? _keptAs;
  int _content = 0;
  bool _keeping = false;

  /// Starts on the part that [part] shows, at the step with the id [step],
  /// ending work on another one. [inside] is what [part] is inside of.
  /// Another program's solid will do when it has the shape of a sheet metal
  /// part. False when it is no such part, or the drawing can't keep one.
  /// Throws a [SheetMetalException] or a [FormatException] when the part
  /// can't be read.
  Future<bool> open(
    CadInsert part, {
    int? step,
    List<CadInsert> inside = const [],
  }) async {
    final d = drawing.drawing;
    if (!keepsParts(d)) return false;
    var source = partIn(d, [part]);
    RecognizedPart? found;
    if (source == null) {
      found = recognizePart(d, [part]);
      source = found?.part;
    }
    if (source == null || source.kind != PartSource.sheetMetalKind) {
      return false;
    }
    if (_model case final m? when identical(part, this.part)) {
      _choose(m, step);
      return true;
    }
    final model = SheetMetalModel.from(source);
    // What is wrong with the sketch shows on it.
    if (!sketching.leave()) return true;
    close();
    if (drawing.command != null) drawing.cancel();
    drawing.clearSelection();
    final view = turn();
    if (view == null) return false;
    final (scene, :wasPlan) = view;
    _model = model;
    _scene = scene;
    _path = [...inside, part];
    _recognized = found;
    _kept = d.block(part.block)?.source;
    _keptAs = (model.history, model.end);
    _content = drawing.contentVersion;
    final place = _place;
    if (place == null ||
        !scene.scene
            .itemsIn(place)
            .any((i) => i.primitive.isShown(drawing.isLayerVisible))) {
      // Hidden, or on a layer that is off.
      _forget();
      notifyListeners();
      return false;
    }
    _choose(model, step);
    model.addListener(_modelChanged);
    model.folding.addListener(_folded);
    drawing.addListener(_drawingChanged);
    scene.tool = _EditTool(this);
    _show();
    if (wasPlan) showWhole();
    notifyListeners();
    return true;
  }

  /// Shows the part from a corner, filling the view.
  void showWhole() {
    if (_scene == null || _place == null) return;
    _scene!.fitTo(_place!, CadSceneController.southWest);
  }

  static void _choose(SheetMetalModel m, int? step) {
    if (step == null || m.history.indexOf(step) < 0) return;
    m.step = m.history.step(step);
  }

  /// Ends the work. The drawing has every change already, and gets the sketch
  /// too if the part can have it: see [PartSketching.leave] to ask that
  /// first.
  void close() {
    final scene = _scene, model = _model;
    if (scene == null || model == null) return;
    if (!sketching.leave()) sketching.cancel();
    // The part may have gone with that.
    if (_model != model) return;
    model.removeListener(_modelChanged);
    model.folding.removeListener(_folded);
    drawing.removeListener(_drawingChanged);
    _forget();
    scene
      ..tool = null
      ..standIn = null
      ..marks = const []
      ..tints = const {};
    notifyListeners();
  }

  void _forget() {
    _model = null;
    _scene = null;
    _recognized = null;
    _path = const [];
    _tool = null;
    _edge = _over = null;
    _edges = null;
    _placeIn = null;
    _shownIn = null;
  }

  @override
  void dispose() {
    sketching.removeListener(_sketchChanged);
    _model?.removeListener(_modelChanged);
    _model?.folding.removeListener(_folded);
    drawing.removeListener(_drawingChanged);
    _forget();
    super.dispose();
  }

  // ---- Its sketches

  /// Whether a sketch is drawn over the view, so that the part waits.
  bool get _sketched => sketching.sketch != null;

  void _sketchChanged() {
    if (_model == null) return;
    // It gave way to a command.
    if (!_sketched && drawing.command != null) return close();
    if (_place != null) _show();
    notifyListeners();
  }

  /// Opens the sketch of the selected piece over the 3D view, looking
  /// straight at it. False when it has to be drawn elsewhere.
  bool startSketch() {
    final m = _model;
    if (m == null) return false;
    final path = m.selected;
    return _startSketch(m.sketch, (part) => part.frameAt(path), (
      sketch,
      names,
    ) {
      final step = m.step;
      m.selected = path;
      if (m.applySketch(sketch, parameters: names)) return null;
      final why = m.error;
      // Which also lets go of the error.
      m.step = step;
      return why;
    });
  }

  /// Opens the line that the part is folded along in the same way, looking
  /// at the side of the part.
  bool startProfile() {
    final m = _model;
    if (m == null || m.part.profile == null) return false;
    return _startSketch(m.part.profile!.sketch, (part) => part.profileFrame, (
      sketch,
      names,
    ) {
      final step = m.step;
      if (m.applyProfile(sketch, parameters: names)) return null;
      final why = m.error;
      m.step = step;
      return why;
    });
  }

  bool _startSketch(
    Sketch sketch,
    Frame3 Function(SheetMetalPart) frameOf,
    String? Function(Sketch, Parameters) use,
  ) {
    final m = _model!;
    if (_place == null) return false;
    if (m.fold != 1) m.fold = 1;
    final frame = frameOf(m.part), model = sheetSketchModel(m, sketch);
    _tool = null;
    _edge = _over = null;
    return sketching.start(
      model,
      scene: _scene!,
      place: (x, y) => _inDrawing(frame.at(x, y)),
      onFinish: () => use(model.sketch, model.parameters),
    );
  }

  // ---- Keeping the part in the drawing

  void _modelChanged() {
    final m = _model!;
    if (_keeping) return;
    final changed = (m.history, m.end) != _keptAs;
    if (changed) _keep(m);
    if (_model != m) return;
    // Its piece may be another now, or gone.
    if (changed && !sketching.finishing) sketching.cancel();
    if (_place == null && !_findAgain()) return close();
    _edges = null;
    // Its edges have other numbers now, or are gone.
    _edge = _edge == null ? null : _same(_edge!);
    _over = null;
    _show();
    notifyListeners();
  }

  SheetEdge? _same(SheetEdge e) => _model!
      .edges()
      .where((x) => x.edge == e.edge && listEquals(x.path, e.path))
      .firstOrNull;

  void _keep(SheetMetalModel m) {
    _keeping = true;
    try {
      putPart(drawing, m.source, label: label(), recognized: _recognized);
      _keptAs = (m.history, m.end);
      _kept = drawing.drawing.block(part!.block)?.source;
      m.markSaved(m.history);
    } catch (e) {
      // The drawing goes on having the part as it was.
      if (_sourceNow() case final now?) {
        m.adopt(now, error: '$e');
        _keptAs = (m.history, m.end);
      }
    } finally {
      _keeping = false;
      _content = drawing.contentVersion;
    }
  }

  /// The part as the drawing has it, or null when that no longer does.
  PartSource? _sourceNow() {
    final d = drawing.drawing;
    final now = partIn(d, [part!]);
    if (now != null) return now.id == _model!.source.id ? now : null;
    final r = _recognized;
    return r != null && r.isIn(d) ? r.part : null;
  }

  /// Follows what undo, redo and other edits made of the part.
  void _drawingChanged() {
    if (_keeping) return;
    // Selecting objects is going back to work on the drawing, but not while
    // sketching, which deals with that itself.
    if (drawing.command != null || drawing.selection.isNotEmpty) {
      if (!_sketched) close();
      return;
    }
    if (_content == drawing.contentVersion) {
      // Hiding objects makes another scene too, without what this shows.
      if (_shownIn != null && !identical(_shownIn, _scene!.scene)) _show();
      return;
    }
    _content = drawing.contentVersion;
    final m = _model!;
    if (_place == null && !_findAgain()) return close();
    final text = drawing.drawing.block(part!.block)?.source;
    if (text != _kept) {
      final now = _sourceNow();
      if (now == null) return close();
      _kept = text;
      // It was of the part as it had been.
      sketching.cancel();
      _keeping = true;
      m.adopt(now);
      _keeping = false;
      _keptAs = (m.history, m.end);
      _edge = null;
    }
    _edges = null;
    _over = null;
    _show();
    notifyListeners();
  }

  /// Moving the part, as its fits to others can when it changes, puts another
  /// reference in the place of the one there was: of its copies the nearest.
  bool _findAgain() {
    final block = part!.block.toUpperCase(), at = part!.position;
    CadPlace? best;
    var least = double.infinity;
    final seen = Set<CadPlace>.identity();
    for (final i in _scene!.scene.items) {
      final p = i.place;
      if (p == null || !seen.add(p)) continue;
      if (p.insert.block.toUpperCase() != block) continue;
      final off = (p.insert.position - at).length;
      if (off < least) (best, least) = (p, off);
    }
    if (best == null) return false;
    _path = best.path;
    _placeIn = null;
    return true;
  }

  // ---- In the view

  (CadScene, CadPlace?)? _placeIn;

  /// Where the part is in the view, or null when that doesn't show it.
  CadPlace? get _place {
    final scene = _scene!.scene;
    if (_placeIn case (final s, final place) when identical(s, scene)) {
      return place;
    }
    CadPlace? found;
    final seen = Set<CadPlace>.identity();
    search:
    for (final i in scene.items) {
      for (var p = i.place; p != null && seen.add(p); p = p.parent) {
        if (p.path.length == _path.length && _isOnPart(p)) {
          found = p;
          break search;
        }
      }
    }
    _placeIn = (scene, found);
    return found;
  }

  /// Whether [p] is the part or inside of it. What was clicked is from the
  /// last picture, which can be of the scene before a change.
  bool _isOnPart(CadPlace p) {
    final path = p.path;
    return path.length >= _path.length &&
        _path.indexed.every((e) => identical(e.$2, path[e.$1]));
  }

  /// From the part's own coordinates to those of the drawing.
  CadVec3 _inDrawing(CadVec3 p) =>
      _place!.matrix.map(_model!.source.frame.movePoint(p));

  CadVec3 _inPart(CadVec3 p) =>
      _model!.source.frame.local(_place!.matrix.inverted().map(p));

  /// The edges of the part with their ends in the drawing.
  List<(SheetEdge, CadVec3, CadVec3)>? _edges;
  List<(SheetEdge, CadVec3, CadVec3)> get _inView => _edges ??= [
    for (final e in _model!.edges())
      (e, _inDrawing(e.start), _inDrawing(e.end)),
  ];

  SheetEdge? _edge, _over;

  /// The edge that was picked, for a tool to go on.
  SheetEdge? get edge => _edge;

  static const _marked = 0xFF9800;

  /// The scene that [_show] was last for.
  CadScene? _shownIn;

  /// Shows the part as it is now, and what is picked and selected on it.
  void _show() {
    final scene = _scene!;
    _shownIn = scene.scene;
    if (_place == null) return;
    scene.standIn = _asSeen();
    final others = Map<CadPlace, int>.identity();
    final quiet = drawing.darkBackground ? 0x5B626E : 0xC6CBD3;
    for (final i in scene.scene.items) {
      final p = i.place;
      // Behind a sketch the part itself steps back too.
      if (p != null && (_sketched || !p.isIn(_place!))) {
        others[p] = quiet;
      }
    }
    scene.tints = others;
    _mark();
  }

  void _mark() {
    if (_sketched) {
      _scene!.marks = const [];
      return;
    }
    CadSceneMark lines(List<CadVec3> ends, int width) => CadSceneMark(
      lines: ends,
      color: _marked,
      lineWidth: width,
      through: true,
    );
    final outline = [
      for (final line in _model!.outlineOfStep())
        for (var i = 1; i < line.length; i++) ...[
          _inDrawing(line[i - 1]),
          _inDrawing(line[i]),
        ],
    ];
    List<CadVec3> ends(SheetEdge e) => [_inDrawing(e.start), _inDrawing(e.end)];
    _scene!.marks = [
      if (outline.isNotEmpty) lines(outline, 2),
      if (_over case final e? when e != _edge) lines(ends(e), 2),
      if (_edge case final e?) lines(ends(e), 4),
    ];
  }

  /// Follows the slider. Everything but the part stays as it is.
  void _folded() {
    _edges = null;
    _over = null;
    if (_place == null) return;
    _scene!.standIn = _asSeen();
    _mark();
  }

  /// The part as far as it is folded, which is only for looking, or null when
  /// that is how the drawing has it.
  ({CadPlace place, CadScene scene})? _asSeen() {
    final m = _model!;
    if (m.fold == 1) return null;
    final place = _place!, folding = m.foldingMesh;
    final (:points, :normals) = folding.at(m.fold);
    // As one step from the part's own coordinates to those of the drawing.
    final at = place.matrix * _matrixOf(m.source.frame);
    for (var i = 0; i < points.length; i += 3) {
      final p = at.map(CadVec3(points[i], points[i + 1], points[i + 2]));
      points[i] = p.x;
      points[i + 1] = p.y;
      points[i + 2] = p.z;
    }
    for (var i = 0; i < normals.length; i += 3) {
      final n = at
          .mapVector(CadVec3(normals[i], normals[i + 1], normals[i + 2]))
          .normalized();
      normals[i] = n.x;
      normals[i + 1] = n.y;
      normals[i + 2] = n.z;
    }
    final scene = _scene!.scene.standIn(
      place,
      points: points,
      faces: folding.triangles,
      edges: folding.edges,
      normals: normals,
      normalOf: folding.normalOf,
    );
    return scene == null ? null : (place: place, scene: scene);
  }

  static CadMatrix _matrixOf(Frame3 f) => CadMatrix(
    f.x.x,
    f.y.x,
    f.z.x,
    f.origin.x, //
    f.x.y,
    f.y.y,
    f.z.y,
    f.origin.y,
    f.x.z,
    f.y.z,
    f.z.z,
    f.origin.z,
  );

  // ---- Tools

  SheetTool? _tool;

  /// The tool that waits for a click on an edge.
  SheetTool? get tool => _tool;

  /// Has [tool] work on the part: at once, on the edge that was picked, or
  /// on the next one that is. False for one that isn't about its shape.
  bool use(SheetTool tool) {
    final m = _model;
    if (m == null) return false;
    if (tool.onEdge) {
      if (tool == SheetTool.addEdge && !m.canBendAlso()) return true;
      // The edge that was picked is one of the flange that gets another.
      if (_edge case final e? when tool != SheetTool.addEdge) {
        _useOn(tool, e);
      } else {
        _tool = _tool == tool ? null : tool;
        notifyListeners();
      }
      return true;
    }
    if (_tool != null) {
      _tool = null;
      notifyListeners();
    }
    return m.use(tool);
  }

  void _useOn(SheetTool tool, SheetEdge e) {
    // Any number of edges can follow each other.
    if (tool != SheetTool.addEdge) _tool = null;
    _edge = _over = null;
    _model!.useOn(tool, e);
  }

  // ---- The pointer and the keys

  /// The edge drawn nearest [at] that no other part hides. Of edges about as
  /// near, the one closest to the viewer.
  SheetEdge? _edgeAt(Offset at, double reach) {
    final scene = _scene!;
    final back = scene.camera.backAxis, scale = scene.camera.scale;
    SheetEdge? best;
    var least = double.infinity;
    for (final (e, start, end) in _inView) {
      final a = scene.project(start), along = scene.project(end) - a;
      final l = along.distanceSquared;
      final t = l == 0
          ? 0.0
          : (((at - a).dx * along.dx + (at - a).dy * along.dy) / l).clamp(
              0.0,
              1.0,
            );
      final off = (a + along * t - at).distance;
      if (off > reach) continue;
      final point = start + (end - start) * t;
      final depth = point.dot(back);
      // A pixel nearer the pointer is worth 50 nearer the viewer.
      final score = off - depth * scale / 50;
      if (score >= least) continue;
      final hit = scene.pick(scene.project(point), reach: 0);
      if (hit != null &&
          !(hit.place != null && _isOnPart(hit.place!)) &&
          hit.point.dot(back) > depth + 2 / scale) {
        continue;
      }
      least = score;
      best = e;
    }
    return best;
  }

  static const _reach = 8.0;

  void _hover(Offset? at) {
    final over = at == null || _place == null ? null : _edgeAt(at, _reach);
    if (over == _over) return;
    _over = over;
    _mark();
  }

  void _tap(Offset at) {
    final m = _model!;
    if (_place == null) return;
    final edge = _edgeAt(at, _reach);
    if (_tool case final tool?) {
      if (edge != null) _useOn(tool, edge);
      return;
    }
    _edge = edge;
    if (edge != null) {
      m.selectAt(edge);
      return;
    }
    final hit = _scene!.pick(at);
    final place = hit?.place;
    if (place != null && _isOnPart(place)) {
      if (m.stepNear(_inPart(hit!.point)) case final step?) m.step = step;
      return;
    }
    m.step = m.history.steps.first;
  }

  void _doubleTap(Offset at) {
    if (_place == null || _tool != null || _edge != null) return;
    final place = _scene!.pick(at)?.place;
    if (place != null && !_isOnPart(place)) _openOther(place.path);
  }

  /// Picks the edge at [at], or else the step there, for a menu about it. A
  /// tool that waited for an edge no longer does.
  void pickForMenu(Offset at) {
    final m = _model;
    if (m == null || _place == null) return;
    _tool = null;
    _edge = _edgeAt(at, _reach);
    if (_edge case final e?) {
      m.selectAt(e);
    } else if (_scene!.pick(at) case final hit?
        when hit.place != null && _isOnPart(hit.place!)) {
      if (m.stepNear(_inPart(hit.point)) case final step?) m.step = step;
    }
    _mark();
    notifyListeners();
  }

  /// A double-click on another part goes on with that. One that is no sheet
  /// metal is left alone.
  Future<void> _openOther(List<CadInsert> path) async {
    try {
      await open(path.last, inside: path.sublist(0, path.length - 1));
    } on SheetMetalException {
      // Some other solid.
    } on FormatException {
      // Damaged: opening it on its own says so.
    }
  }

  /// Escape lets go of one thing after another, and Delete removes the
  /// selected step. True when [e] was for this.
  bool handleKey(KeyEvent e) {
    final m = _model;
    if (m == null || _sketched || e is KeyUpEvent) return false;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      if (_tool != null) {
        _tool = null;
        notifyListeners();
      } else if (_edge != null || m.step.on != null) {
        _edge = null;
        m.step = m.history.steps.first;
      } else {
        close();
      }
      return true;
    }
    if (key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace) {
      m.deleteSelected();
      return true;
    }
    return false;
  }
}

/// Dragging still turns the view.
class _EditTool extends CadSceneTool {
  const _EditTool(this.editing);

  final PartEditing editing;

  @override
  void tap(Offset at) => editing._tap(at);

  @override
  void doubleTap(Offset at) => editing._doubleTap(at);

  @override
  void hover(Offset? at) => editing._hover(at);
}
