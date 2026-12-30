import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'b_spline.dart';
import 'profile.dart';
import 'solid.dart';

/// The closed outlines that [entities] draw for a solid, and what is left
/// over. If supplied, [sources] records the objects that actually closed
/// each loop, including reversed segments and excluding unused runs.
///
/// Circles, ellipses, closed polylines and closed splines are outlines by
/// themselves. Lines, arcs, and open polylines, splines and arcs of ellipses
/// are joined where their ends are within [tolerance] of each other, in any
/// order. Everything has to be seen in plan. Heights are ignored, except that
/// a spline or an ellipse has to be level.
({List<Loop> loops, List<CadEntity> spare}) outlinesOf(
  Iterable<CadEntity> entities, {
  double tolerance = 1e-6,
  Map<Loop, List<CadEntity>>? sources,
}) {
  final loops = <Loop>[];
  final spare = <CadEntity>[];
  final open = <(CadEntity, _Run)>[];
  for (final e in entities) {
    final run = _runOf(e);
    if (run == null) {
      spare.add(e);
    } else if (_closed(run, tolerance)) {
      loops.add(_loop(run));
      if (sources != null) sources[loops.last] = [e];
    } else {
      open.add((e, run));
    }
  }
  bool near(CadPolylineVertex a, CadPolylineVertex b) =>
      _apart(a, b) <= tolerance;
  while (open.isNotEmpty) {
    final (first, start) = open.removeAt(0);
    final used = <(CadEntity, _Run)>[];
    var run = start;
    var grew = true;
    while (grew && !_closed(run, tolerance)) {
      grew = false;
      for (final (i, (e, next)) in open.indexed) {
        final back = near(run.last, next.last);
        if (!back && !near(run.last, next.first)) continue;
        run = [...run.take(run.length - 1), ...back ? _reversed(next) : next];
        used.add((e, next));
        open.removeAt(i);
        grew = true;
        break;
      }
    }
    if (_closed(run, tolerance)) {
      loops.add(_loop(run));
      if (sources != null) {
        sources[loops.last] = [first, for (final (e, _) in used) e];
      }
    } else {
      // The others may still close without this one.
      spare.add(first);
      open.insertAll(0, used);
    }
  }
  return (loops: loops, spare: spare);
}

/// The line that [e] draws, for the path of a sweep: its corners and curves
/// from the end nearer to [from] to the other, or all the way round. Null
/// when it isn't level, or no line at all.
({Loop path, bool closed})? sweepPathOf(CadEntity e, {CadVec3? from}) {
  if (e case CadLine(:final start, :final end) when start.z != end.z) {
    return null;
  }
  final run = _runOf(e);
  if (run == null) return null;
  if (_closed(run, 1e-6)) return (path: _loop(run), closed: true);
  final back =
      from != null &&
      _apart(run.last, CadPolylineVertex(from.x, from.y)) <
          _apart(run.first, CadPolylineVertex(from.x, from.y));
  return (path: back ? _reversed(run) : run, closed: false);
}

/// Sides one after another, and the corner at the end.
typedef _Run = List<CadPolylineVertex>;

double _apart(CadPolylineVertex a, CadPolylineVertex b) =>
    CadVec3(a.x - b.x, a.y - b.y).length;

bool _closed(_Run run, double tolerance) =>
    run.length > 2 && _apart(run.first, run.last) <= tolerance;

/// The outline of a closed [run], its curves made to end right where the next
/// side begins.
Loop _loop(_Run run) {
  final n = run.length - 1;
  return cleanLoop([
    for (var i = 0; i < n; i++)
      switch (run[i]) {
        SplineVertex(:final curve) => SplineVertex(
          curve.between(
            curve.start,
            CadVec3(run[(i + 1) % n].x, run[(i + 1) % n].y),
          ),
        ),
        final v => v,
      },
  ]);
}

