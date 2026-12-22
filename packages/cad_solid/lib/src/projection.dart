import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';
import 'mesh_cut.dart';
import 'part_edges.dart';

/// The directions a workshop drawing shows a part from. The front looks
/// along +Y with Z up, as in AutoCAD.
enum ViewDirection {
  front(CadVec3(1, 0, 0), CadVec3(0, 0, 1)),
  back(CadVec3(-1, 0, 0), CadVec3(0, 0, 1)),
  left(CadVec3(0, -1, 0), CadVec3(0, 0, 1)),
  right(CadVec3(0, 1, 0), CadVec3(0, 0, 1)),
  top(CadVec3(1, 0, 0), CadVec3(0, 1, 0)),
  bottom(CadVec3(1, 0, 0), CadVec3(0, -1, 0)),
  isoSouthWest(CadVec3(_h, -_h, 0), CadVec3(_s, _s, _u)),
  isoSouthEast(CadVec3(_h, _h, 0), CadVec3(-_s, _s, _u)),
  isoNorthEast(CadVec3(-_h, _h, 0), CadVec3(-_s, -_s, _u)),
  isoNorthWest(CadVec3(-_h, -_h, 0), CadVec3(_s, -_s, _u));

  const ViewDirection(this.across, this.up);

  static const _h = 0.7071067811865476; // sqrt(1/2)
  static const _s = 0.408248290463863; // sqrt(1/6)
  static const _u = 0.816496580927726; // sqrt(2/3)

  /// Unit vectors of the part that point right and up on the sheet.
  final CadVec3 across, up;

  bool get isometric => index >= isoSouthWest.index;

  /// The part's coordinates to the view's: X right, Y up and Z towards the
  /// viewer, with the same origin.
  Frame3 get frame => Frame3(CadVec3.zero, across, up, across.cross(up));
}

/// How a line of a view is drawn, the strongest first: where two fall on
/// each other, the weaker one is left out.
enum ViewLine {
  visible,

  /// Where a flat side runs smoothly into a bend, and nothing is in front.
  tangent,
  hidden,
}

/// A part drawn as lines and arcs, seen from one direction.
class PartView {
  const PartView(this.lines, this.regions);

  /// Lines, arcs, circles, ellipses and polylines in the view's X and Y at
  /// the part's own size, with default properties.
  final Map<ViewLine, List<CadEntity>> lines;

  /// Material that a section cuts through, to be hatched.
  final List<CutRegion> regions;
}

/// Draws [mesh] as seen in [view] (its X right, Y up and Z towards the
/// viewer), with the lines behind something as [ViewLine.hidden].
///
/// With [section], what is on the side its Z axis points to is taken away
/// first. For its cut faces to have their true shape, that axis has to be
/// the view's.
PartView projectPart(TriMesh mesh, Frame3 view, {Frame3? section}) {
  var regions = const <CutRegion>[];
  if (section != null) {
    final cut = cutMesh(mesh, section);
    mesh = cut.mesh;
    CadPolylineVertex move(CadPolylineVertex v) {
      final p = view.local(section.at(v.x, v.y));
      return CadPolylineVertex(p.x, p.y);
    }

    regions = [
      for (final r in cut.regions)
        (
          outer: [for (final v in r.outer) move(v)],
          holes: [
            for (final h in r.holes) [for (final v in h) move(v)],
          ],
        ),
    ];
  }
  if (mesh.triangleCount == 0) return PartView(const {}, regions);
  return PartView(_Projector(mesh, view).run(), regions);
}

const _none = CadEntityProps();

class _Projector {
  _Projector(this.mesh, this.view)
    : points = [for (final p in mesh.points) view.local(p)] {
    final (lo, hi) = mesh.bounds;
    size = (hi - lo).length;
    near = 1e-7 * size;
    _front();
  }

  final TriMesh mesh;
  final Frame3 view;

  /// In the view's coordinates.
  final List<CadVec3> points;
  late final double size;

  /// Points closer than this are the same.
  late final double near;

  /// 1 for a triangle that faces the viewer, -1 for one that faces away and
  /// 0 for one seen edge on.
  late final Int8List facing;

  late final _Grid grid;

  void _front() {
    final n = mesh.triangleCount;
    facing = Int8List(n);
    for (var i = 0; i < n; i++) {
      final (a, b, c) = _corners(i);
      final normal = (b - a).cross(c - a);
      // The sine of the angle to the line of sight.
      final z = normal.length == 0 ? 0.0 : normal.z / normal.length;
      facing[i] = z.abs() < 1e-6 ? 0 : z.sign.toInt();
    }
    // What hides a line in a closed mesh always faces the viewer.
    final closed = mesh.isClosed;
    grid = _Grid(points, mesh.triangles, [
      for (var i = 0; i < n; i++)
        if (closed ? facing[i] > 0 : facing[i] != 0) i,
    ]);
  }

