import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';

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

/// The closed outlines drawn by [entities], loose lines and arcs that meet
/// end to end included: the largest, and those inside it. Null when there
/// is none.
({Loop outline, List<Loop> holes})? partOutline(Iterable<CadEntity> entities) {
  final loops = <Loop>[];
  var open = <CadEntity>[];
  for (final e in entities) {
    final loop = loopFromEntity(e);
    loop == null ? open.add(e) : loops.add(loop);
  }
  while (open.length > 1) {
    final joined = joinEntities(open);
    if (joined == null) {
      open = open.sublist(1);
      continue;
    }
    final (line, used) = joined;
    final loop = loopFromEntity(line);
    if (loop != null) loops.add(loop);
    final gone = Set<CadEntity>.identity()..addAll(used);
    open = [
      for (final e in open)
        if (!gone.contains(e)) e,
    ];
  }
  if (loops.isEmpty) return null;
  loops.sort((a, b) => loopArea(b).abs().compareTo(loopArea(a).abs()));
  final outline = loops.first;
  final flat = flattenLoop(outline);
  return (
    outline: outline,
    holes: [
      for (final h in loops.skip(1))
        if (loopContains(flat, h.first.x, h.first.y)) h,
    ],
  );
}

/// A sheet metal part being edited, with its own undo.
class SheetMetalModel extends ChangeNotifier {
  SheetMetalModel(this._part, {this.units = CadUnits.millimeters}) {
    _solve(_part);
  }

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
    var x = double.infinity, y = double.infinity;
    for (final v in found.outline) {
      x = math.min(x, v.x);
      y = math.min(y, v.y);
    }
    Loop moved(Loop loop) => [
      for (final v in loop) CadPolylineVertex(v.x - x, v.y - y, bulge: v.bulge),
    ];
    return SheetMetalModel(
      SheetMetalPart(
        outline: moved(found.outline),
        holes: [for (final h in found.holes) moved(h)],
        thickness: 2 * unitsPerMm(units),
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

  /// Path of the flange being edited; empty for none.
  List<int> get selected => _selected;
  set selected(List<int> path) {
    _selected = path;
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
  bool get dirty => !_saved && (_undo.isNotEmpty || _redo.isNotEmpty);
  bool _saved = false;

  void markSaved(SheetMetalPart part) {
    if (!identical(part, _part)) return;
    _saved = true;
    notifyListeners();
  }

  /// Works out [part], throwing when it can't be made.
  void _solve(SheetMetalPart part) =>
      _flat = part.flatPattern(tolerance: 0.05 * unitsPerMm(units));

  /// Applies [change], or keeps the part and sets [error] when the result
  /// can't be made. Returns whether it was applied.
  bool change(SheetMetalPart Function(SheetMetalPart) change) {
    try {
      final next = change(_part);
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

  /// Adds a flange to an edge, 20 mm long or as long as its bend needs,
  /// and selects it.
  void addFlange(List<int> parent, int edge) {
    final mm = unitsPerMm(units);
    final length = math.max(20 * mm, 3 * (_part.radius + _part.thickness));
    final index = parent.isEmpty
        ? _part.flanges.length
        : _part.flangeAt(parent).flanges.length;
    final done = change(
      (p) => p.addFlange(
        SheetFlange(edge: edge, length: length),
        parent: parent,
      ),
    );
    if (done) selected = [...parent, index];
  }

  void updateSelected(SheetFlange Function(SheetFlange) f) =>
      change((p) => p.updateFlange(_selected, f));

  void deleteSelected() {
    final path = _selected;
    if (path.isEmpty) return;
    _selected = const [];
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
