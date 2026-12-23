import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'bend_rule.dart';
import 'frame.dart';
import 'profile.dart';
import 'sheet_history.dart';
import 'sheet_metal.dart';
import 'sheet_recognize.dart';
import 'sheet_trace.dart';

/// What one step of another program's history gave a part found by
/// [recognizeSheetMetal].
class SheetStepMatch {
  const SheetStepMatch(
    this.feature, {
    this.flanges = const [],
    this.holes = const [],
  });

  /// Null for what the part has but no step gave it.
  final CadFeature? feature;

  /// Paths of flanges, see [SheetMetalPart].
  final List<List<int>> flanges;

  /// Holes, by the path of the piece they are in and their number there.
  final List<(List<int>, int)> holes;

  bool get isEmpty => flanges.isEmpty && holes.isEmpty;
}

/// Finds which flanges and holes of [part] each step of [history] made, by
/// the edges it left. [frame] takes the part's coordinates to those of the
/// history.
///
/// There is a match for every step, in order, with nothing in it when the
/// part doesn't show it as a flange or a hole: rounded corners and notches
/// are in its outline, for example. What no step made comes last, if there
/// is any.
List<SheetStepMatch> matchSheetHistory(
  SheetMetalPart part,
  Frame3 frame,
  List<CadFeature> history, {
  double tolerance = 0.02,
}) {
  final t = part.thickness;
  final flat = _isFlat(part);
  final traced = traceBends(
    part,
    frame,
    history,
    flat: flat,
    tolerance: tolerance,
  );
  final cells = _Cells(tolerance);
  final bends = <_Bend>[];
  final holes = <_Hole>[];

  void visit(FoldedPiece piece, List<int> path) {
    CadVec3 at((double, double) p) =>
        frame.movePoint(piece.frame.at(p.$1, p.$2));
    final up = frame.moveVector(piece.frame.z) * t;
    for (final (i, hole) in piece.holes.indexed) {
      final (:marks, :middles) = _pointsOf(hole);
      holes.add(
        _Hole((path, i), {for (final p in marks) cells.of(at(p))}, [
          for (final p in middles) at(p),
        ], up),
      );
    }
    for (final bend in piece.bends.values) {
      final beyond = [...path, ?bend.flange];
      if (bend.flange != null) {
        bends.add(
          _Bend(
            beyond,
            frame.movePoint(
              bend.from.at(0, 0, bend.down ? -bend.radius : t + bend.radius),
            ),
            frame.moveVector(bend.from.x),
            bend.radius,
            t,
            bend.beyond.outline.fold(0, (far, v) => math.max(far, v.y)),
          ),
        );
      }
      visit(bend.beyond, beyond);
    }
  }

  // The history has an unfolded part as it was before that.
  visit((flat ? _bentUp(part) : part).folded(), const []);

  final flangesOf = [for (final _ in history) <List<int>>[]];
  final holesOf = [for (final _ in history) <(List<int>, int)>[]];
  // The surest signs first, for every step, so that no step takes what
  // belongs to a later one.
  for (final made in <bool Function(int i, CadFeature step, _Bend bend)>[
    (_, step, bend) => step.edges.any((e) => bend.endsWith(e, tolerance)),
    (i, _, bend) =>
        traced?.bends[i]?.any((b) => _samePath(b.path, bend.path)) ?? false,
    // Closing a corner changes every edge of a bend.
    (_, step, bend) =>
        _same(step.size('Radius'), bend.radius, tolerance) &&
        _same(step.size('Length'), bend.reach, tolerance),
    (_, step, bend) => step.edges.any((e) => bend.runsAlong(e, tolerance)),
  ]) {
    for (final (i, step) in history.indexed) {
      if (step.kind != CadFeatureKind.bend) continue;
      bends.removeWhere((bend) {
        final hit = made(i, step, bend);
        if (hit) flangesOf[i].add(bend.path);
        return hit;
      });
    }
  }
  for (final sure in [true, false]) {
    for (final (i, step) in history.indexed) {
      if (step.kind != CadFeatureKind.cutout &&
          step.kind != CadFeatureKind.pattern) {
        continue;
      }
      if (holes.isEmpty) break;
      final points = [
        if (sure)
          for (final e in step.edges)
            ...switch (e) {
              CadLine() => [e.start, e.end],
              CadEllipse() => [e.center],
              _ => const <CadVec3>[],
            },
      ];
      final near = cells.around(points);
      // The same from the other side of the sheet, for each piece.
      final behind = Map<CadVec3, Set<_Cell>>.identity();
      final lines = sure
          ? const <CadLine>[]
          : step.edges.whereType<CadLine>().toList();
      holes.removeWhere((hole) {
        // Edges are on one side of the sheet, on the other or on both.
        final hit = sure
            ? hole.marks.any(near.contains) ||
                  hole.marks.any(
                    (behind[hole.up] ??= cells.around([
                      for (final p in points) p - hole.up,
                    ])).contains,
                  )
            // Rounding its corners leaves its sides, and a circle may have
            // been drawn with straight ones.
            : lines.any(
                (l) => hole.middles.any(
                  (m) =>
                      _onLine(m, l, tolerance * 5) ||
                      _onLine(m + hole.up, l, tolerance * 5),
                ),
              );
        if (hit) holesOf[i].add(hole.at);
        return hit;
      });
    }
  }

  // Some step made what is left. If only one has nothing, it was that one.
  final idleBends = [
    for (final (i, step) in history.indexed)
      if (step.kind == CadFeatureKind.bend && flangesOf[i].isEmpty) i,
  ];
  if (idleBends.length == 1) {
    flangesOf[idleBends.single].addAll([for (final b in bends) b.path]);
    bends.clear();
  }
  final idleCuts = [
    for (final (i, step) in history.indexed)
      if ((step.kind == CadFeatureKind.cutout ||
              step.kind == CadFeatureKind.pattern) &&
          holesOf[i].isEmpty)
        i,
  ];
  if (idleCuts.length == 1) {
    holesOf[idleCuts.single].addAll([for (final h in holes) h.at]);
    holes.clear();
  }

  return [
    for (final (i, step) in history.indexed)
      SheetStepMatch(step, flanges: flangesOf[i], holes: holesOf[i]),
    if (bends.isNotEmpty || holes.isNotEmpty)
      SheetStepMatch(
        null,
        flanges: [for (final b in bends) b.path],
        holes: [for (final h in holes) h.at],
      ),
  ];
}

