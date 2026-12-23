import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:flutter/foundation.dart';

import 'named_sizes.dart';

/// What a click in a sketch does.
enum SketchTool {
  select,
  line,
  rectangle,
  circle,
  arc,
  fillet,
  trim,
  dimension,
}

/// Why a constraint was turned down.
enum SketchRefusal {
  /// It can't be true together with the others.
  conflict,

  /// The others already make it so.
  needless,
}

/// A place in a sketch that the pointer was drawn to.
class SketchSnap {
  const SketchSnap(
    this.x,
    this.y, {
    this.point,
    this.curve,
    this.horizontal = false,
    this.vertical = false,
  });

  final double x, y;

  /// The point there, or else a curve it is on.
  final int? point, curve;

  /// In line with where the last line started.
  final bool horizontal, vertical;
}

/// A sketch being edited, with its own undo. Only sketches whose
/// constraints all hold are kept.
class SketchModel extends ChangeNotifier with NamedSizes {
  SketchModel(
    Sketch sketch, {
    this.unitsPerMm = 1,
    this._parameters = Parameters.none,
  }) : _solution = sketch.solve() {
    _sketch = _solution.sketch;
  }

  final double unitsPerMm;

  Parameters _parameters;

  /// The named sizes of the part it is for, and those added here.
  @override
  Parameters get parameters => _parameters;

  /// Formulas elsewhere in the part would not follow.
  @override
  bool get canRename => false;

  @override
  bool renameParameter(String from, String to) =>
      throw UnsupportedError('Names are changed in the part');

  @override
  void refuse(String why) {
    error = why;
    notifyListeners();
  }

  @override
  bool applyParameters(Parameters next) {
    final Sketch s;
    try {
      next.checkFor(_sketch.formulas, before: _parameters);
      s = _sketch.recalculated(next);
    } on FormulaException catch (e) {
      refuse(e.message);
      return false;
    } on SketchException catch (e) {
      refuse(e.message);
      return false;
    }
    return _apply(s, parameters: next);
  }

  /// Calculates dimension [id] from what was typed. A new name can come with
  /// it, as in `flange = width / 2`.
  bool setFormula(int id, String typed) {
    try {
      final (formula, names) = _parameters.typed(typed);
      var value = names.evaluate(formula);
      if (_sketch.constraint(id).rule == SketchRule.angle) {
        value *= math.pi / 180;
      }
      final next = Formula.isNumber(formula)
          ? _sketch.setValue(id, value)
          : _sketch.setFormula(id, formula, value);
      return _apply(next.keepingLengths(_sketch), parameters: names);
    } on FormulaException catch (e) {
      refuse(e.message);
    } on SketchException catch (e) {
      refuse(e.message);
    }
    return false;
  }

  late Sketch _sketch;
  Sketch get sketch => _sketch;

  SketchSolution _solution;

  /// How many sizes and places are still open, and what can move.
  int get freedom => _solution.freedom;
  Set<int> get loose => _solution.loose;

  /// Why the last change was refused: one of the two, or neither.
  SketchRefusal? refusal;
  @override
  String? error;

  final _undo = <(Sketch, Parameters)>[], _redo = <(Sketch, Parameters)>[];
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// Whether leaving would lose anything.
  bool get dirty => canUndo;

  SketchTool _tool = SketchTool.select;
  SketchTool get tool => _tool;
  set tool(SketchTool t) {
    _tool = t;
    _clearPending();
    _selected.clear();
    notifyListeners();
  }

  final _selected = <int>{};

  /// Points, curves and constraints.
  Set<int> get selected => _selected;

  /// Where the shape being drawn has been clicked so far, and what the
  /// dimension being made is about.
  final pending = <SketchSnap>[];
  final measured = <int>[];

  void _clearPending() {
    pending.clear();
    measured.clear();
    refusal = null;
    error = null;
  }

