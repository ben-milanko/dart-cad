import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'modify.dart';

/// What [overkill] found: objects to take out, and others to put new ones
/// in the place of.
typedef CadOverkill = ({
  List<CadEntity> remove,
  Map<CadEntity, CadEntity> replace,

  /// How many of [remove] were copies of, or hidden under, another object.
  int duplicates,

  /// How many of [remove] became part of a longer line or arc.
  int merged,
});

/// Finds objects of [entities] that draw on top of others (AutoCAD's
/// OVERKILL): copies in the same place, and lines on the same line, or arcs
/// of the same circle, that overlap or meet end to end. Those become one
/// object in the place of the first. Only objects with the same properties
/// are compared, within [tolerance].
CadOverkill overkill(List<CadEntity> entities, {double tolerance = 1e-6}) {
  final order = Map<CadEntity, int>.identity();
  for (final (i, e) in entities.indexed) {
    order[e] = i;
  }
  final remove = <CadEntity>[];
  final replace = Map<CadEntity, CadEntity>.identity();
  var duplicates = 0, merged = 0;

  // Copies.
  final kept = <CadEntity>[];
  final seen = <Object, List<List<double>>>{};
  final cell = tolerance * 1024;
  for (final e in entities) {
    final described = _describe(e);
    if (described == null) {
      kept.add(e);
      continue;
    }
    final (kind, numbers) = described;
    final key = (kind, _propsKey(e.props), numbers.length);
    final x = (numbers[0] / cell).floor(), y = (numbers[1] / cell).floor();
    var copy = false;
    // The other one can be just across the edge of a cell.
    for (var dx = -1; dx <= 1 && !copy; dx++) {
      for (var dy = -1; dy <= 1 && !copy; dy++) {
        copy = (seen[(key, x + dx, y + dy)] ?? const []).any(
          (other) => _same(numbers, other, tolerance),
        );
      }
    }
    if (copy) {
      remove.add(e);
      duplicates++;
    } else {
      (seen[(key, x, y)] ??= []).add(numbers);
      kept.add(e);
    }
  }

  // Each group lies on one line or circle. What it covers is a list of
  // spans, each made by the objects in it.
  void settle(
    List<(CadEntity, double, double)> spans,
    CadEntity Function(CadEntity first, double from, double to) make, {
    double? round,
  }) {
    spans.sort((a, b) => a.$2.compareTo(b.$2));
    final runs = <(double, double, List<(CadEntity, double, double)>)>[];
    for (final s in spans) {
      if (runs.isNotEmpty && s.$2 <= runs.last.$2 + tolerance) {
        final (from, to, of) = runs.last;
        runs.last = (from, math.max(to, s.$3), of..add(s));
      } else {
        runs.add((s.$2, s.$3, [s]));
      }
    }
    // The last run on a circle can go on into the first ones.
    while (round != null &&
        runs.length > 1 &&
        runs.last.$2 >= runs.first.$1 + round - tolerance) {
      final (_, end, others) = runs.removeAt(0);
      final (from, to, of) = runs.last;
      runs.last = (from, math.max(to, end + round), of..addAll(others));
    }
    for (final (from, to, of) in runs) {
      if (of.length < 2) continue;
      final parts = [for (final s in of) s.$1]
        ..sort((a, b) => order[a]!.compareTo(order[b]!));
      // One that already covers the rest stays as it is.
      final whole = of
          .where((s) => s.$3 - s.$2 >= to - from - tolerance)
          .firstOrNull;
      if (whole != null) {
        remove.addAll(parts.where((e) => !identical(e, whole.$1)));
        duplicates += parts.length - 1;
      } else {
        replace[parts.first] = make(parts.first, from, to);
        remove.addAll(parts.skip(1));
        merged += parts.length - 1;
      }
    }
  }

  for (final group in _linesTogether(kept, tolerance)) {
    // Measured along the longest, whose direction is the surest.
    final CadLine(:start, :end) = group.first;
    final along = (end - start).normalized();
    settle(
      [
        for (final l in group)
          () {
            final a = (l.start - start).dot(along);
            final b = (l.end - start).dot(along);
            return (l, math.min(a, b), math.max(a, b));
          }(),
      ],
      (first, from, to) {
        final forwards = ((first as CadLine).end - first.start).dot(along) >= 0;
        final a = start + along * from, b = start + along * to;
        return CadLine(
          first.props,
          start: forwards ? a : b,
          end: forwards ? b : a,
        );
      },
    );
  }

  for (final group in _arcsTogether(kept, tolerance)) {
    final circle = group.whereType<CadCircle>().firstOrNull;
    final arcs = group.whereType<CadArc>().toList();
    if (circle != null) {
      remove.addAll(arcs);
      duplicates += arcs.length;
      continue;
    }
    final r = arcs.first.radius, all = 2 * math.pi * r;
    settle(
      [
        for (final a in arcs)
          () {
            final c = curvesOf(a).single as CadArcCurve;
            return (a, c.start * r, (c.start + c.sweep) * r);
          }(),
      ],
      (first, from, to) => to - from >= all - tolerance
          ? CadCircle(first.props, center: arcs.first.center, radius: r)
          : CadArc(
              first.props,
              center: arcs.first.center,
              radius: r,
              startAngle: from / r % (2 * math.pi),
              endAngle: to / r % (2 * math.pi),
            ),
      round: all,
    );
  }

  return (
    remove: remove,
    replace: replace,
    duplicates: duplicates,
    merged: merged,
  );
}

