import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'model_view.dart';
import 'projection.dart';

/// A 2D view of solids that another program drew, with what is needed to tell
/// whether this package would draw it the same. Then it can be drawn again
/// when the solids change, and what is on it can be measured on them.
class ForeignView {
  ForeignView._(
    this._entities,
    this._middle,
    this._view,
    this._pieces,
    this.shows,
  );

  /// [block] with the solids of [d] it is of. Null when it is no such view,
  /// or has been made one of this package's, or its solids are gone.
  static ForeignView? of(CadBlock block, CadDrawing d) {
    if (block.source != null || block.readView == null) return null;
    final view = block.view;
    if (view == null) return null;
    final names = {for (final s in view.solids) s.toUpperCase()};
    final solids = [
      for (final e in d.modelSpace)
        if (e is CadInsert && names.contains(e.block.toUpperCase())) e,
    ];
    if (solids.length < names.length) return null;
    final pieces = modelPieces(solids, d.block);
    if (pieces.isEmpty) return null;
    return ForeignView._(block.entities, block.basePoint, view, pieces, [
      for (final s in solids) ViewedPart.of(s),
    ]);
  }

  final List<CadEntity> _entities;
  final CadVec3 _middle;
  final CadSolidView _view;
  final List<ModelPiece> _pieces;

  /// The solids it is of.
  final List<ViewedPart> shows;

  /// Where it says it looks from.
  Frame3 get look => _look(_view.x, _view.y);

  Frame3 _look(CadVec3 x, CadVec3 y) => Frame3(_view.origin, x, y, x.cross(y));

  int get triangleCount => _pieces.fold(0, (n, p) => n + p.mesh.triangleCount);

  /// The view that draws what the other program drew, in the coordinates its
  /// middle is the origin of. Null when none does: when the solids were
  /// changed since, or some of them aren't in the file, or lines show that
  /// this package doesn't draw.
  ModelView? match() {
    final v = _view;
    final (lines, hatch) = v.isSection ? _apart() : (_entities, null);
    final theirs = _Lines(lines, _middle * -1);
    if (theirs.isEmpty) return null;
    final hidden = _entities.any(
      (e) => switch (e.props.linetype.name) {
        null => false,
        final name => name.toUpperCase() != 'CONTINUOUS',
      },
    );
    // Others draw a line where a bend starts on the edge of the sheet too,
    // which counts for much on small views.
    final most = v.isWhole && !hidden ? 0.1 : _few;
    ModelView along(CadVec3 x, CadVec3 y) => ModelView(
      look: _look(x, y),
      shows: shows,
      hidden: hidden,
      cut: v.isSection ? [v.origin, v.origin + x] : const [],
      hatch: hatch ?? 3,
      plain: true,
    );
    final first = along(v.x, v.y);
    final ours = _Lines(first.draw(_pieces), CadVec3.zero);
    if (theirs.isLike(ours, most)) return first;
    // One that was turned later still says how it was before.
    final turn = theirs.direction - ours.direction;
    // A line can go either way.
    for (final a in [turn, turn + math.pi]) {
      final c = math.cos(a), s = math.sin(a);
      if (c > 1 - 1e-12) continue;
      final turned = along(v.x * c - v.y * s, v.x * s + v.y * c);
      if (theirs.isLike(_Lines(turned.draw(_pieces), CadVec3.zero), most)) {
        return turned;
      }
    }
    return null;
  }

  /// What a section shows without its hatching, which is drawn as thin lines
  /// that all go one way, and how far apart those are.
  (List<CadEntity>, double?) _apart() {
    final thin = [
      for (final e in _entities)
        if (e is CadLine && e.props.lineweight == _hatchWeight) e,
    ];
    if (thin.length < 2) return (_entities, null);
    final way = (thin.first.end - thin.first.start).normalized();
    final across = CadVec3(-way.y, way.x);
    final at = [for (final l in thin) l.start.dot(across)]..sort();
    final gaps = [
      for (var i = 1; i < at.length; i++)
        if (at[i] - at[i - 1] > 1e-3) at[i] - at[i - 1],
    ]..sort();
    return (
      [
        for (final e in _entities)
          if (e.props.lineweight != _hatchWeight) e,
      ],
      gaps.isEmpty ? null : gaps[gaps.length ~/ 2],
    );
  }

  static const _hatchWeight = 20;

  static const _few = 0.025;
}

