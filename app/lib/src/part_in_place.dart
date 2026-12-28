import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'part_sketch.dart';
import 'parts.dart';

/// Shows model space in the 3D view, if it isn't yet, and gives that, with
/// whether it was the plan before. Null when it can't be shown now.
typedef TurnToModel = (CadSceneController, {bool wasPlan})? Function();

/// Changes a part where it stands in the drawing, among the others, in the 3D
/// view. Every change of the model [M] goes into the drawing at once, as one
/// step to undo there, and what else happens to the part there is followed.
abstract class PartInPlace<M extends ChangeNotifier> extends ChangeNotifier {
  PartInPlace(this.sketching, {required this.turn, required this.label}) {
    sketching.addListener(_sketchChanged);
  }

  CadViewController get drawing => sketching.drawing;

  /// Where the part's sketches are drawn.
  final PartSketching sketching;
  final TurnToModel turn;

  /// What Undo calls a change.
  final String Function() label;

  M? _model;
  CadSceneController? _scene;

  /// The part being changed, or null.
  M? get model => _model;
  bool get isOpen => _model != null;

  CadSceneController get scene => _scene!;

  /// The reference that shows it, and those that one is inside of, from the
  /// one in model space. Empty for one that isn't in the drawing yet.
  List<CadInsert> _path = const [];
  List<CadInsert> get path => _path;
  CadInsert? get part => _path.lastOrNull;

  /// What its block had for a source when the two were last the same.
  String? _kept;
  Object? _keptAs;
  int _content = 0;
  bool _keeping = false;

  // ---- What each sort of part has its own way of

  /// The part [m] as a drawing keeps it.
  @protected
  PartSource sourceOf(M m);

  /// Differs after each change of [m] that the drawing is to have.
  @protected
  Object versionOf(M m);

  /// Has [m] go over to what the drawing has; [error] is why it had to.
  @protected
  void adopt(M m, PartSource source, {String? error});

  /// The drawing has all of [m].
  @protected
  void saved(M m);

  /// What is picked and selected, to point out in the view.
  @protected
  List<CadSceneMark> marks();

  /// The model is another now, so that what was picked may be gone.
  @protected
  void changed() {}

  /// Lets go of what was picked, as work ends.
  @protected
  void forget() {}

  @protected
  CadSceneTool get tool;

  /// See [CadViewController] for the keys. True when [e] was for this.
  bool handleKey(KeyEvent e);

  // ---- Starting and ending

  /// Starts on [model], which the reference [part] inside of [inside] shows,
  /// or which the drawing gets when that is null: at once, or with its first
  /// change while it is [empty]. False when the view doesn't show it.
  @protected
  bool start(
    M model,
    CadInsert? part,
    List<CadInsert> inside, {
    bool empty = false,
  }) {
    close();
    if (drawing.command != null) drawing.cancel();
    drawing.clearSelection();
    final view = turn();
    if (view == null) return false;
    final (scene, :wasPlan) = view;
    _model = model;
    _scene = scene;
    _path = [...inside, ?part];
    _kept = part == null ? null : drawing.drawing.block(part.block)?.source;
    _keptAs = versionOf(model);
    _content = drawing.contentVersion;
    if (part != null && !_isVisible) {
      // Hidden, or on a layer that is off.
      _drop();
      notifyListeners();
      return false;
    }
    model.addListener(_modelChanged);
    drawing.addListener(_drawingChanged);
    scene.tool = tool;
    if (part == null && !empty) _keep(model);
    show();
    if (wasPlan && part != null) {
      scene.fitTo(place!, CadSceneController.southWest);
    }
    notifyListeners();
    return true;
  }

  bool get _isVisible => switch (place) {
    final p? =>
      scene.scene
          .itemsIn(p)
          .any((i) => i.primitive.isShown(drawing.isLayerVisible)),
    null => false,
  };

  /// Ends the work. The drawing has every change already, and gets the sketch
  /// that is open too if the part can have it: see [PartSketching.leave] to
  /// ask that first.
  void close() {
    final scene = _scene, model = _model;
    if (scene == null || model == null) return;
    if (!sketching.leave()) sketching.cancel();
    // The part may have gone with that.
    if (_model != model) return;
    model.removeListener(_modelChanged);
    drawing.removeListener(_drawingChanged);
    _drop();
    scene
      ..tool = null
      ..marks = const []
      ..tints = const {};
    notifyListeners();
  }

  void _drop() {
    forget();
    _model = null;
    _scene = null;
    _path = const [];
    _placeIn = null;
  }

  @override
  void dispose() {
    sketching.removeListener(_sketchChanged);
    _model?.removeListener(_modelChanged);
    drawing.removeListener(_drawingChanged);
    _drop();
    super.dispose();
  }

  /// Whether a sketch is drawn over the view, so that the part waits.
  @protected
  bool get isSketched => sketching.sketch != null;

  void _sketchChanged() {
    if (_model == null) return;
    // The command that ended it is for the drawing.
    if (!isSketched && drawing.command != null) return close();
    if (_fitLater) _fit();
    show();
    notifyListeners();
  }

  // ---- Keeping the part in the drawing

  void _modelChanged() {
    if (_keeping) return;
    final m = _model!;
    final other = versionOf(m) != _keptAs;
    if (other) _keep(m);
    if (_model != m) return;
    // What is being sketched on may be gone.
    if (other && !sketching.finishing) sketching.cancel();
    if (_isGone) return close();
    if (other) changed();
    show();
    notifyListeners();
  }

  bool _fitLater = false;