  /// Ends what is being drawn, or else goes back to selecting, or clears
  /// the selection. False when there was nothing to end.
  bool cancel() {
    if (pending.isEmpty && measured.isEmpty) {
      if (_tool == SketchTool.select && _selected.isEmpty) return false;
      _tool = SketchTool.select;
      _selected.clear();
    }
    _clearPending();
    notifyListeners();
    return true;
  }

  void select(int? id, {bool add = false}) {
    refusal = null;
    error = null;
    if (!add) _selected.clear();
    if (id != null && !_selected.remove(id)) _selected.add(id);
    notifyListeners();
  }

  /// Solves [next] and keeps it, or says why not. With [added], it must
  /// have needed that constraint. Returns whether it was kept.
  bool _apply(Sketch next, {int? added, Parameters? parameters}) {
    refusal = null;
    error = null;
    final s = next.solve();
    if (!s.solved || added != null && s.redundant.contains(added)) {
      refusal = s.solved ? SketchRefusal.needless : SketchRefusal.conflict;
      notifyListeners();
      return false;
    }
    _undo.add((_sketch, _parameters));
    _parameters = parameters ?? _parameters;
    _redo.clear();
    _show(s);
    return true;
  }

  void _show(SketchSolution s) {
    _solution = s;
    _sketch = s.sketch;
    _selected.removeWhere((i) => !_exists(i));
    notifyListeners();
  }

  bool _exists(int i) =>
      _sketch.hasPoint(i) || _sketch.hasCurve(i) || _sketch.hasConstraint(i);

  void undo() => _step(_undo, _redo);
  void redo() => _step(_redo, _undo);

  void _step(List<(Sketch, Parameters)> from, List<(Sketch, Parameters)> to) {
    if (from.isEmpty) return;
    to.add((_sketch, _parameters));
    _clearPending();
    final (sketch, parameters) = from.removeLast();
    _parameters = parameters;
    _show(sketch.solve());
  }

  // --- finding things ---

  /// The point at [x], [y], within [reach], or else the curve.
  int? hit(double x, double y, double reach) =>
      _nearestPoint(x, y, reach) ?? _nearestCurve(x, y, reach)?.$1;

  int? _nearestPoint(double x, double y, double reach) {
    int? best;
    var least = reach;
    for (final p in _sketch.points) {
      final d = _length(p.x - x, p.y - y);
      if (d < least) (best, least) = (p.id, d);
    }
    return best;
  }

  /// The nearest curve, and the place on it. The frame's sides give way to
  /// what is drawn along them.
  (int, double, double)? _nearestCurve(double x, double y, double reach) {
    (int, double, double)? best;
    var least = reach;
    final frame = _sketch.frameLines.toSet();
    for (final c in [
      for (final c in _sketch.curves)
        if (!frame.contains(c.id)) c,
      for (final i in _sketch.frameLines) _sketch.curve(i),
    ]) {
      final (px, py) = nearestOn(_sketch, c, x, y);
      final d = _length(px - x, py - y);
      if (d < least) (best, least) = ((c.id, px, py), d);
    }
    return best;
  }

  /// The curve that a click at [x], [y] would trim.
  int? trimAt(double x, double y, double reach) {
    final id = _nearestCurve(x, y, reach)?.$1;
    return _sketch.frameLines.contains(id) ? null : id;
  }

  /// The place on [c] nearest to [x], [y].
  static (double, double) nearestOn(
    Sketch s,
    SketchCurve c,
    double x,
    double y,
  ) {
    switch (c) {
      case SketchLine():
        final a = s.point(c.start), b = s.point(c.end);
        final dx = b.x - a.x, dy = b.y - a.y;
        final l = dx * dx + dy * dy;
        final t = l == 0
            ? 0.0
            : (((x - a.x) * dx + (y - a.y) * dy) / l).clamp(0.0, 1.0);
        return (a.x + dx * t, a.y + dy * t);
      case SketchRound():
        final o = s.point(c.center);
        final r = s.radiusOf(c.id);
        final dx = x - o.x, dy = y - o.y;
        final l = _length(dx, dy);
        if (c is SketchArc) {
          final a = s.point(c.start), b = s.point(c.end);
          final turn =
              (math.atan2(dy, dx) - math.atan2(a.y - o.y, a.x - o.x)) %
              (2 * math.pi);
          if (turn > s.sweepOf(c.id)) {
            final first = _length(a.x - x, a.y - y);
            return first < _length(b.x - x, b.y - y) ? (a.x, a.y) : (b.x, b.y);
          }
        }
        return l == 0 ? (o.x + r, o.y) : (o.x + dx / l * r, o.y + dy / l * r);
    }
  }

