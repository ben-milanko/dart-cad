import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'profile.dart';

/// An area of a view without hollows, to leave out what is beside it.
class ClipArea {
  const ClipArea._(this._outside, this._sides);

  /// Inside a circle.
  factory ClipArea.circle(CadVec3 center, double radius) {
    const n = 144;
    return ClipArea._((p) => (p - center).length - radius, [
      for (var i = 0; i < n; i++)
        () {
          final a = 2 * math.pi * i / n;
          final out = CadVec3(math.cos(a), math.sin(a));
          return (out, center.dot(out) + radius);
        }(),
    ]);
  }

  /// Between these two corners. One that is infinite is no limit.
  factory ClipArea.box(double x0, double y0, double x1, double y1) {
    final sides = [
      if (x0.isFinite) (const CadVec3(-1, 0), -x0),
      if (y0.isFinite) (const CadVec3(0, -1), -y0),
      if (x1.isFinite) (const CadVec3(1, 0), x1),
      if (y1.isFinite) (const CadVec3(0, 1), y1),
    ];
    return ClipArea._(
      (p) => sides.fold(
        double.negativeInfinity,
        (far, s) => math.max(far, p.dot(s.$1) - s.$2),
      ),
      sides,
    );
  }

  /// How far a point is outside, less than nothing inside.
  final double Function(CadVec3 p) _outside;

  /// Lines round it: which way is out, and how far out they are.
  final List<(CadVec3, double)> _sides;

  /// What of the lines, arcs, curves and hatches [entities] is in it, each
  /// with its own properties. Anything else stays whole.
  List<CadEntity> clip(Iterable<CadEntity> entities) => [
    for (final e in entities)
      ...switch (e) {
        CadLine() => [
          for (final (a, b) in _along(e.start, e.end))
            CadLine(e.props, start: a, end: b),
        ],
        CadCircle() => [
          for (final (a, b) in _round(
            (t) => e.center + _way(t) * e.radius,
            0,
            2 * math.pi,
          ))
            b - a > _turn
                ? e
                : CadArc(
                    e.props,
                    center: e.center,
                    radius: e.radius,
                    startAngle: a % (2 * math.pi),
                    endAngle: b % (2 * math.pi),
                  ),
        ],
        CadArc() => () {
          final sweep = (e.endAngle - e.startAngle) % (2 * math.pi);
          return [
            for (final (a, b) in _round(
              (t) => e.center + _way(t) * e.radius,
              e.startAngle,
              e.startAngle + sweep,
            ))
              CadArc(
                e.props,
                center: e.center,
                radius: e.radius,
                startAngle: a % (2 * math.pi),
                endAngle: b % (2 * math.pi),
              ),
          ];
        }(),
        CadEllipse() => () {
          final m = e.majorAxis, n = CadVec3(-m.y, m.x) * e.ratio;
          return [
            for (final (a, b) in _round(
              (t) => e.center + m * math.cos(t) + n * math.sin(t),
              e.startParam,
              e.endParam,
            ))
              CadEllipse(
                e.props,
                center: e.center,
                majorAxis: m,
                ratio: e.ratio,
                startParam: a,
                endParam: b,
              ),
          ];
        }(),
        CadPolyline() => _polyline(e),
        CadHatch() => () {
          final loops = [
            for (final l in e.loops)
              if (_loop(l) case final cut when cut.length > 2) cut,
          ];
          return [
            if (loops.isNotEmpty)
              CadHatch(
                e.props,
                loops: loops,
                solid: e.solid,
                pattern: e.pattern,
                patternLines: e.patternLines,
              ),
          ];
        }(),
        _ => [e],
      },
  ];

  static const _turn = 2 * math.pi - 1e-9;

  static CadVec3 _way(double t) => CadVec3(math.cos(t), math.sin(t));