  (CadVec3, CadVec3, CadVec3) _corners(int i) => (
    points[mesh.triangles[i * 3]],
    points[mesh.triangles[i * 3 + 1]],
    points[mesh.triangles[i * 3 + 2]],
  );

  final _straight = _Straights();
  final _round = <_RoundLine>[];

  Map<ViewLine, List<CadEntity>> run() {
    partEdges(mesh).forEach(_edge);
    final sharp = mesh.creases().toSet();
    // Where a round side turns away from the viewer, or runs into a flat one
    // that does.
    for (final MapEntry(key: (a, b), :value) in mesh.edgeTriangles().entries) {
      if (value.length != 2 || sharp.contains((a, b))) continue;
      if (facing[value[0]] == facing[value[1]]) continue;
      _steps(points[a], points[b], ViewLine.visible, free: true);
    }
    return _collect();
  }

  void _edge(PartEdge e) {
    final kind = e.tangent ? ViewLine.tangent : ViewLine.visible;
    final steps = [for (final p in e.points) view.local(p)];
    if (e is RoundEdge) {
      final axis = CadVec3(
        e.frame.z.dot(view.x),
        e.frame.z.dot(view.y),
        e.frame.z.dot(view.z),
      );
      // Seen edge on, a circle is a straight line.
      if (axis.z.abs() > 1e-6) {
        final line = _roundLine(e, axis);
        for (var i = 1; i < steps.length; i++) {
          final from = e.angleOf(e.points[i - 1]);
          var turn = e.angleOf(e.points[i]) - from;
          if (turn < 0) turn += 2 * math.pi;
          for (final (t0, t1, hidden) in _visibility(steps[i - 1], steps[i])) {
            // Along the chord rather than the arc; the difference matters
            // only between the ends.
            double angle(double t) {
              final h = turn / 2;
              return from + h + math.atan((2 * t - 1) * math.tan(h));
            }

            line.add(hidden ? ViewLine.hidden : kind, angle(t0), angle(t1));
          }
        }
        return;
      }
    }
    for (var i = 1; i < steps.length; i++) {
      _steps(steps[i - 1], steps[i], kind, free: e is FreeEdge);
    }
  }

  void _steps(CadVec3 a, CadVec3 b, ViewLine kind, {required bool free}) {
    if (_flat(b - a) <= near) return;
    for (final (t0, t1, hidden) in _visibility(a, b)) {
      _straight.add(
        hidden ? ViewLine.hidden : kind,
        a + (b - a) * t0,
        a + (b - a) * t1,
        near: near,
        free: free,
      );
    }
  }

  static double _flat(CadVec3 v) => math.sqrt(v.x * v.x + v.y * v.y);

  /// The stretches of [a] to [b] that are hidden and those that aren't, as
  /// fractions.
  List<(double, double, bool)> _visibility(CadVec3 a, CadVec3 b) {
    final d = b - a;
    final length = _flat(d);
    if (length <= near) return const [];
    final hidden = <(double, double)>[];
    for (final i in grid.along(a, b)) {
      final (p, q, r) = _corners(i);
      if (math.max(p.z, math.max(q.z, r.z)) <= math.min(a.z, b.z) + near) {
        continue;
      }
      // The sides are let out by a hair, which at a sharp corner reaches far
      // past it. Nothing beyond the corners is hidden.
      double reach(CadVec3 v) =>
          ((v.x - a.x) * d.x + (v.y - a.y) * d.y) / (length * length);
      final s0 = reach(p), s1 = reach(q), s2 = reach(r), hair = near / length;
      var from = math.max(0.0, math.min(s0, math.min(s1, s2)) - hair);
      var to = math.min(1.0, math.max(s0, math.max(s1, s2)) + hair);
      final sign = facing[i];
      for (final (s, e) in [(p, q), (q, r), (r, p)]) {
        final ex = e.x - s.x, ey = e.y - s.y;
        final l = math.sqrt(ex * ex + ey * ey) * sign;
        if (l == 0) continue;
        // How far inside this side the ends are.
        final u = (ex * (a.y - s.y) - ey * (a.x - s.x)) / l + near;
        final v = (ex * (b.y - s.y) - ey * (b.x - s.x)) / l + near;
        if (u < 0 && v < 0) {
          to = -1;
          break;
        }
        if (u < 0) from = math.max(from, u / (u - v));
        if (v < 0) to = math.min(to, u / (u - v));
      }
      if (from >= to) continue;
      // How far the triangle's plane is in front.
      final n = (q - p).cross(r - p);
      double ahead(double t) {
        final x = a + d * t - p;
        return -(n.x * x.x + n.y * x.y) / n.z - x.z;
      }

      final f = ahead(from) - near * 10, g = ahead(to) - near * 10;
      if (f <= 0 && g <= 0) continue;
      final cross = f == g ? from : from + (to - from) * f / (f - g);
      if (f <= 0) from = cross;
      if (g <= 0) to = cross;
      if (from < to) hidden.add((from, to));
    }
    hidden.sort((x, y) => x.$1.compareTo(y.$1));
    final gap = 4 * near / length;
    final out = <(double, double, bool)>[];
    var at = 0.0;
    for (final (from, to) in hidden) {
      if (to <= at) continue;
      if (from > at + gap) out.add((at, from, false));
      final start = from > at + gap ? from : at;
      if (out.isNotEmpty && out.last.$3) {
        out.last = (out.last.$1, to, true);
      } else {
        out.add((start, to, true));
      }
      at = to;
    }
    if (at < 1 - gap) {
      out.add((at, 1, false));
    } else if (out.isNotEmpty) {
      out.last = (out.last.$1, 1, out.last.$3);
    }
    return out;
  }