  static double _length(double x, double y) => math.sqrt(x * x + y * y);

  /// Where a click at [x], [y] would go while drawing: onto a point or
  /// curve within [reach], or level or square with where the line started.
  SketchSnap snap(double x, double y, double reach) {
    final point = _nearestPoint(x, y, reach);
    final from = _tool == SketchTool.line ? pending.firstOrNull : null;
    if (point != null) {
      final p = _sketch.point(point);
      final level = from != null && (p.y - from.y).abs() < reach;
      return SketchSnap(
        p.x,
        p.y,
        point: point,
        horizontal: level,
        vertical: from != null && !level && (p.x - from.x).abs() < reach,
      );
    }
    final onCurve = _tool == SketchTool.arc && pending.length == 2
        ? null
        : _nearestCurve(x, y, reach);
    final horizontal = from != null && (y - from.y).abs() < reach;
    final vertical = from != null && !horizontal && (x - from.x).abs() < reach;
    if (onCurve case (final id, final cx, final cy)?) {
      return SketchSnap(
        vertical ? from.x : cx,
        horizontal ? from.y : cy,
        curve: id,
        horizontal: horizontal,
        vertical: vertical,
      );
    }
    // Elsewhere it goes to whole millimetres, or as near to them as the
    // pointer can tell apart.
    if (_tool == SketchTool.circle && pending.isNotEmpty) {
      final o = pending.first, r = _length(x - o.x, y - o.y);
      final k = r == 0 ? 1.0 : _round(r, reach) / r;
      return SketchSnap(o.x + (x - o.x) * k, o.y + (y - o.y) * k);
    }
    return SketchSnap(
      vertical ? from.x : _round(x, reach),
      horizontal ? from.y : _round(y, reach),
      horizontal: horizontal,
      vertical: vertical,
    );
  }

  /// [v] to the nearest of the steps of 1, 2 or 5 that are less than half of
  /// [reach] apart.
  static double _round(double v, double reach) {
    final least = reach / 2;
    final power = (math.log(least) / math.ln10).floor();
    final ten = math.pow(10.0, power.abs()).toDouble();
    final unit = power < 0 ? 1 / ten : ten;
    final many = [
      5,
      2,
      1,
    ].firstWhere((m) => m * unit <= least, orElse: () => 1);
    final n = (v / (many * unit)).roundToDouble() * many;
    return power < 0 ? n / ten : n * ten;
  }

  // --- drawing ---

  /// A click with the present tool.
  void tap(double x, double y, double reach, {bool add = false}) {
    refusal = null;
    error = null;
    switch (_tool) {
      case SketchTool.select:
        select(hit(x, y, reach), add: add);
      case SketchTool.dimension:
        _tapDimension(x, y, reach);
      case SketchTool.fillet:
        _fillet(_nearestPoint(x, y, reach));
      case SketchTool.trim:
        if (trimAt(x, y, reach) case final id?) {
          _apply(_sketch.trim(id, x, y));
        } else {
          notifyListeners();
        }
      default:
        pending.add(snap(x, y, reach));
        _draw();
    }
  }

  /// [s] with a point at [at], which is on what it was drawn to.
  (Sketch, int) _place(Sketch s, SketchSnap at) {
    if (at.point case final p?) return (s, p);
    final (next, p) = s.addPoint(at.x, at.y);
    return (_maybe(next, SketchRule.coincident, [p, ?at.curve]), p);
  }

