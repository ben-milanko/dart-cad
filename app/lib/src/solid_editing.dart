import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'part_in_place.dart';
import 'parts.dart';
import 'part_sketch.dart';
import 'sketch_model.dart';
import 'solid_model.dart';
import 'solids_panel.dart';

/// Changes solids where they stand in the drawing: a click selects a solid
/// and its face, then its edges can be picked.
class SolidEditing extends PartInPlace<SolidModel> {
  SolidEditing(
    super.sketching, {
    required super.turn,
    required super.label,
    required this.onOther,
  });

  /// Told of a double-click on another part, by the references it is inside
  /// of and its own.
  final ValueChanged<List<CadInsert>> onOther;

  /// Outlines selected in the drawing, to make solids from.
  SolidSketch? sketch;

  /// Starts on [model]: on the reference [part], or on new solids when that
  /// is null. False when the view or the drawing can't have them.
  bool open(
    SolidModel model, {
    CadInsert? part,
    List<CadInsert> inside = const [],
    SolidSketch? sketch,
  }) {
    if (!keepsParts(drawing.drawing)) return false;
    // What is wrong with the sketch shows on it.
    if (!sketching.leave()) return true;
    if (!start(model, part, inside, empty: model.solids.isEmpty)) return false;
    this.sketch = sketch;
    return true;
  }

  @override
  PartSource sourceOf(SolidModel m) => m.source;
  @override
  Object versionOf(SolidModel m) => m.version;
  @override
  void adopt(SolidModel m, PartSource source, {String? error}) =>
      m.adopt(source, error: error);
  @override
  void saved(SolidModel m) => m.markSaved(m.solids);

  // ---- Its sketches

  /// Opens [sketch] over the 3D view, drawn in [frame] of the solids. False
  /// when it has to be drawn elsewhere. See [PartSketching.start].
  bool startSketch(
    SketchModel sketch,
    Frame3 frame, {
    required String? Function() onFinish,
    String? startHint,
  }) => sketching.start(
    sketch,
    scene: scene,
    // Before there are any solids, on the ground of the drawing.
    place: (x, y) => place == null ? frame.at(x, y) : inDrawing(frame.at(x, y)),
    onFinish: onFinish,
    startHint: startHint,
  );

  // ---- What is picked

  /// Its edges that are picked, by their number in [SolidModel.edges].
  final _picked = ValueNotifier<Set<int>>(const {});
  late final EdgePicks edges = (changes: _picked, picked: () => _picked.value);

  int? _over;

  int? _face;

  /// The flat face of the selected solid that was clicked, which can be
  /// sketched on.
  int? get face => _face;

  /// The same as the drawing has it. Null in a part inside of another.
  PartFace? get pickedFace {
    final face = _face, solid = model?.selected?.firstOrNull;
    if (face == null || solid == null || path.length != 1) return null;
    final placed = PlacedDesign.of(drawing.drawing, path.single);
    return placed is PlacedSolids ? PartFace(placed, solid, face) : null;
  }

  /// The solid that [_lines] are the edges of, and that the picks are on.
  SolidFeature? _linesOf;
  List<List<CadVec3>> _lines = const [];
  int? _selected;

  /// The edges that can be picked, in the part.
  List<List<CadVec3>> _edgeLines() {
    final m = model!;
    final edges = m.edges;
    final on = edges.isEmpty ? null : m.shown[m.selected!.single];
    if (!identical(on, _linesOf)) {
      _linesOf = on;
      _lines = [for (final e in edges) m.lineOf(e)];
      _over = null;
      _picked.value = const {};
    }
    return _lines;
  }

  List<CadVec3> _seen(List<CadVec3> line) => [
    for (final p in line) inDrawing(p),
  ];

  @override
  void changed() => _face = null;

  @override
  void forget() {
    _face = _over = _selected = null;
    _linesOf = null;
    _lines = const [];
    _picked.value = const {};
    sketch = null;
  }

  @override
  void dispose() {
    super.dispose();
    _picked.dispose();
  }