/// The lines of a view as straight steps, to compare it with another.
class _Lines {
  _Lines(List<CadEntity> entities, CadVec3 move) {
    for (final e in entities) {
      final points = [for (final p in _points(e)) p + move];
      for (var i = 1; i < points.length; i++) {
        final a = points[i - 1], b = points[i];
        final l = (b - a).length;
        if (l < 1e-9) continue;
        _steps.add((a, b));
        length += l;
        if (l > _longest * (1 + 1e-6)) {
          _longest = l;
          direction = math.atan2(b.y - a.y, b.x - a.x);
        }
        for (final p in [a, b]) {
          _lo = CadVec3(math.min(_lo.x, p.x), math.min(_lo.y, p.y));
          _hi = CadVec3(math.max(_hi.x, p.x), math.max(_hi.y, p.y));
        }
      }
    }
  }

  final _steps = <(CadVec3, CadVec3)>[];
  double length = 0, _longest = 0;

  /// Of the longest line.
  double direction = 0;
  CadVec3 _lo = const CadVec3(1, 1) * double.infinity;
  CadVec3 _hi = const CadVec3(1, 1) * double.negativeInfinity;

  bool get isEmpty => _steps.isEmpty;

  /// Whether both show the same, but for a line here and there. Up to [most]
  /// of this can be missing from [o], 1 being all.
  bool isLike(_Lines o, double most) {
    if (isEmpty || o.isEmpty) return false;
    final size = (_hi - _lo).length;
    // Round sides come in flat strips, which small views show more of.
    final near = math.max(size / 500, math.min(size / 100, 0.3));
    if ((_lo - o._lo).length > 4 * near || (_hi - o._hi).length > 4 * near) {
      return false;
    }
    return _missing(o, near) <= most &&
        o._missing(this, near) <= ForeignView._few;
  }

  /// How much of this isn't in [o], 1 for all.
  double _missing(_Lines o, double near) {
    final cell = 8 * near;
    int key(double x, double y) =>
        (x / cell).floor() * 100003 + (y / cell).floor();
    final cells = <int, Set<int>>{};
    for (final (i, (a, b)) in o._steps.indexed) {
      final n = ((b - a).length / cell * 2).ceil() + 1;
      for (var k = 0; k <= n; k++) {
        final p = a + (b - a) * (k / n);
        for (final dx in const [-1, 0, 1]) {
          for (final dy in const [-1, 0, 1]) {
            (cells[key(p.x + dx * cell, p.y + dy * cell)] ??= {}).add(i);
          }
        }
      }
    }
    bool isNear(CadVec3 p) =>
        cells[key(p.x, p.y)]?.any((i) {
          final (a, b) = o._steps[i];
          final d = b - a;
          final t = ((p - a).dot(d) / d.dot(d)).clamp(0.0, 1.0);
          return (a + d * t - p).length <= near;
        }) ??
        false;
    var gone = 0.0;
    for (final (a, b) in _steps) {
      final l = (b - a).length;
      final n = (l / cell).ceil();
      for (var k = 0; k < n; k++) {
        if (!isNear(a + (b - a) * ((k + 0.5) / n))) gone += l / n;
      }
    }
    return gone / length;
  }

  static List<CadVec3> _points(CadEntity e) {
    List<CadVec3> round(CadVec3 c, CadVec3 x, CadVec3 y, double a, double b) {
      final n = ((b - a).abs() / (math.pi / 12)).ceil() + 1;
      return [
        for (var i = 0; i <= n; i++)
          () {
            final t = a + (b - a) * i / n;
            return c + x * math.cos(t) + y * math.sin(t);
          }(),
      ];
    }

    double after(double a, double b) => b <= a ? b + 2 * math.pi : b;
    final points = switch (e) {
      CadLine(:final start, :final end) => [start, end],
      CadCircle(:final center, radius: final r) => round(
        center,
        CadVec3(r, 0),
        CadVec3(0, r),
        0,
        2 * math.pi,
      ),
      CadArc(:final center, radius: final r) => round(
        center,
        CadVec3(r * e.normal.z.sign, 0),
        CadVec3(0, r),
        e.startAngle,
        after(e.startAngle, e.endAngle),
      ),
      CadEllipse(:final center, majorAxis: final m) => round(
        center,
        m,
        e.normal.cross(m) * e.ratio,
        e.startParam,
        after(e.startParam, e.endParam),
      ),
      CadPolyline(:final vertices, :final closed) => [
        for (final v in vertices) CadVec3(v.x, v.y),
        if (closed && vertices.isNotEmpty)
          CadVec3(vertices.first.x, vertices.first.y),
      ],
      _ => const <CadVec3>[],
    };
    return [for (final p in points) CadVec3(p.x, p.y)];
  }
}
