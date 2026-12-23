import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/foundation.dart';

export 'package:dart_cad_viewer/dart_cad_viewer.dart' show partOutline;

/// A hole as its position and size, for editing.
class HoleSize {
  const HoleSize._(
    this.x,
    this.y,
    this.width,
    this.height, {
    required this.round,
    required this.resizable,
  });

  factory HoleSize.of(Loop loop) {
    if (loop.length == 2 && loop.every((v) => v.bulge.abs() == 1)) {
      final [a, b] = loop;
      final dx = b.x - a.x, dy = b.y - a.y;
      final d = math.sqrt(dx * dx + dy * dy);
      return HoleSize._(
        (a.x + b.x) / 2,
        (a.y + b.y) / 2,
        d,
        d,
        round: true,
        resizable: true,
      );
    }
    final b = CadBounds();
    for (final v in flattenLoop(loop)) {
      b.add(v.x, v.y);
    }
    return HoleSize._(
      (b.minX + b.maxX) / 2,
      (b.minY + b.maxY) / 2,
      b.width,
      b.height,
      round: false,
      resizable: loop.every((v) => v.bulge == 0),
    );
  }

  /// The middle, and the overall size.
  final double x, y, width, height;

  /// A circle, of diameter [width].
  final bool round;

  /// False for a shape with arcs, which stretching would distort.
  final bool resizable;

  /// [loop], which this is the size of, moved or stretched.
  Loop apply(Loop loop, {double? x, double? y, double? width, double? height}) {
    final w = width ?? this.width, h = height ?? this.height;
    if (!(w > 0) || !(h > 0)) {
      throw SheetMetalException('A hole must be larger than zero');
    }
    if (round) return circleLoop(x ?? this.x, y ?? this.y, w / 2);
    final sx = w / this.width, sy = h / this.height;
    return [
      for (final v in loop)
        CadPolylineVertex(
          (x ?? this.x) + (v.x - this.x) * sx,
          (y ?? this.y) + (v.y - this.y) * sy,
          bulge: v.bulge,
        ),
    ];
  }
}

/// A sheet metal part being edited, with its own undo.
class SheetMetalModel extends ChangeNotifier {
  SheetMetalModel(
    this._part, {
    this.units = CadUnits.millimeters,
    this._source,
  }) {
    _solve(_part);
  }

  /// The part a drawing keeps as [source]. Throws a [FormatException] or a
  /// [SheetMetalException].
  factory SheetMetalModel.from(PartSource source) =>
      SheetMetalModel(source.sheetMetal!, units: source.units, source: source);

  PartSource? _source;

  /// The part as a drawing keeps it, always with the same id.
  PartSource get source => _source = switch (_source) {
    null => PartSource.sheetMetal(_part, units: units),
    final s => s.copyWith(data: _part.toJson()),
  };

  /// Starts a plate from [entities] of a drawing in [units], 2 mm thick.
  /// Null when they hold no closed outline.
  static SheetMetalModel? fromEntities(
    Iterable<CadEntity> entities,
    CadUnits units,
  ) {
    final found = partOutline(entities);
    if (found == null) return null;
    // The part gets its own origin: drawings can be far from theirs, where
    // STL's single precision runs out.
    final origin = lowerLeft([found.outline]);
    return SheetMetalModel(
      SheetMetalPart(
        outline: movedLoop(found.outline, origin),
        holes: [for (final h in found.holes) movedLoop(h, origin)],
        thickness: 2 * unitsPerMm(units),
        // As nanoCAD has it.
        rule: const KFactorRule(0.4),
      ),
      units: units,
    );
  }