  _RoundLine _roundLine(RoundEdge e, CadVec3 axis) {
    final up = axis.z > 0 ? axis : axis * -1;
    final center = view.local(e.frame.origin);
    // The longest radius lies square to the axis, across the view.
    final flat = axis.z.abs() > 1 - 1e-12;
    final major = flat
        ? const CadVec3(1, 0, 0)
        : CadVec3(-up.y, up.x).normalized();
    final frame = Frame3(center, major, up.cross(major), up);
    for (final r in _round) {
      final f = r.frame;
      if (CadVec3(f.origin.x - center.x, f.origin.y - center.y).length <=
              10 * near &&
          (r.radius - e.radius).abs() <= 10 * near &&
          (f.z - up).length < 1e-6) {
        return r..turn(e, view);
      }
    }
    final line = _RoundLine(frame, e.radius, flat: flat)..turn(e, view);
    _round.add(line);
    return line;
  }

  Map<ViewLine, List<CadEntity>> _collect() {
    final out = {for (final k in ViewLine.values) k: <CadEntity>[]};
    for (final r in _round) {
      r.collect(out, near);
    }
    _straight.collect(out, near);
    out.removeWhere((_, list) => list.isEmpty);
    return out;
  }
}

/// Everything drawn along one circle or ellipse.
class _RoundLine {
  _RoundLine(this.frame, this.radius, {required this.flat});

  final Frame3 frame;
  final double radius;

  /// Seen square on, so that it is a circle.
  final bool flat;
  final spans = {for (final k in ViewLine.values) k: <(double, double)>[]};

  double _from = 0;
  double _way = 1;

  /// Gets ready for angles counted from the start of [e].
  void turn(RoundEdge e, Frame3 view) {
    CadVec3 seen(CadVec3 v) =>
        CadVec3(v.dot(view.x), v.dot(view.y), v.dot(view.z));
    final x = seen(e.frame.x);
    _from = math.atan2(x.dot(frame.y), x.dot(frame.x));
    _way = seen(e.frame.z).dot(frame.z) > 0 ? 1 : -1;
  }

  void add(ViewLine kind, double a, double b) {
    final from = _from + _way * (_way > 0 ? a : b);
    final start = from % (2 * math.pi), end = start + (b - a);
    spans[kind]!.add((start, math.min(end, 2 * math.pi)));
    if (end > 2 * math.pi) spans[kind]!.add((0, end - 2 * math.pi));
  }

  void collect(Map<ViewLine, List<CadEntity>> out, double near) {
    final gap = math.max(1e-6, 10 * near / radius);
    var taken = <(double, double)>[];
    for (final k in ViewLine.values) {
      final own = _less(_union(spans[k]!, gap), taken, gap);
      taken = _union([...taken, ...own], gap);
      // The start of the circle isn't an end.
      if (own.length > 1 &&
          own.first.$1 < gap &&
          own.last.$2 > 2 * math.pi - gap) {
        final last = own.removeLast();
        own.first = (last.$1, own.first.$2 + 2 * math.pi);
      }
      for (final (a, b) in own) {
        out[k]!.add(_entity(a, b, gap));
      }
    }
  }