  /// [s] with a constraint that suits, unless it is one too many.
  Sketch _maybe(Sketch s, SketchRule rule, List<int> of) {
    final next = s.constrain(rule, of);
    if (next == null) return s;
    final r = next.$1.solve();
    return r.solved && !r.redundant.contains(next.$2) ? next.$1 : s;
  }

  void _draw() {
    final need = _tool == SketchTool.arc ? 3 : 2;
    if (pending.length < need) {
      notifyListeners();
      return;
    }
    final at = [...pending];
    pending.clear();
    final small = 1e-6 * math.max(_sketch.size, unitsPerMm);
    final (a, b) = (at[0], at[1]);
    final dx = b.x - a.x, dy = b.y - a.y;
    if (_length(dx, dy) < small ||
        _tool == SketchTool.rectangle &&
            (dx.abs() < small || dy.abs() < small)) {
      pending.add(a);
      notifyListeners();
      return;
    }
    switch (_tool) {
      case SketchTool.line:
        var (s, p) = _place(_sketch, a);
        final int q, line;
        (s, q) = _place(s, b);
        (s, line) = s.addLine(p, q);
        if (b.horizontal) s = _maybe(s, SketchRule.horizontal, [line]);
        if (b.vertical) s = _maybe(s, SketchRule.vertical, [line]);
        // The next line goes on from here, unless this one ended at another,
        // as when it closed a shape.
        final met = _sketch.curves.any((c) => c.points.contains(b.point));
        if (_apply(s) && !met) {
          final e = _sketch.point(q);
          pending.add(SketchSnap(e.x, e.y, point: q));
        }
      case SketchTool.rectangle:
        var (s, p) = _place(_sketch, a);
        final int q, r, t;
        (s, q) = s.addPoint(b.x, a.y);
        (s, r) = _place(s, b);
        (s, t) = s.addPoint(a.x, b.y);
        for (final (i, (from, to)) in [
          (p, q),
          (q, r),
          (r, t),
          (t, p),
        ].indexed) {
          final int line;
          (s, line) = s.addLine(from, to);
          s = _maybe(
            s,
            i.isEven ? SketchRule.horizontal : SketchRule.vertical,
            [line],
          );
        }
        _apply(s);
      case SketchTool.circle:
        var (s, c) = _place(_sketch, a);
        final int circle;
        (s, circle) = s.addCircle(c, _length(dx, dy));
        if (b.point case final p?) {
          s = _maybe(s, SketchRule.coincident, [p, circle]);
        } else if (b.curve case final curve?) {
          s = _maybe(s, SketchRule.tangent, [curve, circle]);
        }
        _apply(s);
      default:
        final m = at[2];
        final cross = dx * (m.y - a.y) - dy * (m.x - a.x);
        if (cross.abs() < small * _length(dx, dy)) {
          pending.addAll([a, b]);
          break;
        }
        // The centre is as far from all three.
        final l = dx * dx + dy * dy;
        final mx = m.x - a.x, my = m.y - a.y, n = mx * mx + my * my;
        final cx = a.x + (my * l - dy * n) / (2 * cross);
        final cy = a.y + (dx * n - mx * l) / (2 * cross);
        var (s, p) = _place(_sketch, a);
        final int q, c, arc;
        (s, q) = _place(s, b);
        (s, c) = s.addPoint(cx, cy);
        // Counter-clockwise from the start when the arc is to the right.
        (s, arc) = cross < 0 ? s.addArc(c, p, q) : s.addArc(c, q, p);
        if (m.point case final on?) {
          s = _maybe(s, SketchRule.coincident, [on, arc]);
        }
        _apply(s);
    }
    notifyListeners();
  }

  void _fillet(int? corner) {
    if (corner == null) {
      notifyListeners();
      return;
    }
    // As much as fits, and no more than 5 mm.
    var shortest = double.infinity;
    for (final c in _sketch.curves) {
      if (c is! SketchLine || !c.ends.contains(corner)) continue;
      final a = _sketch.point(c.start), b = _sketch.point(c.end);
      shortest = math.min(shortest, _length(b.x - a.x, b.y - a.y));
    }
    try {
      final (s, arc) = _sketch.fillet(
        corner,
        math.min(5 * unitsPerMm, 0.25 * shortest),
      );
      if (!_apply(s)) return;
      final size = _sketch.constraints.lastWhere(
        (c) => c.rule == SketchRule.radius && c.of[0] == arc,
      );
      select(size.id);
    } on SketchException catch (e) {
      error = e.message;
      notifyListeners();
    }
  }