  /// Where between [inside] and [out] something goes out.
  double _edge(double Function(double t) f, double inside, double out) {
    for (var i = 0; i < 60; i++) {
      final m = (inside + out) / 2;
      f(m) <= 0 ? inside = m : out = m;
    }
    return inside;
  }

  /// The part of a straight line in it: one, or none.
  List<(CadVec3, CadVec3)> _along(CadVec3 a, CadVec3 b) {
    double f(double t) => _outside(a + (b - a) * t);
    var from = 0.0, to = 1.0;
    // Its middle is where the line is furthest in.
    for (var i = 0; i < 100; i++) {
      final p = from + (to - from) / 3, q = to - (to - from) / 3;
      f(p) < f(q) ? to = q : from = p;
    }
    final middle = (from + to) / 2;
    if (f(middle) >= 0) return const [];
    final start = f(0) <= 0 ? 0.0 : _edge(f, middle, 0);
    final end = f(1) <= 0 ? 1.0 : _edge(f, middle, 1);
    CadVec3 at(double t) => t == 0
        ? a
        : t == 1
        ? b
        : a + (b - a) * t;
    return [(at(start), at(end))];
  }

  /// The stretches of a curve in it. One that goes all the way round isn't
  /// broken where it starts.
  List<(double, double)> _round(
    CadVec3 Function(double t) at,
    double from,
    double to,
  ) {
    double f(double t) => _outside(at(t));
    const n = 180;
    final out = <(double, double)>[];
    double? start = f(from) <= 0 ? from : null;
    var last = from;
    for (var i = 1; i <= n; i++) {
      final t = i == n ? to : from + (to - from) * i / n;
      final inside = f(t) <= 0;
      if (inside && start == null) start = _edge(f, t, last);
      if (!inside && start != null) {
        out.add((start, _edge(f, last, t)));
        start = null;
      }
      last = t;
    }
    if (start != null) out.add((start, to));
    if (out.length > 1 &&
        to - from > _turn &&
        out.first.$1 == from &&
        out.last.$2 == to) {
      final first = out.removeAt(0);
      out.last = (out.last.$1, first.$2 + 2 * math.pi);
    }
    return out;
  }

  /// Pieces of a line of straight steps.
  List<CadEntity> _polyline(CadPolyline e) {
    final points = [
      for (final v in e.vertices) CadVec3(v.x, v.y),
      if (e.closed) CadVec3(e.vertices.first.x, e.vertices.first.y),
    ];
    final out = <List<CadVec3>>[];
    for (var i = 1; i < points.length; i++) {
      for (final (a, b) in _along(points[i - 1], points[i])) {
        if (out.isNotEmpty && (out.last.last - a).length < 1e-9) {
          out.last.add(b);
        } else {
          out.add([a, b]);
        }
      }
    }
    return [
      for (final l in out)
        CadPolyline(
          e.props,
          vertices: [for (final p in l) CadPolylineVertex(p.x, p.y)],
        ),
    ];
  }

  /// [loop] cut off at every side. What is in several pieces hangs together
  /// along the sides, which fills the same.
  List<CadPolylineVertex> _loop(List<CadPolylineVertex> loop) {
    if (loop.isEmpty) return const [];
    var size = 0.0;
    for (final v in loop) {
      size = math.max(size, (v.x - loop.first.x).abs());
      size = math.max(size, (v.y - loop.first.y).abs());
    }
    var points = [
      for (final v in flattenLoop(loop, tolerance: 1e-4 * size + 1e-12))
        CadVec3(v.x, v.y),
    ];
    for (final (out, far) in _sides) {
      if (points.isEmpty) break;
      final next = <CadVec3>[];
      var a = points.last;
      var da = a.dot(out) - far;
      for (final b in points) {
        final db = b.dot(out) - far;
        if (da * db < 0) next.add(a + (b - a) * (da / (da - db)));
        if (db <= 0) next.add(b);
        a = b;
        da = db;
      }
      points = next;
    }
    return [for (final p in points) CadPolylineVertex(p.x, p.y)];
  }
}
