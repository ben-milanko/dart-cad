import 'dart:async';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';

import 'sketch_model.dart';
import 'sketch_view.dart';

/// A sketch drawn over the 3D view, which looks straight at its plane
/// meanwhile.
class PartSketch extends ChangeNotifier {
  PartSketch._(
    this.model,
    this._onFinish,
    this.startHint,
    this._onEnd,
    this._scene,
    this._origin,
    this._x,
    this._y,
  ) : _facing = OrbitCamera.facing(
        right: _x.normalized(),
        // Towards the viewer, also when the part is mirrored.
        back: _x.normalized().cross(_y.normalized()),
      ),
      _camera = _scene.camera,
      _perspective = _scene.perspective {
    model.addListener(_changed);
    _scene.addListener(_hold);
    _scene.perspective = false;
  }

  static PartSketch? _of(
    SketchModel model,
    CadSceneController scene,
    CadVec3 Function(double x, double y) place, {
    required String? Function() onFinish,
    required String? startHint,
    required ValueChanged<bool>? onEnd,
  }) {
    final o = place(0, 0), x = place(1, 0) - o, y = place(0, 1) - o;
    final size = x.length;
    if (!(size > 0) ||
        (y.length - size).abs() > 1e-6 * size ||
        x.dot(y).abs() > 1e-6 * size * size) {
      return null;
    }
    return PartSketch._(model, onFinish, startHint, onEnd, scene, o, x, y);
  }

  final SketchModel model;

  final String? Function() _onFinish;
  final ValueChanged<bool>? _onEnd;

  /// What to draw, shown until something is, when something new starts from
  /// the sketch. That is made of it on finishing even when nothing in the
  /// sketch was changed.
  final String? startHint;

  /// What draws it.
  final view = GlobalKey<SketchViewState>();

  final CadSceneController _scene;
  final CadVec3 _origin, _x, _y;
  final OrbitCamera _facing;

  /// How the view was before.
  final OrbitCamera _camera;
  final bool _perspective;

  /// Why the part can't have it, until something changes.
  String? get problem => _problem;
  String? _problem;

  void _changed() {
    _problem = null;
    notifyListeners();
  }

  OrbitCamera? _held;

  /// Has the 3D view show what is behind the sketch: ([x], [y]) of it in the
  /// middle, at [scale] pixels a unit.
  void look(double scale, double x, double y) {
    _held = _facing.copyWith(
      scale: scale / _x.length,
      target: _origin + _x * x + _y * y,
    );
    _hold();
  }

  /// Nothing else is to turn the view.
  void _hold() {
    final held = _held;
    if (held == null) return;
    if (_scene.perspective) _scene.perspective = false;
    if (!identical(_scene.camera, held)) _scene.camera = held;
  }

  void _refuse(String why) {
    _problem = why;
    notifyListeners();
  }

  /// Ends it and puts the view back.
  void _close() {
    dispose();
    _scene
      ..perspective = _perspective
      ..camera = _camera;
  }

  @override
  void dispose() {
    model.removeListener(_changed);
    _scene.removeListener(_hold);
    super.dispose();
  }
}

/// Lets one sketch at a time be drawn over the 3D view of [drawing]. It
/// knows nothing about what the sketch is for: that gets it in the end.
class PartSketching extends ChangeNotifier {
  PartSketching(this.drawing);

  final CadViewController drawing;

  /// The one that is open, or null.
  PartSketch? get sketch => _sketch;
  PartSketch? _sketch;

  /// Whether what it is for is being changed by it now.
  bool get finishing => _finishing;
  bool _finishing = false;