  // --- constraints ---

  static const _pairwise = {
    SketchRule.parallel,
    SketchRule.equal,
    SketchRule.collinear,
    SketchRule.concentric,
  };
  static const _each = {
    SketchRule.horizontal,
    SketchRule.vertical,
    SketchRule.fixed,
  };

  /// The groups of selected things [rule] would go between: with more than
  /// it takes, the first with each of the rest, or each alone.
  List<List<int>> _groups(SketchRule rule) {
    final all = [
      for (final i in _selected)
        if (!_sketch.hasConstraint(i)) i,
    ];
    if (all.isEmpty) return const [];
    if (_sketch.constrain(rule, all) != null) return [all];
    final groups = _pairwise.contains(rule)
        ? [
            for (final i in all.skip(1)) [all.first, i],
          ]
        : _each.contains(rule)
        ? [
            for (final i in all) [i],
          ]
        : const <List<int>>[];
    return groups.every((g) => _sketch.constrain(rule, g) != null)
        ? groups
        : const [];
  }

  /// Whether [rule] can hold between what is selected.
  bool canConstrain(SketchRule rule) => _groups(rule).isNotEmpty;

  /// Holds [rule] between what is selected. Of several, those that say
  /// nothing new are left out.
  void constrain(SketchRule rule) {
    final groups = _groups(rule);
    if (groups.isEmpty) return;
    if (groups.length == 1) {
      final (s, id) = _sketch.constrain(rule, groups.single)!;
      if (_apply(s, added: id)) select(null);
      return;
    }
    var s = _sketch;
    for (final g in groups) {
      s = _maybe(s, rule, g);
    }
    if (identical(s, _sketch)) {
      refusal = SketchRefusal.needless;
      notifyListeners();
    } else if (_apply(s)) {
      select(null);
    }
  }

  /// Makes the selected curves construction, or part of the outline if they
  /// all are construction.
  void toggleConstruction() {
    final curves = [
      for (final i in _selected)
        if (_sketch.hasCurve(i)) i,
    ];
    if (curves.isEmpty) return;
    final on = curves.any((i) => !_sketch.curve(i).construction);
    var s = _sketch;
    for (final i in curves) {
      s = s.setConstruction(i, on);
    }
    _apply(s);
  }

  void deleteSelected() {
    if (_selected.isEmpty) return;
    final gone = {..._selected};
    _selected.clear();
    _apply(_sketch.remove(gone));
  }

  void remove(int id) => _apply(_sketch.remove({id}));

  /// Gives a dimension another size; angles in radians.
  void setValue(int id, double value) {
    try {
      _apply(_sketch.setValue(id, value).keepingLengths(_sketch));
    } on SketchException catch (e) {
      error = e.message;
      notifyListeners();
    }
  }

  // --- dimensions ---

  void _tapDimension(double x, double y, double reach) {
    final on = hit(x, y, reach);
    if (on != null && measured.length < 2 && !measured.contains(on)) {
      measured.add(on);
      // Two things that have no size between them: start with the second.
      if (measured.length == 2 && dimensionAt(x, y) == null) {
        measured.removeAt(0);
      }
      notifyListeners();
      return;
    }
    final made = dimensionAt(x, y);
    if (made == null) {
      measured.clear();
      notifyListeners();
      return;
    }
    measured.clear();
    if (_apply(made.$1, added: made.$2)) select(made.$2);
  }