  CadEntity _entity(double a, double b, double gap) {
    final full = b - a > 2 * math.pi - gap;
    final c = CadVec3(frame.origin.x, frame.origin.y);
    if (!flat) {
      return CadEllipse(
        _none,
        center: c,
        majorAxis: CadVec3(frame.x.x, frame.x.y) * radius,
        ratio: frame.z.z,
        startParam: full ? 0 : a,
        endParam: full ? 2 * math.pi : b,
      );
    }
    return full
        ? CadCircle(_none, center: c, radius: radius)
        : CadArc(
            _none,
            center: c,
            radius: radius,
            startAngle: a,
            endAngle: b % (2 * math.pi),
          );
  }
}

/// [spans] sorted, with those that touch joined.
List<(double, double)> _union(List<(double, double)> spans, double gap) {
  final out = <(double, double)>[];
  for (final (a, b) in [...spans]..sort((x, y) => x.$1.compareTo(y.$1))) {
    if (out.isNotEmpty && a <= out.last.$2 + gap) {
      out.last = (out.last.$1, math.max(out.last.$2, b));
    } else {
      out.add((a, b));
    }
  }
  return out;
}

/// What of [spans] isn't in [taken]. Both are sorted and don't overlap.
List<(double, double)> _less(
  List<(double, double)> spans,
  List<(double, double)> taken,
  double gap,
) {
  final out = <(double, double)>[];
  for (final (a, b) in spans) {
    var at = a;
    for (final (c, d) in taken) {
      if (d <= at) continue;
      if (c >= b) break;
      if (c > at + gap) out.add((at, c));
      at = math.max(at, d);
    }
    if (b > at + gap) out.add((at, b));
  }
  return out;
}

/// Everything drawn along one straight line of the sheet.
class _Straight {
  _Straight(this.origin, this.way);

  final CadVec3 origin, way;
  final spans = {for (final k in ViewLine.values) k: <(double, double)>[]};

  /// Whether all of it is steps of curves.
  bool free = true;
}

class _Straights {
  final _lines = <_Straight>[];
  final _near = <(int, int), List<_Straight>>{};

  void add(
    ViewLine kind,
    CadVec3 a,
    CadVec3 b, {
    required double near,
    required bool free,
  }) {
    final p = CadVec3(a.x, a.y), q = CadVec3(b.x, b.y);
    var way = (q - p).normalized();
    if (way.x < -1e-9 || (way.x < 1e-9 && way.y < 0)) way = way * -1;
    // Sorted by direction, and by how far the line passes from the origin.
    final turn = (math.atan2(way.y, way.x) / 1e-3).round();
    final off = (way.x * p.y - way.y * p.x) / (near * 1e5);
    _Straight? line;
    for (final t in [turn, turn - 1, turn + 1]) {
      for (final o in [off.floor(), off.floor() - 1, off.floor() + 1]) {
        for (final l in _near[(t, o)] ?? const <_Straight>[]) {
          final d = l.way.cross(p - l.origin).z.abs();
          final e = l.way.cross(q - l.origin).z.abs();
          if (d <= 10 * near && e <= 10 * near) {
            line = l;
          }
        }
      }
    }
    if (line == null) {
      line = _Straight(p, way);
      _lines.add(line);
      (_near[(turn, off.floor())] ??= []).add(line);
    }
    if (!free) line.free = false;
    final s = (p - line.origin).dot(line.way);
    final t = (q - line.origin).dot(line.way);
    line.spans[kind]!.add((math.min(s, t), math.max(s, t)));
  }

  void collect(Map<ViewLine, List<CadEntity>> out, double near) {
    final gap = 10 * near;
    final steps = {for (final k in ViewLine.values) k: <(CadVec3, CadVec3)>[]};
    for (final l in _lines) {
      var taken = <(double, double)>[];
      for (final k in ViewLine.values) {
        final own = _less(_union(l.spans[k]!, gap), taken, gap);
        taken = _union([...taken, ...own], gap);
        for (final (s, t) in own) {
          final a = l.origin + l.way * s, b = l.origin + l.way * t;
          if (l.free) {
            steps[k]!.add((a, b));
          } else {
            out[k]!.add(CadLine(_none, start: a, end: b));
          }
        }
      }
    }
    for (final k in ViewLine.values) {
      out[k]!.addAll(_joined(steps[k]!, gap));
    }
  }