  /// Opens [model] over [scene], which turns to look straight at it. [place]
  /// takes its coordinates to those of the drawing.
  ///
  /// [onFinish] is to use what is in [model] by then, and gives why it can't,
  /// or null. It isn't asked when nothing was changed, unless there is a
  /// [startHint]: see [PartSketch.startHint]. [onEnd] is told once the sketch
  /// is gone, and whether it was used.
  ///
  /// False when another one is open that can't be finished, or when this one
  /// would be out of shape, as in a stretched reference: then it is to be
  /// drawn elsewhere.
  bool start(
    SketchModel model, {
    required CadSceneController scene,
    required CadVec3 Function(double x, double y) place,
    required String? Function() onFinish,
    String? startHint,
    ValueChanged<bool>? onEnd,
  }) {
    if (!leave()) return false;
    final sketch = PartSketch._of(
      model,
      scene,
      place,
      onFinish: onFinish,
      startHint: startHint,
      onEnd: onEnd,
    );
    if (sketch == null) return false;
    _sketch = sketch;
    drawing
      ..beforeCommand = _beforeCommand
      ..addListener(_drawingChanged);
    notifyListeners();
    return true;
  }

  /// Uses the sketch and ends it. False when it can't be, which
  /// [PartSketch.problem] explains.
  bool finish() {
    final sketch = _sketch;
    if (sketch == null) return true;
    final used = sketch.model.dirty || sketch.startHint != null;
    if (used) {
      _finishing = true;
      final String? why;
      try {
        why = sketch._onFinish();
      } finally {
        _finishing = false;
      }
      if (why != null) {
        sketch._refuse(why);
        return false;
      }
    }
    _end(used);
    return true;
  }

  /// Makes room for something else: what was drawn is used, and nothing is
  /// made of a sketch with only construction lines, or none. False when it has to stay open.
  bool leave() {
    final sketch = _sketch;
    if (sketch == null) return true;
    if (!sketch.model.dirty &&
        sketch.model.sketch.curves.every((c) => c.construction)) {
      cancel();
      return true;
    }
    return finish();
  }

  /// Ends the sketch without using it.
  void cancel() => _end(false);

  void _end(bool used) {
    final sketch = _sketch;
    if (sketch == null) return;
    _sketch = null;
    _release();
    sketch._close();
    notifyListeners();
    sketch._onEnd?.call(used);
  }

  void _release() => drawing
    ..beforeCommand = null
    ..removeListener(_drawingChanged);

  @override
  void dispose() {
    if (_sketch case final sketch?) {
      _release();
      sketch.dispose();
      _sketch = null;
    }
    super.dispose();
  }

  // ---- Commands

  /// The sketch has tools of its own for the commands that draw and change
  /// objects in the same way.
  static SketchTool? _toolFor(String command) => switch (command) {
    'L' || 'LINE' => SketchTool.line,
    'REC' || 'RECTANG' || 'RECTANGLE' => SketchTool.rectangle,
    'C' || 'CIRCLE' => SketchTool.circle,
    'A' || 'ARC' => SketchTool.arc,
    'F' || 'FILLET' => SketchTool.fillet,
    'TR' || 'TRIM' => SketchTool.trim,
    'DIM' ||
    'DLI' ||
    'DIMLINEAR' ||
    'DAL' ||
    'DIMALIGNED' ||
    'DRA' ||
    'DIMRADIUS' ||
    'DDI' ||
    'DIMDIAMETER' ||
    'DAN' ||
    'DIMANGULAR' => SketchTool.dimension,
    _ => null,
  };

  /// Undo is the sketch's own, and so is drawing. Any other command is for
  /// the finished part, and doesn't start when that can't have the sketch.
  bool _beforeCommand(String name) {
    final m = _sketch!.model;
    if (_toolFor(name) case final tool?) {
      m.tool = tool;
      return true;
    }
    switch (name) {
      case 'U' || 'UNDO':
        m.undo();
      case 'REDO':
        m.redo();
      case 'E' || 'ERASE' || 'DEL' || 'DELETE':
        m.deleteSelected();
      default:
        return !leave();
    }
    return true;
  }

  void _drawingChanged() {
    if (_finishing) return;
    if (drawing.command != null) {
      // Something has started one by itself: likewise, but only once that
      // has let go of the drawing.
      scheduleMicrotask(() {
        if (_sketch != null && drawing.command != null && !leave()) {
          drawing.cancel();
        }
      });
    } else if (drawing.selection.isNotEmpty) {
      // Selecting everything means nothing here.
      drawing.clearSelection();
    }
  }
}
