import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'profile.dart';
import 'sheet_metal.dart';
import 'sheet_recognize.dart';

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
  final cells = _Cells(tolerance);
  final bends = <_Bend>[];
  final holes = <_Hole>[];

  void visit(FoldedPiece piece, List<int> path) {
    CadVec3 at((double, double) p) =>
        frame.movePoint(piece.frame.at(p.$1, p.$2));
    for (final (i, hole) in piece.holes.indexed) {
      final (:marks, :middles) = _pointsOf(hole);
      holes.add(
        _Hole((path, i), {for (final p in marks) cells.of(at(p))}, [
          for (final p in middles) at(p),
        ], frame.moveVector(piece.frame.z) * t),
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

  visit(part.folded(), const []);

  final flangesOf = [for (final _ in history) <List<int>>[]];
  final holesOf = [for (final _ in history) <(List<int>, int)>[]];
  // The surest signs first, for every step, so that no step takes what
  // belongs to a later one.
  for (final made in <bool Function(CadFeature step, _Bend bend)>[
    (step, bend) => step.edges.any((e) => bend.endsWith(e, tolerance)),
    // Closing a corner changes every edge of a bend.
    (step, bend) =>
        _same(step.size('Radius'), bend.radius, tolerance) &&
        _same(step.size('Length'), bend.reach, tolerance),
    (step, bend) => step.edges.any((e) => bend.runsAlong(e, tolerance)),
  ]) {
    for (final (i, step) in history.indexed) {
      if (step.kind != CadFeatureKind.bend) continue;
      bends.removeWhere((bend) {
        final hit = made(step, bend);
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
      final lines = sure
          ? const <CadLine>[]
          : step.edges.whereType<CadLine>().toList();
      holes.removeWhere((hole) {
        // Edges are on one side of the sheet, on the other or on both.
        final hit = sure
            ? points.any(
                (p) =>
                    cells.near(p, hole.marks) ||
                    cells.near(p - hole.up, hole.marks),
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

bool _same(double? a, double b, double tolerance) =>
    a != null && (a - b).abs() <= tolerance;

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

  bool near(CadVec3 p, Set<_Cell> marks) {
    final half = _size / 2;
    for (var i = 0; i < 8; i++) {
      final corner = CadVec3(
        i & 1 == 0 ? -half : half,
        i & 2 == 0 ? -half : half,
        i & 4 == 0 ? -half : half,
      );
      if (marks.contains(of(p + corner))) return true;
    }
    return false;
  }
}