  /// Turns to a new part. A sketch it was made from holds the view until that
  /// is gone.
  void _fit() {
    _fitLater = isSketched;
    if (_fitLater) return;
    if (place case final place?) {
      scene.fitTo(place, CadSceneController.southWest);
    }
  }

  void _keep(M m) {
    _keeping = true;
    try {
      final source = sourceOf(m);
      if (part == null) {
        keepPart(drawing, source, label: label());
        final at = drawing.selection.whereType<CadInsert>().firstOrNull;
        drawing.clearSelection();
        if (at != null) {
          _path = [at];
          _fit();
        }
      } else {
        putPart(drawing, source, label: label());
      }
      _keptAs = versionOf(m);
      _kept = drawing.drawing.block(part!.block)?.source;
      saved(m);
    } catch (e) {
      // The drawing goes on having the part as it was.
      if (_sourceNow(m) case final now?) {
        adopt(m, now, error: '$e');
        _keptAs = versionOf(m);
      }
    } finally {
      _keeping = false;
      _content = drawing.contentVersion;
    }
  }

  /// The part as the drawing has it, or null when that no longer does.
  PartSource? _sourceNow(M m) {
    final part = this.part;
    final now = part == null ? null : partIn(drawing.drawing, [part]);
    return now?.id == sourceOf(m).id ? now : null;
  }

  /// Follows what undo, redo and other edits made of the part.
  void _drawingChanged() {
    if (_keeping) return;
    // Selecting objects is going back to work on the drawing, but not while
    // sketching, which deals with that itself.
    if (drawing.command != null || drawing.selection.isNotEmpty) {
      if (!isSketched) close();
      return;
    }
    if (_content == drawing.contentVersion) return;
    _content = drawing.contentVersion;
    if (part == null) return;
    if (_isGone) return close();
    final m = _model!;
    final text = drawing.drawing.block(part!.block)?.source;
    if (text != _kept) {
      final now = _sourceNow(m);
      if (now == null) return close();
      _kept = text;
      // It was of the part as it had been.
      sketching.cancel();
      _keeping = true;
      adopt(m, now);
      _keeping = false;
      _keptAs = versionOf(m);
      changed();
    }
    show();
    notifyListeners();
  }

  /// Whether the view has lost the part. One with nothing in it is still
  /// there while its reference is.
  bool get _isGone {
    if (part == null || place != null || _findAgain()) return false;
    final block = drawing.drawing.block(part!.block);
    return block == null ||
        block.entities.isNotEmpty ||
        !drawing.drawing.modelSpace.any((e) => identical(e, _path.first));
  }

  /// Moving the part, as its fits to others can when it changes, puts another
  /// reference in the place of the one there was: of its copies the nearest.
  bool _findAgain() {
    final block = part!.block.toUpperCase(), at = part!.position;
    CadPlace? best;
    var least = double.infinity;
    final seen = Set<CadPlace>.identity();
    for (final i in scene.scene.items) {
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
  @protected
  CadPlace? get place {
    if (_path.isEmpty) return null;
    final now = scene.scene;
    if (_placeIn case (final s, final place) when identical(s, now)) {
      return place;
    }
    CadPlace? found;
    final seen = Set<CadPlace>.identity();
    search:
    for (final i in now.items) {
      for (var p = i.place; p != null && seen.add(p); p = p.parent) {
        if (p.path.length == _path.length && isOnPart(p)) {
          found = p;
          break search;
        }
      }
    }
    _placeIn = (now, found);
    return found;
  }

  /// Whether [p] is the part or inside of it. What was clicked is from the
  /// last picture, which can be of the scene before a change.
  @protected
  bool isOnPart(CadPlace? p) {
    if (p == null || _path.isEmpty) return false;
    final path = p.path;
    return path.length >= _path.length &&
        _path.indexed.every((e) => identical(e.$2, path[e.$1]));
  }

  /// From the part's own coordinates to those of the drawing.
  @protected
  CadVec3 inDrawing(CadVec3 p) =>
      place!.matrix.map(sourceOf(_model!).frame.movePoint(p));

  @protected
  CadVec3 inPart(CadVec3 p) =>
      sourceOf(_model!).frame.local(place!.matrix.inverted().map(p));

  /// What is picked.
  static const picked = 0xFF9800;

  /// Shows what is picked and selected on the part, and the others quiet.
  @protected
  void show() {
    final on = place;
    final others = Map<CadPlace, int>.identity();
    final quiet = drawing.darkBackground ? 0x5B626E : 0xC6CBD3;
    for (final i in scene.scene.items) {
      final p = i.place;
      // Behind a sketch the part itself steps back too.
      if (p != null && (isSketched || on == null || !p.isIn(on))) {
        others[p] = quiet;
      }
    }
    scene.tints = others;
    mark();
  }

  @protected
  void mark() => scene.marks = place == null || isSketched ? const [] : marks();

  /// The line drawn nearest [at] that nothing hides, by its number. Of those
  /// about as near, the one closest to the viewer. [lines] are rows of points
  /// in the drawing.
  @protected
  int? lineAt(List<List<CadVec3>> lines, Offset at, {double reach = 8}) {
    final back = scene.camera.backAxis, scale = scene.camera.scale;
    int? best;
    var least = double.infinity;
    for (final (n, line) in lines.indexed) {
      for (var i = 1; i < line.length; i++) {
        final start = line[i - 1], end = line[i];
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
        // The faces beside it can be a little nearer.
        if (hit != null && hit.point.dot(back) > depth + 4 / scale) continue;
        least = score;
        best = n;
      }
    }
    return best;
  }
}