_Run _reversed(_Run run) => [
  for (var i = run.length - 1; i >= 0; i--)
    switch (i == 0 ? null : run[i - 1]) {
      SplineVertex(:final curve) => SplineVertex(curve.reversed),
      final v => CadPolylineVertex(
        run[i].x,
        run[i].y,
        bulge: v == null ? 0 : 0 - v.bulge,
      ),
    },
];

/// [e] as sides, or null when it can't be part of an outline.
_Run? _runOf(CadEntity e) {
  if (loopFromEntity(e) case final loop?) return [...loop, _corner(loop.first)];
  switch (e) {
    case CadLine(:final start, :final end):
      final run = [
        CadPolylineVertex(start.x, start.y),
        CadPolylineVertex(end.x, end.y),
      ];
      return _apart(run.first, run.last) == 0 ? null : run;
    case CadArc(:final center, :final radius, :final normal)
        when normal.isUnitZ && radius > 0:
      final sweep = _sweep(e.startAngle, e.endAngle);
      CadPolylineVertex at(double a, double bulge) => CadPolylineVertex(
        center.x + radius * math.cos(a),
        center.y + radius * math.sin(a),
        bulge: bulge,
      );
      return [
        at(e.startAngle, math.tan(sweep / 4)),
        at(e.startAngle + sweep, 0),
      ];
    case CadPolyline(:final vertices, :final closed, :final is3d, :final normal)
        when !closed && !is3d && normal.isUnitZ && vertices.length > 1:
      return [...vertices.take(vertices.length - 1), _corner(vertices.last)];
    case CadEllipse():
      return _ellipse(e);
    case CadSpline():
      final curve = BSpline.fromEntity(e);
      if (curve == null) return null;
      final z = curve.start.z, near = 1e-6 * curve.length;
      if (curve.poles.any((p) => (p.z - z).abs() > near)) return null;
      try {
        return [
          ...splineSides(curve.map((p) => CadVec3(p.x, p.y))),
          CadPolylineVertex(curve.end.x, curve.end.y),
        ];
      } on SolidException {
        return null;
      }
    default:
      return null;
  }
}

CadPolylineVertex _corner(CadPolylineVertex v) => CadPolylineVertex(v.x, v.y);

/// From [from] on to [to], more than nothing and at most a full turn.
double _sweep(double from, double to) {
  final s = (to - from) % (2 * math.pi);
  return s < 1e-9 || s > 2 * math.pi - 1e-9 ? 2 * math.pi : s;
}

/// In arcs of at most a quarter turn, which rational curves draw exactly.
_Run? _ellipse(CadEllipse e) {
  final a = CadVec3(e.majorAxis.x, e.majorAxis.y);
  final up = e.normal.z;
  if (e.majorAxis.z.abs() > 1e-9 * a.length ||
      up.abs() < 1 - 1e-9 ||
      !(a.length > 0) ||
      !(e.ratio > 0)) {
    return null;
  }
  final b = CadVec3(-a.y, a.x) * (e.ratio * up.sign);
  final sweep = _sweep(e.startParam, e.endParam);
  final n = (sweep / (math.pi / 2) - 1e-9).ceil();
  final half = sweep / n / 2, w = math.cos(half);
  // [out] of 1 is on the ellipse.
  CadVec3 at(int halves, double out) {
    final t = e.startParam + half * halves;
    return CadVec3(e.center.x, e.center.y) +
        (a * math.cos(t) + b * math.sin(t)) * out;
  }

  final whole = sweep == 2 * math.pi;
  // A whole one ends at the very point it starts from.
  final ends = [
    for (var i = 0; i <= n; i++) at(whole && i == n ? 0 : 2 * i, 1),
  ];
  return [
    for (var i = 0; i < n; i++)
      SplineVertex(
        BSpline.conic(ends[i], at(2 * i + 1, 1 / w), ends[i + 1], w),
      ),
    CadPolylineVertex(ends.last.x, ends.last.y),
  ];
}