  /// Steps of curves, end to end as polylines.
  static Iterable<CadEntity> _joined(
    List<(CadVec3, CadVec3)> steps,
    double near,
  ) sync* {
    final cells = <(int, int), List<(int, CadVec3)>>{};
    (int, int) cell(CadVec3 p) =>
        ((p.x / near / 4).round(), (p.y / near / 4).round());
    for (final (i, (a, b)) in steps.indexed) {
      (cells[cell(a)] ??= []).add((i, b));
      (cells[cell(b)] ??= []).add((i, a));
    }
    final used = List.filled(steps.length, false);
    (int, CadVec3)? next(CadVec3 p, CadVec3 from) {
      final (x, y) = cell(p);
      final found = [
        for (var i = x - 1; i <= x + 1; i++)
          for (var j = y - 1; j <= y + 1; j++)
            for (final (k, q) in cells[(i, j)] ?? const <(int, CadVec3)>[])
              if (!used[k]) (k, q),
      ];
      // Round a gentle bend only, and not where three meet.
      if (found.length != 1) return null;
      final turn = _bend(p - from, found[0].$2 - p);
      return turn < math.pi / 6 ? found[0] : null;
    }

    for (var i = 0; i < steps.length; i++) {
      if (used[i]) continue;
      used[i] = true;
      var chain = [steps[i].$1, steps[i].$2];
      for (var end = 0; end < 2; end++) {
        var on = next(chain.last, chain[chain.length - 2]);
        while (on != null) {
          used[on.$1] = true;
          chain.add(on.$2);
          on = next(chain.last, chain[chain.length - 2]);
        }
        chain = chain.reversed.toList();
      }
      if (chain.length == 2) {
        yield CadLine(_none, start: chain[0], end: chain[1]);
        continue;
      }
      final closed = (chain.first - chain.last).length <= 4 * near;
      if (closed) chain.removeLast();
      yield CadPolyline(
        _none,
        vertices: [for (final p in chain) CadPolylineVertex(p.x, p.y)],
        closed: closed,
      );
    }
  }

  static double _bend(CadVec3 a, CadVec3 b) =>
      math.atan2(a.cross(b).length, a.dot(b));
}

/// Finds the triangles a line passes in front of or behind.
class _Grid {
  _Grid(List<CadVec3> points, List<int> triangles, List<int> use)
    : _seen = Int32List(triangles.length ~/ 3) {
    final b = CadBounds();
    for (final p in points) {
      b.add(p.x, p.y);
    }
    _x = b.minX;
    _y = b.minY;
    _n = math.sqrt(use.length).ceil().clamp(1, 256);
    _w = math.max(b.width, 1e-300) / _n;
    _h = math.max(b.height, 1e-300) / _n;
    _cells = List.generate(_n * _n, (_) => []);
    for (final t in use) {
      final box = CadBounds();
      for (var k = 0; k < 3; k++) {
        final p = points[triangles[t * 3 + k]];
        box.add(p.x, p.y);
      }
      for (var j = _row(box.minY, -1); j <= _row(box.maxY, 1); j++) {
        for (var i = _column(box.minX, -1); i <= _column(box.maxX, 1); i++) {
          _cells[j * _n + i].add(t);
        }
      }
    }
  }

  late final double _x, _y, _w, _h;
  late final int _n;
  late final List<List<int>> _cells;
  final Int32List _seen;
  int _query = 0;

  // A little to the side of a cell's edge counts as in both.
  int _column(double x, int side) =>
      ((x - _x) / _w + side * 1e-3).floor().clamp(0, _n - 1);
  int _row(double y, int side) =>
      ((y - _y) / _h + side * 1e-3).floor().clamp(0, _n - 1);

  Iterable<int> along(CadVec3 a, CadVec3 b) sync* {
    _query++;
    final (lo, hi) = a.y <= b.y ? (a, b) : (b, a);
    final first = _row(lo.y, -1), last = _row(hi.y, 1);
    final slope = hi.y == lo.y ? 0.0 : (hi.x - lo.x) / (hi.y - lo.y);
    for (var j = first; j <= last; j++) {
      // The stretch of the line in this row of cells.
      var x0 = lo.x, x1 = hi.x;
      if (last > first) {
        final y0 = math.max(lo.y, _y + (j - 0.01) * _h);
        final y1 = math.min(hi.y, _y + (j + 1.01) * _h);
        x0 = lo.x + (y0 - lo.y) * slope;
        x1 = lo.x + (y1 - lo.y) * slope;
      }
      final from = _column(math.min(x0, x1), -1);
      final to = _column(math.max(x0, x1), 1);
      for (var i = from; i <= to; i++) {
        for (final t in _cells[j * _n + i]) {
          if (_seen[t] == _query) continue;
          _seen[t] = _query;
          yield t;
        }
      }
    }
  }
}