bool _isFlat(SheetMetalPart part) =>
    part.flanges.isNotEmpty && part.flanges.every((f) => f.unbent);

/// [part] with none of its flanges unbent.
SheetMetalPart _bentUp(SheetMetalPart part) {
  List<SheetFlange> bent(List<SheetFlange> flanges) => [
    for (final f in flanges)
      f.copyWith(unbent: false, flanges: bent(f.flanges)),
  ];
  return part.copyWith(flanges: bent(part.flanges));
}

/// The history of [part] with the steps of [history] in their order, by their
/// names and sizes. See [matchSheetHistory].
///
/// A step that unfolds the part is an [UnfoldShape], suppressed when the part
/// is folded.
///
/// Steps that made nothing that can be told apart are kept as an
/// [OtherShape]. A flange or hole that no step made follows by itself, with
/// no name. A step comes later than in [history] when the piece it is on
/// does, which can happen as [part] may start from another piece.
SheetHistory sheetHistoryFrom(
  SheetMetalPart part,
  Frame3 frame,
  List<CadFeature> history, {
  double tolerance = 0.02,
}) {
  final unfolds =
      _isFlat(part) && history.any((f) => f.kind == CadFeatureKind.flatten);
  final plain = SheetHistory.of(unfolds ? _bentUp(part) : part);
  final base = plain.steps.first.id;
  final places = plain.build().places;
  final left = {for (final s in plain.steps.skip(1)) s.id: s};
  final flanges = {
    for (final MapEntry(key: id, value: p) in places.entries)
      if (p.index == null) p.path.join('.'): id,
  };
  final holes = {
    for (final MapEntry(key: id, value: p) in places.entries)
      if (left[id]?.shape is HoleShape) (p.path.join('.'), p.index): id,
  };

  final sheet = history
      .where((f) => f.kind == CadFeatureKind.sheet)
      .firstOrNull;
  final waiting = <_Unit>[];
  for (final m in matchSheetHistory(
    part,
    frame,
    history,
    tolerance: tolerance,
  )) {
    final feature = m.feature;
    if (feature == null || identical(feature, sheet)) continue;
    waiting.add(
      _Unit(feature, [
        // Pieces before what is on them.
        for (final id in [
          for (final path in m.flanges) flanges[path.join('.')]!,
          for (final (path, i) in m.holes) holes[(path.join('.'), i)]!,
        ]..sort())
          left.remove(id)!,
      ]),
    );
  }
  waiting.addAll([
    for (final s in left.values) _Unit(null, [s]),
  ]);

  final steps = <SheetStep>[
    SheetStep(
      id: base,
      shape: plain.steps.first.shape,
      name: sheet?.name ?? '',
      sizes: _sizes(sheet),
    ),
  ];
  final made = {base};
  var next = plain.steps.length;
  void add(_Unit unit, List<SheetStep> shapes, {bool sizes = true}) {
    final feature = unit.feature;
    for (final (i, s) in shapes.indexed) {
      steps.add(
        SheetStep(
          id: s.id,
          shape: _asTyped(s.shape, feature, part, tolerance),
          on: s.on,
          name: feature?.name ?? '',
          group: shapes.length > 1 ? shapes.first.id : null,
          sizes: i == 0 && sizes ? _sizes(feature) : const [],
        ),
      );
      made.add(s.id);
    }
  }

  while (waiting.isNotEmpty) {
    final ready = waiting.indexWhere((u) => u.fits(made).length == u.count);
    if (ready >= 0) {
      final unit = waiting.removeAt(ready);
      if (unit.count > 0) {
        add(unit, unit.shapes, sizes: !unit.begun);
      } else if (unit.feature case final feature?) {
        final unfold =
            feature.kind == CadFeatureKind.flatten && part.flanges.isNotEmpty;
        steps.add(
          SheetStep(
            id: next++,
            shape: unfold ? const UnfoldShape() : OtherShape(feature.kind.name),
            suppressed: unfold && !unfolds,
            on: base,
            name: feature.name,
            sizes: _sizes(feature),
          ),
        );
      }
    } else {
      // Two steps each have something on a piece of the other: one of them
      // has to be in two parts.
      final unit = waiting.firstWhere((u) => u.fits(made).isNotEmpty);
      final some = unit.fits(made);
      add(unit, some, sizes: !unit.begun);
      unit
        ..begun = true
        ..shapes.removeWhere(some.contains);
    }
  }
  return SheetHistory(steps);
}

