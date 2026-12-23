import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'view_clip.dart';

/// A stretch left out of a view of something long, in the view's own X, or
/// its Y when [level]. The two ends come together as far as the gap of the
/// view it is of.
class ViewBreak {
  const ViewBreak(this.from, this.to, {this.level = false});

  final double from, to;

  /// Whether it goes across the view, and takes away from its height.
  final bool level;

  List<Object?> toJson() => [level ? 'y' : 'x', from, to];

  factory ViewBreak.fromJson(Object? json) {
    if (json case ['x' || 'y', final num from, final num to] when from < to) {
      return ViewBreak(
        from.toDouble(),
        to.toDouble(),
        level: (json as List).first == 'y',
      );
    }
    throw const FormatException('Not a break this app knows');
  }
}

/// Where things are in a view with [breaks] that leave gaps of [gap]. What is
/// on both sides of a break moves in by as much.
class BrokenView {
  BrokenView(List<ViewBreak> breaks, double gap)
    : _x = _Axis([
        for (final b in breaks)
          if (!b.level) b,
      ], gap),
      _y = _Axis([
        for (final b in breaks)
          if (b.level) b,
      ], gap);

  final _Axis _x, _y;

  /// Where the point [p] of the whole view is in the broken one.
  CadVec3 place(CadVec3 p) => CadVec3(_x.place(p.x), _y.place(p.y));

  /// Which point of the whole view is at [p] in the broken one.
  CadVec3 whole(CadVec3 p) => CadVec3(_x.whole(p.x), _y.whole(p.y));

  /// Whether [p] of the whole view is in what is left out.
  bool leavesOut(CadVec3 p) => _x.leavesOut(p.x) || _y.leavesOut(p.y);

  /// What is left of [entities], which reach from [lo] to [hi], moved together
  /// and with zigzag lines at the breaks. Those are [props], and [over] longer
  /// at both ends.
  List<CadEntity> draw(
    List<CadEntity> entities,
    CadVec3 lo,
    CadVec3 hi, {
    required CadEntityProps props,
    required double over,
  }) {
    final (a, b) = (place(lo), place(hi));
    return [
      for (final (x0, x1) in _x.kept)
        for (final (y0, y1) in _y.kept)
          for (final e in ClipArea.box(x0, y0, x1, y1).clip(entities))
            _moved(e, CadVec3(_x.shift(x0, x1), _y.shift(y0, y1))),
      for (final x in _x.ends)
        _zigzag([
          for (final t in _wave(a.y - over, b.y + over, over))
            CadPolylineVertex(x + t.$2, t.$1),
        ], props),
      for (final y in _y.ends)
        _zigzag([
          for (final t in _wave(a.x - over, b.x + over, over))
            CadPolylineVertex(t.$1, y + t.$2),
        ], props),
    ];
  }

  static CadEntity _zigzag(List<CadPolylineVertex> v, CadEntityProps props) =>
      CadPolyline(props, vertices: v);

  /// A line from [a] to [b] with a kink in its middle, a third of [size] to
  /// both sides.
  static List<(double, double)> _wave(double a, double b, double size) {
    final m = (a + b) / 2, k = size / 3;
    return [
      (a, 0),
      (m - k, 0),
      (m - k / 2, k),
      (m + k / 2, -k),
      (m + k, 0),
      (b, 0),
    ];
  }
}

class _Axis {
  _Axis(List<ViewBreak> breaks, this._gap) {
    // Those that overlap are one.
    for (final b in [...breaks]..sort((a, b) => a.from.compareTo(b.from))) {
      if (_out.isNotEmpty && b.from <= _out.last.$2) {
        _out.last = (_out.last.$1, math.max(_out.last.$2, b.to));
      } else {
        _out.add((b.from, b.to));
      }
    }
    // Nothing is won by a gap wider than what is left out.
    _out.removeWhere((b) => b.$2 - b.$1 <= _gap);
  }

  final double _gap;
  final _out = <(double, double)>[];

  double _less((double, double) b) => b.$2 - b.$1 - _gap;

  double place(double v) {
    var to = v;
    for (final b in _out) {
      final half = _less(b) / 2;
      if (v <= b.$1) {
        to += half;
      } else if (v >= b.$2) {
        to -= half;
      } else {
        to += half - 2 * half * (v - b.$1) / (b.$2 - b.$1);
      }
    }
    return to;
  }

  double whole(double v) {
    for (final b in _out) {
      final (p, q) = (place(b.$1), place(b.$2));
      if (v < p) return v - p + b.$1;
      if (v <= q) return b.$1 + (v - p) / (q - p) * (b.$2 - b.$1);
    }
    return _out.isEmpty ? v : v - place(_out.last.$2) + _out.last.$2;
  }

  bool leavesOut(double v) {
    final near = 1e-6 * _gap;
    return _out.any((b) => v > b.$1 + near && v < b.$2 - near);
  }

  /// The stretches that stay.
  List<(double, double)> get kept => [
    for (var i = 0; i <= _out.length; i++)
      (
        i == 0 ? double.negativeInfinity : _out[i - 1].$2,
        i == _out.length ? double.infinity : _out[i].$1,
      ),
  ];

  /// How far what stays from [a] to [b] moves.
  double shift(double a, double b) => a.isFinite
      ? place(a) - a
      : b.isFinite
      ? place(b) - b
      : 0;

  /// Where the breaks start and end once it is broken.
  List<double> get ends => [
    for (final b in _out) ...[place(b.$1), place(b.$2)],
  ];
}

CadEntity _moved(CadEntity e, CadVec3 by) => switch (e) {
  CadLine() => CadLine(e.props, start: e.start + by, end: e.end + by),
  CadCircle() => CadCircle(e.props, center: e.center + by, radius: e.radius),
  CadArc() => CadArc(
    e.props,
    center: e.center + by,
    radius: e.radius,
    startAngle: e.startAngle,
    endAngle: e.endAngle,
  ),
  CadEllipse() => CadEllipse(
    e.props,
    center: e.center + by,
    majorAxis: e.majorAxis,
    ratio: e.ratio,
    startParam: e.startParam,
    endParam: e.endParam,
  ),
  CadPolyline() => CadPolyline(
    e.props,
    vertices: _movedLoop(e.vertices, by),
    closed: e.closed,
  ),
  CadHatch() => CadHatch(
    e.props,
    loops: [for (final l in e.loops) _movedLoop(l, by)],
    solid: e.solid,
    pattern: e.pattern,
    patternLines: e.patternLines,
  ),
  _ => e,
};

List<CadPolylineVertex> _movedLoop(List<CadPolylineVertex> l, CadVec3 by) => [
  for (final v in l) CadPolylineVertex(v.x + by.x, v.y + by.y, bulge: v.bulge),
];