  /// Reads a part file. Throws a [FormatException] or a
  /// [SheetMetalException].
  factory SheetMetalModel.decode(Uint8List bytes) {
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not a sheet metal part');
    }
    final units = CadUnits.values.asNameMap()[json['units']];
    return SheetMetalModel(
      SheetMetalPart.fromJson(json['part']),
      units: units ?? CadUnits.millimeters,
    ).._saved = true;
  }

  Uint8List encode() =>
      utf8.encode(jsonEncode({'units': units.name, 'part': _part.toJson()}));

  final CadUnits units;

  SheetMetalPart _part;
  SheetMetalPart get part => _part;

  late FlatPattern _flat;
  FlatPattern get flat => _flat;

  /// Why the latest change was refused, in English, or null.
  String? get error => _error;
  String? _error;

  List<int> _selected = const [];

  /// Path of the flange being edited; empty for the base.
  List<int> get selected => _selected;
  set selected(List<int> path) {
    _selected = path;
    _hole = _form = null;
    _error = null;
    notifyListeners();
  }

  /// Holes in the selected piece, in its own coordinates: for a flange, X
  /// runs along the bend and Y away from it.
  List<Loop> get holes =>
      _selected.isEmpty ? _part.holes : _part.flangeAt(_selected).holes;

  /// Stamps and louvres in the selected piece, likewise.
  List<SheetForm> get forms =>
      _selected.isEmpty ? _part.forms : _part.flangeAt(_selected).forms;

  int? _hole, _form;

  /// Which of [holes] is being edited.
  int? get selectedHole => _hole;
  set selectedHole(int? i) {
    _hole = i;
    _form = null;
    _error = null;
    notifyListeners();
  }

  /// Which of [forms] is being edited.
  int? get selectedForm => _form;
  set selectedForm(int? i) {
    _form = i;
    _hole = null;
    _error = null;
    notifyListeners();
  }

  double _fold = 1;

  /// How far the part is folded in the view, 0 to 1.
  double get fold => _fold;
  set fold(double v) {
    _fold = v;
    notifyListeners();
  }

  final _undo = <SheetMetalPart>[];
  final _redo = <SheetMetalPart>[];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Whether closing would lose anything: a part starts unsaved, but
  /// nothing is lost until it has been worked on.
  bool get dirty =>
      !_saved && (_started || _undo.isNotEmpty || _redo.isNotEmpty);
  bool _saved = false;

  /// Drawn here, so that it is lost with the part.
  bool _started = false;

  void markSaved(SheetMetalPart part) {
    if (!identical(part, _part)) return;
    _saved = true;
    notifyListeners();
  }

  /// Works out [part], throwing when it can't be made.
  void _solve(SheetMetalPart part) {
    final tolerance = 0.05 * unitsPerMm(units);
    final flat = part.flatPattern(tolerance: tolerance);
    // Whether the walls of stamps fit only shows when they are built.
    if (flat.forms.isNotEmpty) part.mesh(tolerance: tolerance);
    _flat = flat;
  }

  /// Applies [change], or keeps the part and sets [error] when the result
  /// can't be made. Returns whether it was applied.
  bool change(SheetMetalPart Function(SheetMetalPart) change) {
    try {
      final next = change(_part).followProfile();
      _solve(next);
      _undo.add(_part);
      _redo.clear();
      _part = next;
      _error = null;
      _saved = false;
    } on SheetMetalException catch (e) {
      _error = e.message;
      notifyListeners();
      return false;
    }
    notifyListeners();
    return true;
  }

  /// Starts a plate of the outline in [sketch], or when it is an open run of
  /// lines a part folded along them, 100 mm wide. Either is 2 mm thick.
  /// Throws a [SheetMetalException] when it is neither.
  factory SheetMetalModel.fromSketch(Sketch sketch, CadUnits units) {
    final mm = unitsPerMm(units);
    if (sketch.isChain) {
      final part = foldSheet(sketch, width: 100 * mm, thickness: 2 * mm);
      return SheetMetalModel(part, units: units).._started = true;
    }
    // Any plate will do for the sketch to take the place of.
    final part = SheetMetalPart(
      outline: rectangleLoop(0, 0, mm, mm),
      thickness: 2 * mm,
    );
    return SheetMetalModel(part.withSketch(sketch), units: units)
      .._started = true;
  }

  /// The sketch of the selected piece, or a new one for it.
  Sketch get sketch => _part.sketchAt(_selected);

  /// Shapes the selected piece with [sketch]. False when it can't be, which
  /// [error] explains.
  bool applySketch(Sketch sketch) {
    final done = change((p) => p.withSketch(sketch, path: _selected));
    if (done) _hole = null;
    return done;
  }

  /// Folds the part from [sketch] in place of its profile. False when it
  /// can't be, which [error] explains.
  bool applyProfile(Sketch sketch) {
    final done = change((p) => p.withProfile(sketch: sketch));
    // The pieces may be others now.
    if (done) selected = const [];
    return done;
  }

  /// Adds a flange to an edge, 20 mm long or as long as its bend needs,
  /// and selects it.
  void addFlange(List<int> parent, int edge) {
    final mm = unitsPerMm(units);
    final length = math.max(20 * mm, 3 * (_part.radius + _part.thickness));
    _addFlange(parent, SheetFlange(edge: edge, length: length));
  }

  void _addFlange(List<int> parent, SheetFlange flange) {
    final index = parent.isEmpty
        ? _part.flanges.length
        : _part.flangeAt(parent).flanges.length;
    final done = change(
      (p) => flange.jog == null
          ? p.addFlange(flange, parent: parent)
          : p.addJog(flange, parent: parent),
    );
    if (done) selected = [...parent, index];
  }

  /// Folds the sheet back over itself at an edge, with a gap as wide as the
  /// sheet is thick, and selects the new flange.
  void addHem(List<int> parent, int edge) => _addFlange(
    parent,
    SheetFlange(
      edge: edge,
      length: math.max(10 * unitsPerMm(units), 4 * _part.thickness),
      angle: math.pi,
      radius: _part.thickness / 2,
    ),
  );

  /// Steps the sheet up along an edge, keeping the size of the part, and
  /// selects the piece beyond.
  void addJog(List<int> parent, int edge) {
    final mm = unitsPerMm(units);
    final piece = HoleSize.of(_part.outlineAt(parent));
    _addFlange(
      parent,
      SheetFlange(
        edge: edge,
        length: math.min(20 * mm, 0.3 * math.min(piece.width, piece.height)),
        jog: math.max(10 * mm, 1.5 * (2 * _part.radius + _part.thickness)),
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

  void joinCorner(SheetCorner corner, CornerJoint joint) =>
      change((p) => p.joinCorner(corner.first, joint));

  void _setHoles(SheetMetalPart Function(SheetMetalPart) change, int? select) {
    if (this.change(change)) selectedHole = select;
  }

  SheetMetalPart _withHoles(SheetMetalPart p, List<Loop> holes) =>
      _selected.isEmpty
      ? p.copyWith(holes: holes)
      : p.updateFlange(_selected, (f) => f.copyWith(holes: holes));

  /// Cuts a hole in the middle of the selected piece, 10 mm across or less
  /// where that doesn't fit, and selects it.
  void addHole({required bool round}) {
    final piece = HoleSize.of(_part.outlineAt(_selected));
    final d = math.min(
      10 * unitsPerMm(units),
      0.4 * math.min(piece.width, piece.height),
    );
    final hole = round
        ? circleLoop(piece.x, piece.y, d / 2)
        : rectangleLoop(piece.x - d / 2, piece.y - d / 2, d, d);
    _setHoles((p) => _withHoles(p, [...holes, hole]), holes.length);
  }

  /// Moves or resizes the selected hole.
  void updateHole({double? x, double? y, double? width, double? height}) {
    final i = _hole;
    if (i == null) return;
    _setHoles((p) {
      final hole = holes[i];
      final next = HoleSize.of(hole)
          .apply(hole, x: x, y: y, width: width, height: height);
      return _withHoles(p, [
        for (final (j, h) in holes.indexed) j == i ? next : h,
      ]);
    }, i);
  }

  void deleteHole() {
    final i = _hole;
    if (i == null) return;
    _setHoles((p) => _withHoles(p, [...holes]..removeAt(i)), null);
  }

  SheetMetalPart _withForms(SheetMetalPart p, List<SheetForm> forms) =>
      _selected.isEmpty
      ? p.copyWith(forms: forms)
      : p.updateFlange(_selected, (f) => f.copyWith(forms: forms));

  void _setForms(SheetMetalPart Function(SheetMetalPart) change, int? select) {
    if (this.change(change)) selectedForm = select;
  }

  /// Bends that suit a new stamp or louvre: 5 mm out at 60 degrees, or
  /// further where the sheet needs it.
  OffsetBend get _wall {
    const angle = math.pi / 3;
    final bends = 2 * _part.radius + _part.thickness;
    return OffsetBend(
      height: math.max(5 * unitsPerMm(units), 0.75 * bends),
      angle: angle,
      radius: _part.radius,
      thickness: _part.thickness,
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
    final piece = HoleSize.of(_part.outlineAt(_selected));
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
    _setForms((p) => _withForms(p, [...forms, stamp]), forms.length);
  }

  /// Presses a ventilation slot into the middle of the selected piece, and
  /// selects it.
  void addLouvre() {
    final piece = HoleSize.of(_part.outlineAt(_selected));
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
    _setForms((p) => _withForms(p, [...forms, louvre]), forms.length);
  }

  /// Makes the selected hole, of any shape, the outline of a stamp.
  void stampHole() {
    final i = _hole;
    if (i == null) return;
    final stamp = _stamp(holes[i]);
    final at = forms.length;
    _setForms(
      (p) =>
          _withForms(_withHoles(p, [...holes]..removeAt(i)), [...forms, stamp]),
      at,
    );
  }

  /// Applies [f] to the selected stamp or louvre.
  void updateForm(SheetForm Function(SheetForm) f) {
    final i = _form;
    if (i == null) return;
    change(
      (p) => _withForms(p, [
        for (final (j, g) in forms.indexed) j == i ? f(g) : g,
      ]),
    );
  }

  void deleteForm() {
    final i = _form;
    if (i == null) return;
    _setForms((p) => _withForms(p, [...forms]..removeAt(i)), null);
  }

  void updateSelected(SheetFlange Function(SheetFlange) f) =>
      change((p) => p.updateFlange(_selected, f));

  void deleteSelected() {
    final path = _selected;
    if (path.isEmpty) return;
    _selected = const [];
    _hole = _form = null;
    change((p) => p.removeFlange(path));
  }

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void _step(List<SheetMetalPart> from, List<SheetMetalPart> to) {
    if (from.isEmpty) return;
    to.add(_part);
    _part = from.removeLast();
    _solve(_part);
    // The flange may not exist in that state, or be another one.
    _selected = const [];
    _hole = _form = null;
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

    visit(_part.flanges, const []);
    return out;
  }

  TriMesh mesh({double? fold}) =>
      _part.mesh(fold: fold ?? _fold, tolerance: 0.05 * unitsPerMm(units));

  List<SheetEdge> edges() => _part.edges(fold: _fold);

  /// The folded part for a 3D printer or another CAD program, in mm.
  Uint8List encodeStlFile() =>
      encodeStl(mesh(fold: 1), scale: 1 / unitsPerMm(units));
}