  /// The dimension of what is [measured] with its text at [x], [y], in a
  /// sketch of its own that isn't solved.
  (Sketch, int)? dimensionAt(double x, double y) {
    final s = _sketch;
    if (measured.isEmpty) return null;
    final first = measured.first;
    (Sketch, int)? make(SketchRule rule, List<int> of) =>
        s.constrain(rule, of, label: (x, y));

    /// Between two points: level, upright or straight across, as the text
    /// is beside, over or along them.
    (Sketch, int)? between(int p, int q, [int? line]) {
      final a = s.point(p), b = s.point(q);
      final dx = (b.x - a.x).abs(), dy = (b.y - a.y).abs();
      final flat = 1e-9 * math.max(s.size, 1);
      if (dx > flat && dy > flat) {
        final overX = x > math.min(a.x, b.x) && x < math.max(a.x, b.x);
        final overY = y > math.min(a.y, b.y) && y < math.max(a.y, b.y);
        if (overX && !overY) return make(SketchRule.distanceX, [p, q]);
        if (overY && !overX) return make(SketchRule.distanceY, [p, q]);
      }
      return make(SketchRule.distance, line == null ? [p, q] : [line]);
    }

    if (measured.length == 1) {
      if (!s.hasCurve(first)) return null;
      return switch (s.curve(first)) {
        SketchLine(:final start, :final end) => between(start, end, first),
        SketchCircle() => make(SketchRule.diameter, [first]),
        SketchArc() => make(SketchRule.radius, [first]),
      };
    }
    // Circles and arcs are measured from their centres.
    final [a, b] = [
      for (final i in measured)
        if (s.hasCurve(i) && s.curve(i) is SketchRound)
          (s.curve(i) as SketchRound).center
        else
          i,
    ];
    if (a == b) return null;
    if (s.hasPoint(a) && s.hasPoint(b)) return between(a, b);
    return make(SketchRule.distance, [a, b]) ?? make(SketchRule.angle, [a, b]);
  }

  // --- dragging ---

  Sketch? _before;
  int? _dragged;
  double _lastX = 0, _lastY = 0;

  /// Starts dragging [id], from [x], [y]. False for what can't be.
  bool startDrag(int id, double x, double y) {
    final fixed = {Sketch.origin, ..._sketch.frame, ..._sketch.frameLines};
    if (fixed.contains(id)) return false;
    _before = _sketch;
    _dragged = id;
    _lastX = x;
    _lastY = y;
    return true;
  }

  void drag(double x, double y) {
    final id = _dragged;
    if (id == null) return;
    final dx = x - _lastX, dy = y - _lastY;
    _lastX = x;
    _lastY = y;
    final s = _sketch;
    final SketchSolution next;
    if (s.hasConstraint(id)) {
      _sketch = s.setLabel(id, x, y);
      notifyListeners();
      return;
    } else if (s.hasPoint(id)) {
      next = s.drag({id: (x, y)});
    } else if (s.curve(id) case SketchCircle(:final center)) {
      final o = s.point(center);
      final r = _length(x - o.x, y - o.y);
      if (r == 0) return;
      next = s.moved(radii: {id: r}).solve();
    } else {
      next = s.drag({
        for (final p in s.curve(id).points)
          p: (s.point(p).x + dx, s.point(p).y + dy),
      });
    }
    if (!next.solved) return;
    _solution = next;
    _sketch = next.sketch;
    notifyListeners();
  }

  void endDrag() {
    final before = _before;
    _before = null;
    _dragged = null;
    if (before == null || identical(before, _sketch)) return;
    _undo.add((before, _parameters));
    _redo.clear();
    notifyListeners();
  }

  /// The box around everything, dimensions included, for showing it all.
  CadBounds get bounds {
    final b = CadBounds();
    for (final p in _sketch.points) {
      b.add(p.x, p.y);
    }
    for (final c in _sketch.curves) {
      if (c is! SketchCircle) continue;
      final o = _sketch.point(c.center);
      b
        ..add(o.x - c.radius, o.y - c.radius)
        ..add(o.x + c.radius, o.y + c.radius);
    }
    for (final c in _sketch.constraints) {
      if (c.label case (final x, final y)) b.add(x, y);
    }
    return b;
  }
}