/// [shape] with its sizes given as [feature] has them, where they are the
/// same bend measured another way: the radius on the outside, the angle
/// between the faces, the length to the end of the bend or from the inside
/// faces. A K-factor other than the part's comes with it.
SheetShape _asTyped(
  SheetShape shape,
  CadFeature? feature,
  SheetMetalPart part,
  double tolerance,
) {
  if (shape is! FlangeShape || feature == null) return shape;
  var flange = shape.flange;
  final t = part.thickness;
  final r = flange.insideRadius(t) ?? part.radius;
  if (!_same(feature.size('Radius'), r, tolerance) &&
      _same(feature.size('Radius'), r + t, tolerance)) {
    flange = flange.measuredOutside(true, t);
  }
  final angle = feature.size('Angle'), turn = flange.angle * 180 / math.pi;
  if (!_same(angle, turn, 0.01) && _same(angle, 180 - turn, 0.01)) {
    flange = flange.copyWith(angleIncluded: true);
  }
  if ((feature.size('K-factor'), part.rule)
      case (final double k, KFactorRule(k: final usual))
      when !_same(k, usual, 1e-6)) {
    flange = flange.copyWith(kFactor: () => k);
  }
  return _lengthAsTyped(
    FlangeShape(flange),
    feature.size('Length'),
    part,
    tolerance,
  );
}

SheetShape _lengthAsTyped(
  SheetShape shape,
  double? typed,
  SheetMetalPart part,
  double tolerance,
) {
  if (shape case FlangeShape(:final flange)
      when flange.outline == null && flange.measure == FlangeLength.outside) {
    // Up to where the outside faces meet, or to the outermost point.
    final reach = flange.angle > math.pi / 2 ? 1 : math.tan(flange.angle / 2);
    final radius = flange.insideRadius(part.thickness) ?? part.radius;
    if (_same(typed, flange.length, tolerance)) return shape;
    final flat = flange.length - (radius + part.thickness) * reach;
    for (final (measure, length) in [
      (FlangeLength.tangent, flat),
      (FlangeLength.inside, flat + radius * reach),
    ]) {
      if (_same(typed, length, tolerance)) {
        return FlangeShape(flange.copyWith(measure: measure, length: typed));
      }
    }
  }
  return shape;
}

