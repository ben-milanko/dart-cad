import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'modify.dart';

const _tau = 2 * math.pi;

typedef _P = (double, double);

double _norm(double a) {
  final t = a % _tau;
  return t < 0 ? t + _tau : t;
}

double _dist(_P a, _P b) {
  final dx = a.$1 - b.$1, dy = a.$2 - b.$2;
  return math.sqrt(dx * dx + dy * dy);
}

double _cross(_P a, _P b) => a.$1 * b.$2 - a.$2 * b.$1;
double _dot(_P a, _P b) => a.$1 * b.$1 + a.$2 * b.$2;

/// [e] offset by [d] towards (px, py), for lines, circles, arcs and
/// plan-view polylines (AutoCAD's OFFSET).
///
/// A polyline can come apart into several, and nothing is left (an empty
/// list) when the distance is more than the shape has room for. Null when
/// [e] can't be offset at all.
///
/// The gap at an outside corner is closed by extending the segments
/// either side until they meet, or by an arc round the corner when they
/// don't.
List<CadEntity>? offsetEntity(CadEntity e, double d, double px, double py) {
  switch (e) {
    case CadLine(:final start, :final end):
      final dx = end.x - start.x, dy = end.y - start.y;
      final length = math.sqrt(dx * dx + dy * dy);
      if (length == 0) return null;
      final side = dx * (py - start.y) - dy * (px - start.x) >= 0 ? d : -d;
      final move = CadVec3(-dy / length * side, dx / length * side);
      return [CadLine(e.props, start: start + move, end: end + move)];
    case CadCircle(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      final outside = _dist((center.x, center.y), (px, py)) > radius;
      final r = outside ? radius + d : radius - d;
      return [if (r > 0) CadCircle(e.props, center: center, radius: r)];
    case CadArc(:final center, :final radius, :final normal)
        when normal.isUnitZ:
      final outside = _dist((center.x, center.y), (px, py)) > radius;
      final r = outside ? radius + d : radius - d;
      return [
        if (r > 0)
          CadArc(
            e.props,
            center: center,
            radius: r,
            startAngle: e.startAngle,
            endAngle: e.endAngle,
          ),
      ];
    case CadPolyline(:final vertices, :final normal)
        when !e.is3d && normal.isUnitZ && vertices.length >= 2:
      return _offsetPolyline(e, d, (px, py));
    default:
      return null;
  }
}

/// A curve with a direction. Positions along it run from 0 at its start
/// to 1 at its end, and past both on the same line or circle.
class _Path {
  _Path(this.curve, {this.clockwise = false});

  final CadCurve curve;

  /// Whether an arc runs clockwise.
  final bool clockwise;

  late final double length = switch (curve) {
    CadSegment(:final x0, :final y0, :final x1, :final y1) => _dist(
      (x0, y0),
      (x1, y1),
    ),
    CadArcCurve(:final r, :final sweep) => r * sweep,
  };

  /// The angle turned from start to end, negative when clockwise.
  double get turn => switch (curve) {
    CadSegment() => 0,
    CadArcCurve(:final sweep) => clockwise ? -sweep : sweep,
  };

  double _angle(double t) {
    final c = curve as CadArcCurve;
    return c.start + c.sweep * (clockwise ? 1 - t : t);
  }

  _P at(double t) {
    switch (curve) {
      case CadSegment(:final x0, :final y0, :final x1, :final y1):
        return (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t);
      case CadArcCurve(:final cx, :final cy, :final r):
        final a = _angle(t);
        return (cx + r * math.cos(a), cy + r * math.sin(a));
    }
  }

  /// The unit direction of travel at [t].
  _P direction(double t) {
    switch (curve) {
      case CadSegment(:final x0, :final y0, :final x1, :final y1):
        return ((x1 - x0) / length, (y1 - y0) / length);
      case CadArcCurve():
        final a = _angle(t), s = clockwise ? -1.0 : 1.0;
        return (-math.sin(a) * s, math.cos(a) * s);
    }
  }

  /// The position of [p], a point on the line or circle. On a circle it
  /// is the first at or after [from], give or take [slack].
  double find(_P p, {double from = 0, double slack = 0}) {
    switch (curve) {
      case CadSegment(:final x0, :final y0, :final x1, :final y1):
        return _dot((p.$1 - x0, p.$2 - y0), (x1 - x0, y1 - y0)) /
            (length * length);
      case CadArcCurve(:final cx, :final cy, :final sweep):
        final a = math.atan2(p.$2 - cy, p.$1 - cx);
        final ahead = clockwise ? _angle(from) - a : a - _angle(from);
        return from + (_norm(ahead + slack * sweep) / sweep - slack);
    }
  }

  /// The nearest point of the curve itself to [p], as a position.
  double nearest(_P p) {
    if (curve case CadArcCurve(:final cx, :final cy)) {
      if (p == (cx, cy)) return 0.5;
      final t = find(p);
      if (t <= 1) return t;
      return _dist(p, at(0)) <= _dist(p, at(1)) ? 0 : 1;
    }
    return find(p).clamp(0.0, 1.0);
  }

  /// This curve moved [d] to its left (negative for right), or null when
  /// an arc has no room for it.
  _Path? shifted(double d) {
    switch (curve) {
      case CadSegment(:final x0, :final y0, :final x1, :final y1):
        final nx = -(y1 - y0) / length * d, ny = (x1 - x0) / length * d;
        return _Path(CadSegment(x0 + nx, y0 + ny, x1 + nx, y1 + ny));
      case CadArcCurve(:final cx, :final cy, :final r, :final sweep):
        final moved = clockwise ? r + d : r - d;
        if (moved <= 1e-9 * r) return null;
        final start = (curve as CadArcCurve).start;
        return _Path(
          CadArcCurve(cx, cy, moved, start, sweep),
          clockwise: clockwise,
        );
    }
  }
}

/// The stretch of [path] from [t0] to [t1].
class _Piece {
  _Piece(
    this.path,
    this.t0,
    this.t1, {
    this.corner,
    this.segment,
    bool? reaches,
  }) : reaches = reaches ?? corner != null;

  final _Path path;
  double t0, t1;

  /// The corner this closes the gap at, or null for an offset segment.
  final int? corner;

  /// The segment this is the offset of.
  final int? segment;

  /// Whether some of it goes further than the segment did.
  final bool reaches;

  _P get start => path.at(t0);
  _P get end => path.at(t1);

  _Box get box {
    final a = start, b = end;
    var out = _Box.around(a, 0).including(b);
    if (path.curve case CadArcCurve(:final cx, :final cy, :final r)) {
      for (var q = 0; q < 4; q++) {
        final p = (
          cx + (q == 0 ? r : (q == 2 ? -r : 0.0)),
          cy + (q == 1 ? r : (q == 3 ? -r : 0.0)),
        );
        if (path.find(p, from: t0) <= t1) out = out.including(p);
      }
    }
    return out;
  }
}

class _Box {
  const _Box(this.x0, this.y0, this.x1, this.y1);
  _Box.around(_P p, double r) : this(p.$1 - r, p.$2 - r, p.$1 + r, p.$2 + r);

  final double x0, y0, x1, y1;

  _Box including(_P p) => _Box(
    math.min(x0, p.$1),
    math.min(y0, p.$2),
    math.max(x1, p.$1),
    math.max(y1, p.$2),
  );

  bool meets(_Box o, double slack) =>
      x0 <= o.x1 + slack &&
      o.x0 <= x1 + slack &&
      y0 <= o.y1 + slack &&
      o.y0 <= y1 + slack;
}

/// Finds which of [boxes] are near a place without looking at them all.
class _Index {
  _Index(this.boxes) {
    if (boxes.isEmpty) return;
    _bounds = boxes.reduce(
      (a, b) => a.including((b.x0, b.y0)).including((b.x1, b.y1)),
    );
    final w = _bounds.x1 - _bounds.x0, h = _bounds.y1 - _bounds.y0;
    _n = math.sqrt(boxes.length).ceil().clamp(1, 128);
    _cell = math.max(math.max(w, h) / _n, 1e-300);
    for (var i = 0; i < boxes.length; i++) {
      _cells(boxes[i], (k) => (_grid[k] ??= []).add(i));
    }
  }

  final List<_Box> boxes;
  late final _Box _bounds;
  late final int _n;
  late final double _cell;
  final _grid = <int, List<int>>{};
  late final _seen = List.filled(boxes.length, -1);
  var _query = 0;

  void _cells(_Box b, void Function(int) visit) {
    int cell(double v, double origin) =>
        ((v - origin) / _cell).clamp(0.0, _n - 1.0).floor();
    final cx1 = cell(b.x1, _bounds.x0), cy1 = cell(b.y1, _bounds.y0);
    for (var y = cell(b.y0, _bounds.y0); y <= cy1; y++) {
      for (var x = cell(b.x0, _bounds.x0); x <= cx1; x++) {
        visit(y * _n + x);
      }
    }
  }

  List<int> near(_Box b, double slack) {
    if (boxes.isEmpty) return const [];
    final out = <int>[];
    final q = _query++;
    final wide = _Box(b.x0 - slack, b.y0 - slack, b.x1 + slack, b.y1 + slack);
    _cells(wide, (k) {
      for (final i in _grid[k] ?? const <int>[]) {
        if (_seen[i] == q) continue;
        _seen[i] = q;
        if (boxes[i].meets(b, slack)) out.add(i);
      }
    });
    return out;
  }
}

/// Which side of [paths] the point [p] is on: 1 for left, -1 for right.
double _sideOf(List<_Path> paths, bool ring, _P p) {
  var nearest = double.infinity;
  var at = 0;
  var t = 0.0;
  for (var i = 0; i < paths.length; i++) {
    final u = paths[i].nearest(p);
    final d = _dist(p, paths[i].at(u));
    if (d < nearest) (nearest, at, t) = (d, i, u);
  }
  final path = paths[at];
  _P from(_P q) => (p.$1 - q.$1, p.$2 - q.$2);
  if (t > 0 && t < 1) {
    // Distances to an arc say more than the tangent, which is only
    // roughly right at a rounded position.
    if (path.curve case CadArcCurve(:final cx, :final cy, :final r)) {
      return (_dist(p, (cx, cy)) <= r) == path.clockwise ? -1 : 1;
    }
    return _cross(path.direction(t), from(path.at(t))) >= 0 ? 1 : -1;
  }
  final n = paths.length;
  final before = t == 0 ? at - 1 : at, after = t == 0 ? at : at + 1;
  if (ring || before >= 0 && after < n) {
    // Nearest a corner is always outside it: right of a left turn.
    final turn = _cross(
      paths[(before + n) % n].direction(1),
      paths[after % n].direction(0),
    );
    if (turn.abs() > 1e-9) return turn > 0 ? -1 : 1;
  }
  return _cross(path.direction(t), from(path.at(t))) >= 0 ? 1 : -1;
}

/// Offsets each segment, closes the gaps at outside corners, then cuts the
/// result wherever it could come too close to the polyline and keeps the
/// parts that don't.
List<CadPolyline>? _offsetPolyline(CadPolyline e, double d, _P pick) {
  // Work near the origin: survey coordinates would cost digits.
  final ox = e.vertices.first.x, oy = e.vertices.first.y;
  final local = CadPolyline(
    e.props,
    vertices: [
      for (final v in e.vertices)
        CadPolylineVertex(v.x - ox, v.y - oy, bulge: v.bulge),
    ],
    closed: e.closed,
  );
  final paths = <_Path>[];
  final curves = curvesOf(local);
  for (var i = 0; i < curves.length; i++) {
    final path = _Path(curves[i], clockwise: local.vertices[i].bulge < 0);
    if (path.length > 0) paths.add(path);
  }
  if (paths.isEmpty) return null;
  final n = paths.length;
  final originals = [for (final p in paths) _Piece(p, 0, 1)];
  final boxes = [for (final p in originals) p.box];
  final bounds = boxes.reduce(
    (a, b) => a.including((b.x0, b.y0)).including((b.x1, b.y1)),
  );
  final size = math.max(bounds.x1 - bounds.x0, bounds.y1 - bounds.y0) + 2 * d;
  // The shortest piece worth keeping, and how far apart ends that belong
  // together may be: touching circles meet only to half the digits.
  final tiny = math.min(1e-8 * size, 1e-3 * d);
  final joint = math.min(1e-6 * size, 1e-2 * d);

  // One drawn back to its start without being closed is a ring too.
  final ring = e.closed || n > 1 && _dist(paths.last.at(1), (0, 0)) <= tiny;
  final side = _sideOf(paths, ring, (pick.$1 - ox, pick.$2 - oy));

  final near = _Index(boxes);
  // An open polyline's offset ends near its ends, and nowhere else.
  bool loose(_P p) =>
      ring ||
      _dist(p, paths.first.at(0)) > d + joint &&
          _dist(p, paths.last.at(1)) > d + joint;
  var rounded = <int>{};
  List<(List<_Piece>, bool)> chains;
  while (true) {
    final (:kept, :crossed, :cut) = _clearPieces(
      paths,
      near,
      ring: ring,
      side: side,
      d: d,
      tiny: tiny,
      rounded: rounded,
    );
    _dropStubs(kept, joint, loose);
    chains = _chains(kept, joint);
    // Corners extended to a point can reach over each other, or into where
    // only an arc would lead on to the next. Round those instead.
    final ends = [
      for (final (chain, closed) in chains)
        if (!closed) ...[chain.first.start, chain.last.end],
    ].where(loose).toList();
    final again = {
      ...rounded,
      ...crossed,
      for (final (corner, at) in cut)
        if (ends.any((p) => _dist(p, at) <= joint)) corner,
    };
    if (again.length == rounded.length) break;
    rounded = again;
  }

  final out = <CadPolyline>[];
  for (final (chain, closed) in chains) {
    // The offset of a closed shape is closed, and a tip that reaches past
    // another part of the polyline is not part of it.
    if (ring && !closed || chain.every((p) => p.corner != null)) continue;
    // Segments that reach each other in a straight line have no corner.
    bool straightOn(_Piece a, _Piece b) =>
        (a.reaches || b.reaches) &&
        a.path.turn == 0 &&
        b.path.turn == 0 &&
        _dot(a.path.direction(0), b.path.direction(0)) > 1 - 1e-12;
    final vertices = [
      for (final (i, p) in chain.indexed)
        if (i == 0 && !closed ||
            !straightOn(i == 0 ? chain.last : chain[i - 1], p))
          CadPolylineVertex(
            p.start.$1,
            p.start.$2,
            bulge: math.tan(p.path.turn * (p.t1 - p.t0) / 4),
          ),
    ];
    if (closed) {
      if (_area(vertices).abs() <= joint * size) continue;
      // Drawn back to its start, like the original.
      if (ring && !e.closed) {
        vertices.add(CadPolylineVertex(vertices[0].x, vertices[0].y));
      }
    } else {
      vertices.add(CadPolylineVertex(chain.last.end.$1, chain.last.end.$2));
    }
    out.add(
      CadPolyline(
        e.props,
        vertices: [
          for (final v in vertices)
            CadPolylineVertex(v.x + ox, v.y + oy, bulge: v.bulge),
        ],
        closed: closed && (e.closed || !ring),
        elevation: e.elevation,
        constantWidth: e.constantWidth,
      ),
    );
  }
  return out;
}

/// The parts of the offset of [paths] that are nowhere nearer to them than
/// [d], with arcs at the corners in [rounded]. Of the others, also those
/// that cross another corner, and those that weren't clear all the way,
/// with where that starts and ends.
({List<_Piece> kept, Set<int> crossed, List<(int, _P)> cut}) _clearPieces(
  List<_Path> paths,
  _Index near, {
  required bool ring,
  required double side,
  required double d,
  required double tiny,
  required Set<int> rounded,
}) {
  final n = paths.length;
  // Each segment's offset, followed by what closes the gap after it.
  final offsets = [
    for (var i = 0; i < n; i++)
      if (paths[i].shifted(side * d) case final p?)
        _Piece(p, 0, 1, segment: i)
      else
        null,
  ];
  final corners = <List<_Piece>>[
    for (var i = 0; i < n; i++)
      if (ring || i < n - 1)
        _corner(
          paths,
          offsets,
          i,
          (i + 1) % n,
          side,
          d,
          round: rounded.contains((i + 1) % n),
        )
      else
        const [],
  ];
  final raw = [
    for (var i = 0; i < n; i++) ...[
      // Shorter than what its neighbours cut off it: nothing is left.
      if (offsets[i] case final p? when p.t1 > p.t0) p,
      ...corners[i],
    ],
  ];

  // Everything too close to the polyline is bounded by its offsets to
  // both sides and circles round its vertices.
  final walls = [
    ...raw,
    for (final p in paths)
      if (p.shifted(-side * d) case final o?) _Piece(o, 0, 1),
    for (var i = 0; i < n; i++)
      _Piece(_circle(paths[i].at(0), d), 0, 1, corner: i),
    if (!ring) _Piece(_circle(paths.last.at(1), d), 0, 1, corner: n),
  ];
  final wallIndex = _Index([for (final w in walls) w.box]);
  final kept = <_Piece>[];
  final crossed = <int>{};
  final cut = <(int, _P)>[];
  for (var i = 0; i < raw.length; i++) {
    final piece = raw[i], path = piece.path;
    final step = tiny / path.length;
    final cuts = <double>[piece.t0, piece.t1];
    for (final k in wallIndex.near(piece.box, tiny)) {
      if (k == i) continue;
      final wall = walls[k];
      // It only touches the circles round its own ends.
      if (k >= raw.length && wall.corner != null) {
        final at = wall.corner!;
        final s = piece.segment;
        if (at == piece.corner) continue;
        if (s != null && (at == s || at == (ring ? (s + 1) % n : s + 1))) {
          continue;
        }
      }
      final slack = tiny / wall.path.length;
      // Where two run along each other they don't cross, so cut at the ends
      // of the other.
      for (final p in [wall.start, wall.end]) {
        final t = path.find(p, from: piece.t0);
        if (t > piece.t0 + step &&
            t < piece.t1 - step &&
            _dist(path.at(t), p) <= tiny) {
          cuts.add(t);
        }
      }
      for (final p in intersect(
        path.curve,
        wall.path.curve,
        boundedA: false,
        boundedB: false,
      )) {
        final u = wall.path.find(p, from: wall.t0, slack: slack);
        if (u < wall.t0 - slack || u > wall.t1 + slack) continue;
        final t = path.find(p, from: piece.t0);
        if (t <= piece.t0 + step || t >= piece.t1 - step) continue;
        cuts.add(t);
        if (k < raw.length &&
            wall.corner != null &&
            piece.corner != null &&
            u > wall.t0 + slack &&
            u < wall.t1 - slack) {
          crossed.add(piece.corner!);
        }
      }
    }
    cuts.sort();
    for (var c = 1, from = cuts.first; c < cuts.length; c++) {
      final to = cuts[c];
      if (to - from <= step) continue;
      final middle = path.at((from + to) / 2);
      final clear = near
          .near(_Box.around(middle, d), 0)
          .every(
            (k) =>
                _dist(middle, paths[k].at(paths[k].nearest(middle))) >=
                d - tiny / 10,
          );
      if (clear) {
        kept.add(
          _Piece(path, from, to, corner: piece.corner, segment: piece.segment),
        );
      } else if (piece.corner case final corner?) {
        cut.addAll([(corner, path.at(from)), (corner, path.at(to))]);
      }
      from = to;
    }
  }
  return (kept: kept, crossed: crossed, cut: cut);
}

_Path _circle(_P at, double r) => _Path(CadArcCurve(at.$1, at.$2, r, 0, _tau));

/// Makes the offsets of segments [i] and [j] meet at the corner between
/// them, shortening them at an inside corner. Returns the pieces that close
/// the gap at an outside one.
List<_Piece> _corner(
  List<_Path> paths,
  List<_Piece?> offsets,
  int i,
  int j,
  double side,
  double d, {
  required bool round,
}) {
  final a = offsets[i], b = offsets[j];
  final corner = paths[i].at(1);
  final da = paths[i].direction(1), db = paths[j].direction(0);
  var turn = _cross(da, db) * side;
  if (turn.abs() < 1e-7) {
    if (_dot(da, db) > 0) return const []; // smooth: they already meet
    // Doubling back: how the two bend away says which way it turned.
    double bend(_Path p) => p.turn / p.length;
    turn = -(bend(paths[i]) + bend(paths[j])) * side;
  }
  final meets = [
    if (a != null && b != null)
      ...intersect(
        a.path.curve,
        b.path.curve,
        boundedA: false,
        boundedB: false,
      ),
  ];

  if (turn > 0) {
    // An inside corner: cut both where they first cross.
    var least = double.infinity;
    double? endA, startB;
    for (final p in meets) {
      final ta = a!.path.find(p), tb = b!.path.find(p);
      if (ta < 0 || ta > 1 || tb < 0 || tb > 1) continue;
      final cut = (1 - ta) * a.path.length + tb * b.path.length;
      if (cut < least) (least, endA, startB) = (cut, ta, tb);
    }
    if (endA != null) {
      a!.t1 = endA;
      b!.t0 = startB!;
    }
    return const [];
  }

  // An outside corner: extend both to where they first meet, unless that
  // is absurdly far.
  var least = double.infinity;
  double? endA, startB;
  for (final p in round ? const <_P>[] : meets) {
    if (_dist(p, corner) > 100 * d) continue;
    final ta = a!.path.find(p, from: 1);
    var tb = b!.path.find(p);
    if (b.path.turn != 0) tb -= _tau / b.path.turn.abs();
    if (ta < 1 || tb > 0) continue;
    if (ta * a.path.turn.abs() >= _tau) continue;
    if ((1 - tb) * b.path.turn.abs() >= _tau) continue;
    final gap = (ta - 1) * a.path.length - tb * b.path.length;
    if (gap < least) (least, endA, startB) = (gap, ta, tb);
  }
  if (endA != null) {
    return [
      _Piece(a!.path, 1, endA, corner: j),
      _Piece(b!.path, startB!, 0, corner: j),
    ];
  }
  // Round the corner, from one segment's normal to the other's.
  final from = math.atan2(da.$1 * side, -da.$2 * side);
  final to = math.atan2(db.$1 * side, -db.$2 * side);
  final clockwise = side > 0;
  final sweep = clockwise ? _norm(from - to) : _norm(to - from);
  return [
    _Piece(
      _Path(
        CadArcCurve(
          corner.$1,
          corner.$2,
          d,
          _norm(clockwise ? to : from),
          sweep,
        ),
        clockwise: clockwise,
      ),
      0,
      1,
      corner: j,
    ),
  ];
}

/// Takes out of [pieces] the parts of corners that lead nowhere.
void _dropStubs(List<_Piece> pieces, double joint, bool Function(_P) loose) {
  while (true) {
    final starts = _Index([for (final p in pieces) _Box.around(p.start, 0)]);
    final ends = _Index([for (final p in pieces) _Box.around(p.end, 0)]);
    bool deadEnd(_P at, _Index others) =>
        loose(at) && others.near(_Box.around(at, 0), joint).isEmpty;
    final found = {
      for (final p in pieces)
        if (p.corner != null &&
            (deadEnd(p.end, starts) || deadEnd(p.start, ends)))
          p,
    };
    if (found.isEmpty) return;
    pieces.removeWhere(found.contains);
  }
}

/// [pieces] put end to end, those that carry straight on made one, and
/// whether each chain comes back to its start.
List<(List<_Piece>, bool)> _chains(List<_Piece> pieces, double joint) {
  final starts = _Index([for (final p in pieces) _Box.around(p.start, 0)]);
  // Two corners can reach over the same stretch.
  bool same(_Piece a, _Piece b) =>
      _dist(a.end, b.end) <= joint &&
      _dist(a.path.at((a.t0 + a.t1) / 2), b.path.at((b.t0 + b.t1) / 2)) <=
          joint;
  final again = [
    for (var i = 0; i < pieces.length; i++)
      starts
          .near(_Box.around(pieces[i].start, 0), joint)
          .any((k) => k < i && same(pieces[k], pieces[i])),
  ];
  final next = List<int?>.filled(pieces.length, null);
  final follows = List.filled(pieces.length, false);
  for (var i = 0; i < pieces.length; i++) {
    if (again[i]) continue;
    final end = pieces[i].end;
    var nearest = double.infinity;
    for (final k in starts.near(_Box.around(end, 0), joint)) {
      if (k == i || follows[k] || again[k]) continue;
      // The one after it in the polyline, if that is here.
      final gap = k == i + 1 ? -1.0 : _dist(end, pieces[k].start);
      if (gap < nearest) {
        nearest = gap;
        next[i] = k;
      }
    }
    if (next[i] case final k?) follows[k] = true;
  }
  final used = [...again];
  final out = <(List<_Piece>, bool)>[];
  bool carriesOn(_Piece a, _Piece b) =>
      identical(a.path, b.path) && (b.t0 - a.t1).abs() * a.path.length <= joint;
  void follow(int first) {
    final chain = <_Piece>[];
    int? at = first;
    while (at != null && !used[at]) {
      used[at] = true;
      final p = pieces[at];
      if (chain.isNotEmpty && carriesOn(chain.last, p)) {
        chain.add(_merged(chain.removeLast(), p));
      } else {
        chain.add(p);
      }
      at = next[at];
    }
    final closed = at == first;
    if (closed && chain.length > 1 && carriesOn(chain.last, chain.first)) {
      chain.first = _merged(chain.removeLast(), chain.first);
    }
    out.add((chain, closed));
  }

  for (var i = 0; i < pieces.length; i++) {
    if (!follows[i] && !used[i]) follow(i);
  }
  for (var i = 0; i < pieces.length; i++) {
    if (!used[i]) follow(i);
  }
  return out;
}

_Piece _merged(_Piece a, _Piece b) => _Piece(
  a.path,
  a.t0,
  b.t1,
  corner: a.corner != null && b.corner != null ? a.corner : null,
  reaches: a.reaches || b.reaches,
);

/// The area inside a closed run of [vertices], negative when clockwise.
double _area(List<CadPolylineVertex> vertices) {
  var sum = 0.0;
  for (var i = 0; i < vertices.length; i++) {
    final a = vertices[i], b = vertices[(i + 1) % vertices.length];
    sum += (a.x * b.y - b.x * a.y) / 2;
    if (a.bulge != 0) {
      final angle = 4 * math.atan(a.bulge);
      final chord = _dist((a.x, a.y), (b.x, b.y));
      final r = chord / 2 / math.sin(angle / 2);
      sum += r * r / 2 * (angle - math.sin(angle));
    }
  }
  return sum;
}