Object _propsKey(CadEntityProps p) => (
  p.layer.toUpperCase(),
  p.color,
  p.linetype.isByLayer,
  p.linetype.name?.toUpperCase(),
  p.linetypeScale,
  p.lineweight,
  p.visible,
);

bool _same(List<double> a, List<double> b, double tolerance) {
  for (var i = 0; i < a.length; i++) {
    if ((a[i] - b[i]).abs() > tolerance) return false;
  }
  return true;
}

/// The kind of [e] with what has to be equal in a copy, and the numbers
/// that have to be close, a position first. Null for what isn't compared.
(Object, List<double>)? _describe(CadEntity e) {
  List<double> at(Iterable<CadVec3> points) => [
    for (final p in points) ...[p.x, p.y, p.z],
  ];
  switch (e) {
    case CadLine(:final start, :final end):
      final swap = start.x > end.x || (start.x == end.x && start.y > end.y);
      return ('line', at(swap ? [end, start] : [start, end]));
    case CadPoint(:final position):
      return ('point', at([position]));
    case CadCircle(:final center, :final radius, :final normal):
      return (
        'circle',
        [
          ...at([center, normal]),
          radius,
        ],
      );
    case CadArc(:final center, :final radius, :final normal):
      return (
        'arc',
        [
          ...at([
            center,
            normal,
            CadVec3(math.cos(e.startAngle), math.sin(e.startAngle)) * radius,
            CadVec3(math.cos(e.endAngle), math.sin(e.endAngle)) * radius,
          ]),
          radius,
        ],
      );
    case CadEllipse():
      return (
        'ellipse',
        [
          ...at([e.center, e.majorAxis, e.normal]),
          e.ratio,
          e.startParam,
          e.endParam,
        ],
      );
    case CadPolyline(:final vertices) when vertices.isNotEmpty:
      return (
        ('polyline', e.closed, e.is3d),
        [
          for (final v in vertices) ...[
            v.x,
            v.y,
            v.z,
            v.bulge,
            v.startWidth,
            v.endWidth,
          ],
          e.elevation,
          e.constantWidth,
          ...at([e.normal]),
        ],
      );
    case CadSpline() when e.controlPoints.isNotEmpty || e.fitPoints.isNotEmpty:
      return (
        (
          'spline',
          e.degree,
          e.closed,
          e.spacing,
          e.controlPoints.length,
          e.weights.length,
          e.startTangent != null,
          e.endTangent != null,
        ),
        [
          ...at([...e.controlPoints, ...e.fitPoints]),
          ...e.knots,
          ...e.weights,
          ...at([?e.startTangent, ?e.endTangent]),
        ],
      );
    case CadSolid(:final corners, :final normal):
      return ('solid', at([...corners, normal]));
    case CadAttribute():
      return null;
    case CadText():
      return (
        (
          'text',
          e.text,
          e.style.toUpperCase(),
          e.hAlign,
          e.vAlign,
          e.alignPoint != null,
        ),
        [
          ...at([e.position, e.normal, ?e.alignPoint]),
          e.height,
          e.rotation,
          e.widthFactor,
          e.oblique,
        ],
      );
    case CadMText():
      return (
        ('mtext', e.text, e.style.toUpperCase(), e.attachment),
        [
          ...at([e.position, e.xAxis, e.normal]),
          e.height,
          e.width,
        ],
      );
    case CadInsert(:final attributes) when attributes.isEmpty:
      return (
        ('insert', e.block.toUpperCase(), e.columns, e.rows),
        [
          ...at([e.position, e.scale, e.normal, ...e.clip]),
          e.rotation,
          e.columnSpacing,
          e.rowSpacing,
        ],
      );
    default:
      return null;
  }
}