  static const _faceColor = 0x64B5F6;

  @override
  List<CadSceneMark> marks() {
    final m = model!, path = m.selected;
    final on = path?.length == 1 ? path!.single : null;
    if (on != _selected) {
      _selected = on;
      _face = null;
    }
    final own = _edgeLines();
    CadSceneMark lines(
      Iterable<List<CadVec3>> rows,
      int width, {
      bool through = true,
    }) => CadSceneMark(
      lines: [
        for (final row in rows.map(_seen))
          for (var i = 1; i < row.length; i++) ...[row[i - 1], row[i]],
      ],
      color: PartInPlace.picked,
      lineWidth: width,
      through: through,
    );
    return [
      if (on != null && _face != null)
        CadSceneMark(
          triangles: [for (final p in m.trianglesOf(on, _face!)) inDrawing(p)],
          color: _faceColor,
        ),
      // What a step cut away or is inside of the rest shows through that.
      if (path != null)
        lines(own.isEmpty ? m.linesAt(path) : own, 2, through: path.length > 1),
      if (_over case final e? when !_picked.value.contains(e))
        lines([own[e]], 3),
      if (_picked.value.isNotEmpty)
        lines([for (final e in _picked.value) own[e]], 5),
    ];
  }

  // ---- The pointer and the keys

  @override
  CadSceneTool get tool => _SolidTool(this);

  int? _edgeAt(Offset at) =>
      lineAt([for (final l in _edgeLines()) _seen(l)], at);

  void _hover(Offset? at) {
    final over = at == null || place == null || model!.pending != null
        ? null
        : _edgeAt(at);
    if (over == _over) return;
    _over = over;
    mark();
  }

  (int, int)? _faceAt(Offset at) {
    final hit = scene.pick(at);
    if (hit == null || !isOnPart(hit.place)) return null;
    return model!.faceNear(inPart(hit.point));
  }

  void _tap(Offset at) {
    final m = model!;
    if (place == null) return;
    if (m.pending != null) {
      if (_faceAt(at) case (final solid, _)?) {
        m.combineWith(solid);
      } else {
        m.pending = null;
      }
      return;
    }
    if (_edgeAt(at) case final e?) {
      final now = {..._picked.value};
      if (!now.remove(e)) now.add(e);
      _picked.value = now;
      mark();
      return;
    }
    _select(_faceAt(at));
  }

  void _select((int, int)? at) {
    final m = model!;
    m.selected = at == null ? null : [at.$1];
    if (at case (final solid, final face)?
        when m.shown[solid].sketchOn(face) != null) {
      _face = face;
    } else {
      _face = null;
    }
    mark();
    notifyListeners();
  }

  void _doubleTap(Offset at) {
    final other = scene.pick(at)?.place;
    if (other != null && !isOnPart(other)) onOther(other.path);
  }

  /// Selects the solid at [at] for a menu about it. Edges picked on it stay
  /// picked.
  void pickForMenu(Offset at) {
    final m = model;
    if (m == null || place == null) return;
    final found = _faceAt(at);
    if (m.pending != null || m.selected?.firstOrNull != found?.$1) {
      _select(found);
    }
  }

  @override
  bool handleKey(KeyEvent e) {
    final m = model;
    if (m == null || isSketched || e is KeyUpEvent) return false;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.escape:
        if (m.pending != null) {
          m.pending = null;
        } else if (_picked.value.isNotEmpty) {
          _picked.value = const {};
          mark();
        } else if (m.selected != null) {
          m.selected = null;
        } else {
          close();
        }
        return true;
      case LogicalKeyboardKey.delete || LogicalKeyboardKey.backspace:
        m.deleteSelected();
        return true;
      default:
        return false;
    }
  }
}

class _SolidTool extends CadSceneTool {
  const _SolidTool(this.editing);

  final SolidEditing editing;

  @override
  void tap(Offset at) => editing._tap(at);

  @override
  void doubleTap(Offset at) => editing._doubleTap(at);

  @override
  void hover(Offset? at) => editing._hover(at);
}