List<SheetSize> _sizes(CadFeature? feature) => [
  for (final s in feature?.sizes ?? const <CadFeatureSize>[])
    SheetSize(
      s.name,
      s.value,
      expression: s.expression.isEmpty ? null : s.expression,
    ),
];

/// What one step made, until it is in the history.
class _Unit {
  _Unit(this.feature, this.shapes);

  final CadFeature? feature;
  final List<SheetStep> shapes;

  /// Whether some of what it made is in the history already.
  bool begun = false;

  int get count => shapes.length;

  /// Those of [shapes] that can follow the pieces in [made].
  List<SheetStep> fits(Set<int> made) {
    final pieces = {...made};
    return [
      for (final s in shapes)
        if (pieces.contains(s.on) && pieces.add(s.id)) s,
    ];
  }
}

bool _same(double? a, double b, double tolerance) =>
    a != null && (a - b).abs() <= tolerance;

bool _samePath(List<int> a, List<int> b) =>
    a.length == b.length && a.indexed.every((e) => b[e.$1] == e.$2);

bool _onLine(CadVec3 p, CadLine line, double tolerance) {
  final along = line.end - line.start;
  final length = along.length;
  if (length < 1e-9) return false;
  final d = p - line.start;
  final at = d.dot(along) / length;
  return at >= -tolerance &&
      at <= length + tolerance &&
      d.cross(along).length / length <= tolerance;
}

class _Hole {
  _Hole(this.at, this.marks, this.middles, this.up);

  final (List<int>, int) at;

  /// Its corners and the centres of its arcs, on the underside.
  final Set<_Cell> marks;

  /// The middles of its sides.
  final List<CadVec3> middles;

  /// From the underside to the top.
  final CadVec3 up;
}

/// The corners of [loop] and the centres of its arcs, as a full circle has no
/// corner of its own, and the middle of each side.
({List<(double, double)> marks, List<(double, double)> middles}) _pointsOf(
  Loop loop,
) {
  final marks = <(double, double)>[], middles = <(double, double)>[];
  for (final (i, a) in loop.indexed) {
    final b = loop[(i + 1) % loop.length];
    final x = (a.x + b.x) / 2, y = (a.y + b.y) / 2;
    final dx = b.x - a.x, dy = b.y - a.y;
    middles.add((x + dy * a.bulge / 2, y - dx * a.bulge / 2));
    if (a.bulge == 0) {
      marks
        ..add((a.x, a.y))
        ..add((b.x, b.y));
    } else {
      final c = (1 / a.bulge - a.bulge) / 4;
      marks.add((x - dy * c, y + dx * c));
    }
  }
  return (marks: marks, middles: middles);
}

class _Bend {
  _Bend(
    this.path,
    this.origin,
    this.axis,
    this.radius,
    this.thickness,
    this.reach,
  );

  final List<int> path;

  /// The line it turns about.
  final CadVec3 origin, axis;

  /// Inside.
  final double radius;
  final double thickness;

  /// How far the flat piece beyond it goes.
  final double reach;

  double _away(CadVec3 p) => (p - origin).cross(axis).length;

  bool _isFace(double r, double tolerance) =>
      _same(r, radius, tolerance) || _same(r, radius + thickness, tolerance);

  /// Whether [e] is the arc at one of its ends.
  bool endsWith(CadEntity e, double tolerance) =>
      e is CadEllipse &&
      _away(e.center) <= tolerance &&
      _isFace(e.majorAxis.length, tolerance) &&
      e.normal.cross(axis).length < 1e-3;

  /// Whether [e] is where a face of it goes over into a flat one.
  bool runsAlong(CadEntity e, double tolerance) {
    if (e is! CadLine) return false;
    final along = e.end - e.start;
    return along.length > tolerance &&
        along.cross(axis).length < 1e-3 * along.length &&
        _isFace(_away(e.start), tolerance);
  }
}

typedef _Cell = (int, int, int);

/// Finds points close to others by the cell of a grid they are in.
class _Cells {
  _Cells(double tolerance) : _size = tolerance * 2;

  final double _size;

  _Cell of(CadVec3 p) =>
      ((p.x / _size).floor(), (p.y / _size).floor(), (p.z / _size).floor());

  /// The cells with everything that is close to one of [points].
  Set<_Cell> around(Iterable<CadVec3> points) {
    final half = _size / 2;
    return {
      for (final p in points)
        for (final x in [-half, half])
          for (final y in [-half, half])
            for (final z in [-half, half]) of(p + CadVec3(x, y, z)),
    };
  }
}