/// Groups of two or more lines of [entities] on the same endless line, the
/// longest first.
Iterable<List<CadLine>> _linesTogether(
  List<CadEntity> entities,
  double tolerance,
) sync* {
  final lines = [
    for (final e in entities)
      if (e is CadLine && (e.end - e.start).length > tolerance)
        (e, (e.end - e.start).length),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  if (lines.isEmpty) return;
  // Distances are measured from the middle of it all, so that they don't
  // suffer from coordinates far from the origin.
  var lo = lines.first.$1.start, hi = lo;
  for (final (l, _) in lines) {
    for (final p in [l.start, l.end]) {
      lo = CadVec3(math.min(lo.x, p.x), math.min(lo.y, p.y));
      hi = CadVec3(math.max(hi.x, p.x), math.max(hi.y, p.y));
    }
  }
  final middle = (lo + hi) * 0.5;
  final size = math.max((hi - lo).length, tolerance);
  const angles = 2048;
  final apart = size / 512;

  // Groups by rough direction and distance from the middle. A short line's
  // direction is only known roughly, so it looks in the cells its own
  // uncertainty reaches.
  final groups = <(Object, int, int), List<List<CadLine>>>{};
  final all = <List<CadLine>>[];
  for (final (l, length) in lines) {
    final key = _propsKey(l.props);
    final a = math.atan2(l.end.y - l.start.y, l.end.x - l.start.x);
    final spread = math.min(
      angles ~/ 2,
      1 + (2 * tolerance / length * angles / math.pi).ceil(),
    );
    final turn = (a / math.pi * angles).round();
    List<CadLine>? found;
    for (var i = -spread; i <= spread && found == null; i++) {
      final slot = (turn + i) % angles;
      final (sin, cos) = (
        math.sin(slot * math.pi / angles),
        math.cos(slot * math.pi / angles),
      );
      final d = l.start - middle;
      final off = ((d.y * cos - d.x * sin) / apart).round();
      for (var j = -2; j <= 2 && found == null; j++) {
        for (final g
            in groups[(key, slot, off + j)] ?? const <List<CadLine>>[]) {
          if (_onLine(g.first, l.start, tolerance) &&
              _onLine(g.first, l.end, tolerance)) {
            found = g;
            break;
          }
        }
      }
    }
    if (found != null) {
      found.add(l);
      continue;
    }
    final g = [l];
    all.add(g);
    final slot = turn % angles;
    final d = l.start - middle;
    final off =
        ((d.y * math.cos(slot * math.pi / angles) -
                    d.x * math.sin(slot * math.pi / angles)) /
                apart)
            .round();
    (groups[(key, slot, off)] ??= []).add(g);
  }
  yield* all.where((g) => g.length > 1);
}

bool _onLine(CadLine l, CadVec3 p, double tolerance) {
  final along = (l.end - l.start).normalized();
  return (p - l.start).cross(along).length <= tolerance;
}

/// Groups of two or more circles and arcs of [entities] on the same circle,
/// with at least one arc.
Iterable<List<CadEntity>> _arcsTogether(
  List<CadEntity> entities,
  double tolerance,
) sync* {
  final cell = tolerance * 1024;
  final groups = <(Object, int, int), List<List<CadEntity>>>{};
  final all = <List<CadEntity>>[];
  (CadVec3, double) circle(CadEntity e) => switch (e) {
    CadCircle(:final center, :final radius) ||
    CadArc(:final center, :final radius) => (center, radius),
    _ => throw ArgumentError.value(e),
  };
  for (final e in entities) {
    if (e is! CadCircle && e is! CadArc || curvesOf(e).isEmpty) continue;
    final (center, radius) = circle(e);
    if (radius <= tolerance) continue;
    final key = _propsKey(e.props);
    final x = (center.x / cell).floor(), y = (center.y / cell).floor();
    List<CadEntity>? found;
    for (var dx = -1; dx <= 1; dx++) {
      for (var dy = -1; dy <= 1; dy++) {
        for (final g
            in groups[(key, x + dx, y + dy)] ?? const <List<CadEntity>>[]) {
          final (c, r) = circle(g.first);
          if ((c - center).length <= tolerance &&
              (r - radius).abs() <= tolerance) {
            found = g;
          }
        }
      }
    }
    if (found != null) {
      found.add(e);
    } else {
      final g = [e];
      all.add(g);
      (groups[(key, x, y)] ??= []).add(g);
    }
  }
  yield* all.where((g) => g.length > 1 && g.any((e) => e is CadArc));
}
