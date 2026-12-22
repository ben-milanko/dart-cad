import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'measure.dart';
import 'modify.dart';

const _tau = 2 * math.pi;

/// Which piece of which object an edge of a region runs along, and on which
/// side of it the region is: 1 for the left of a line or the inside of an
/// arc, -1 for the other. Comparable between two versions of the same
/// objects.
typedef CadRegionEdge = ({int entity, int part, int side});

/// An area closed in by lines and curves, less the shapes inside it.
class CadRegion {
  CadRegion._(this.outer, this.holes, this._outerRuns, this._holeRuns);

  /// The way round it, counter-clockwise.
  final List<CadPolylineVertex> outer;

  /// The way round each shape inside.
  final List<List<CadPolylineVertex>> holes;

  final List<_Run> _outerRuns;
  final List<List<_Run>> _holeRuns;

  /// [outer] and [holes], as the loops of a hatch.
  List<List<CadPolylineVertex>> get loops => [outer, ...holes];

  /// Area without the holes.
  late final double area = holes.fold(
    signedLoopArea(outer).abs(),
    (a, h) => a - signedLoopArea(h).abs(),
  );

  bool contains(double x, double y) =>
      _inLoop(outer, x, y) && !holes.any((h) => _inLoop(h, x, y));

  /// A point well inside.
  late final (double, double) interior =
      _widest(loops) ?? (outer.first.x, outer.first.y);
}

/// A point inside [h], away from its edges: its [CadHatch.seed] if that is
/// inside, as programs leave ones on a corner or where the hatch used to be.
/// Null if [h] covers nothing.
CadVec3? pointInHatch(CadHatch h) {
  if (h.seed case final s? when _inLoops(h.loops, s.x, s.y)) return s;
  return switch (_widest(h.loops)) {
    (final x, final y) => CadVec3(x, y),
    null => null,
  };
}

/// Whether a point is inside an odd number of [loops].
bool _inLoops(List<List<CadPolylineVertex>> loops, double x, double y) =>
    loops.where((l) => _inLoop(l, x, y)).length.isOdd;

/// The middle of the widest place found between [loops].
(double, double)? _widest(List<List<CadPolylineVertex>> loops) {
  final b = CadBounds();
  for (final v in loops.expand((l) => l)) {
    b.add(v.x, v.y);
  }
  if (b.isEmpty) return null;
  final curves = [for (final l in loops) ..._loopCurves(l)];
  (double, double)? best;
  var widest = 0.0;
  // Where a level line runs inside the longest. Several, as one can pass
  // through a corner or along an edge.
  for (final f in const [0.5, 0.41, 0.63, 0.27, 0.79, 0.13, 0.91]) {
    final y = b.minY + b.height * f;
    // Arcs can reach past the corners.
    final reach = b.width + b.height;
    final line = CadSegment(b.minX - reach, y, b.maxX + reach, y);
    final xs = [
      for (final c in curves)
        for (final (x, _) in intersect(line, c)) x,
    ]..sort();
    for (var i = 1; i < xs.length; i++) {
      final x = (xs[i - 1] + xs[i]) / 2;
      if (xs[i] - xs[i - 1] > widest && _inLoops(loops, x, y)) {
        widest = xs[i] - xs[i - 1];
        best = (x, y);
      }
    }
  }
  return best;
}

/// A place where the boundary of an area is open.
class CadGap {
  const CadGap(this.x0, this.y0, this.x1, this.y1);
  final double x0, y0, x1, y1;

  double get length => _dist(x0, y0, x1, y1);
}

/// Finds the areas that objects close in between them, wherever they cross
/// or meet, as HATCH needs when a point inside is picked.
///
/// The curves are cut where they cross, and an area is walked by turning
/// left at every crossing. Cuts are worked out only for the curves a walk
/// comes to, so one area of a large drawing is quick to find.
class CadRegionFinder {
  /// Looks at [entities], of which nulls only hold a place in the numbering
  /// of [CadRegionEdge]. Objects inside block references count, except for
  /// dimensions; [include] can leave layers out. Ends meet when they are
  /// closer together than [relativeTolerance] of the size of it all.
  factory CadRegionFinder(
    List<CadEntity?> entities,
    CadDrawing drawing, {
    bool Function(String layer)? include,
    double relativeTolerance = 1e-8,
  }) {
    final curves = <_Edge>[];
    final endless = <(CadRay, int)>[];
    for (var i = 0; i < entities.length; i++) {
      final e = entities[i];
      if (e == null) continue;
      var part = 0;
      void visit(CadEntity e, Set<String> open) {
        if (include != null && !include(e.props.layer)) return;
        switch (e) {
          case CadRay():
            endless.add((e, i));
          case CadInsert(:final block):
            // A dimension's lines don't divide a room.
            if (block.startsWith('*D') || block.startsWith('*d')) return;
            final name = block.toUpperCase();
            if (!open.add(name)) return;
            explodeEntity(e, drawing)?.forEach((p) => visit(p, open));
            open.remove(name);
          case CadMLine():
            explodeEntity(e, drawing)?.forEach((p) => visit(p, open));
          default:
            for (final c in _boundaryCurves(e)) {
              if (_finite(c)) curves.add(_Edge(c, i, part));
              part++;
            }
        }
      }

      visit(e, {});
    }
    final all = CadBounds();
    for (final c in curves) {
      all.addBounds(c.bounds);
    }
    final size = math.max(all.width, all.height);
    for (final (e, i) in endless) {
      // Long enough to cross everything there is.
      final d = e.direction.normalized();
      if (d.x == 0 && d.y == 0) continue;
      final cx = (all.minX + all.maxX) / 2, cy = (all.minY + all.maxY) / 2;
      final reach = all.isEmpty
          ? 1.0
          : size * 2 + _dist(cx, cy, e.start.x, e.start.y);
      final from = e.bothWays ? e.start - d * reach : e.start;
      final to = e.start + d * reach;
      curves.add(_Edge(CadSegment(from.x, from.y, to.x, to.y), i, 0));
    }
    // Enough for the rounding of far-off coordinates too.
    final far = all.isEmpty
        ? 0.0
        : [
            all.minX,
            all.maxX,
            all.minY,
            all.maxY,
          ].map((v) => v.abs()).reduce(math.max);
    return CadRegionFinder._(
      curves,
      math.max(size * relativeTolerance, far * 1e-12),
      all,
    );
  }

  CadRegionFinder._(this._edges, this._tol, this._bounds)
    : _tree = _BoxTree([for (final e in _edges) e.bounds]);

  final List<_Edge> _edges;
  final double _tol;
  final CadBounds _bounds;
  final _BoxTree _tree;

  // Ends and crossings, merged within the tolerance.
  final _nodes = <(double, double)>[];
  final _nodeCells = <(int, int), List<int>>{};

  /// The curves between the cuts. Half-edge 2p runs along piece p, and
  /// 2p + 1 back along it.
  final _pieces = <_Piece>[];
  late final _piecesOf = List<List<int>?>.filled(_edges.length, null);
  final _stars = <int, List<int>>{};

  /// The area to the left of each half-edge walked so far.
  final _faces = <int, _Face>{};

  /// The area around (x, y), less the shapes inside it. Null when nothing
  /// closes it in.
  CadRegion? at(double x, double y) {
    final face = _faceAround(x, y);
    return face == null ? null : _region(face);
  }

  /// Every area, in no particular order.
  List<CadRegion> all() {
    _walkAll();
    final seen = Set<_Face>.identity();
    return [
      for (final f in [..._faces.values])
        if (f.area > 0 && seen.add(f)) ?_region(f),
    ];
  }

  /// The areas to fill for the objects as shapes: what each group of
  /// touching objects surrounds, less the groups inside it, plus the groups
  /// inside those, and so on.
  List<CadRegion> filled() {
    final regions = all();
    final groups = [
      for (final f in Set.of(_faces.values))
        if (f.area < 0) ...f.loops,
    ];
    return [
      for (final r in regions)
        if (groups
            .where((g) => _inLoop(g.points, r.interior.$1, r.interior.$2))
            .length
            .isOdd)
          r,
    ];
  }

  /// The objects around [r] and its holes, by their numbers.
  Set<int> entitiesOf(CadRegion r) => {for (final e in edgesOf(r)) e.entity};

  /// The edges around [r], or only those around the outside.
  Set<CadRegionEdge> edgesOf(CadRegion r, {bool outerOnly = false}) => {
    for (final run in [
      ...r._outerRuns,
      if (!outerOnly) ...r._holeRuns.expand((h) => h),
    ])
      if (_edges[run.edge].entity case final e when e >= 0)
        (entity: e, part: _edges[run.edge].part, side: run.forward ? 1 : -1),
  };

  /// The link from a hatch of [r] to the objects around it, among the
  /// [entities] this looks at: a [CadHatch.boundary] and its
  /// [CadHatch.loopSources]. The first [keep] are in it even if they aren't
  /// around the area.
  ({List<CadEntity> boundary, List<List<int>> loopSources}) linkOf(
    CadRegion r,
    List<CadEntity?> entities, {
    int keep = 0,
  }) {
    final used = entitiesOf(r);
    final boundary = <CadEntity>[];
    final at = <int, int>{};
    for (var i = 0; i < entities.length; i++) {
      final e = entities[i];
      if (e == null || i >= keep && !used.contains(i)) continue;
      at[i] = boundary.length;
      boundary.add(e);
    }
    return (
      boundary: boundary,
      loopSources: [
        for (final runs in [r._outerRuns, ...r._holeRuns])
          {for (final run in runs) ?at[_edges[run.edge].entity]}.toList(),
      ],
    );
  }

  /// Where the boundary around (x, y) is open, when closing a few gaps that
  /// are small for its size would close it in: each less than [share] of the
  /// way round. The widest is first. Inside a larger area that is closed,
  /// these are the gaps in a smaller one.
  List<CadGap> gapsAround(double x, double y, {double share = 0.34}) {
    final loose = _looseEnds(x, y);
    final bridges = <CadGap>[];
    void add(CadGap g) {
      if (g.length <= _tol) return;
      for (final b in bridges) {
        if ((_near(b.x0, b.y0, g.x0, g.y0) && _near(b.x1, b.y1, g.x1, g.y1)) ||
            (_near(b.x0, b.y0, g.x1, g.y1) && _near(b.x1, b.y1, g.x0, g.y0))) {
          return;
        }
      }
      bridges.add(g);
    }

    for (final (n, own) in loose) {
      final (ax, ay) = _nodes[n];
      final others = [
        for (final (m, _) in loose)
          if (m != n) (_dist(ax, ay, _nodes[m].$1, _nodes[m].$2), m),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
      for (final (_, m) in others.take(2)) {
        add(CadGap(ax, ay, _nodes[m].$1, _nodes[m].$2));
      }
      // Or it stops short of the side of something.
      var reach = math.max(_bounds.width, _bounds.height) / 10;
      if (others.isNotEmpty) reach = math.min(reach, others.first.$1);
      CadGap? side;
      for (final j in _tree.query(
        ax - reach,
        ay - reach,
        ax + reach,
        ay + reach,
      )) {
        if (j == own) continue;
        final c = _edges[j].curve;
        final (px, py) = _pointAt(c, _paramOf(c, ax, ay));
        final g = CadGap(ax, ay, px, py);
        if (g.length > _tol && g.length < (side?.length ?? reach)) side = g;
      }
      if (side != null) add(side);
    }
    if (bridges.isEmpty) return const [];
    bridges.sort((a, b) => a.length.compareTo(b.length));

    // The fewest of the shortest that close it.
    List<CadGap>? closedBy(int count) {
      final f = CadRegionFinder._(
        [
          ..._edges,
          for (var i = 0; i < count; i++)
            _Edge(
              CadSegment(
                bridges[i].x0,
                bridges[i].y0,
                bridges[i].x1,
                bridges[i].y1,
              ),
              -1,
              i,
            ),
        ],
        _tol,
        _bounds,
      );
      final outer = f._faceAround(x, y)?.outer;
      if (outer == null) return null;
      final gaps = {
        for (final run in outer.runs)
          if (f._edges[run.edge].entity < 0) bridges[f._edges[run.edge].part],
      }.toList()..sort((a, b) => b.length.compareTo(a.length));
      if (gaps.isEmpty) return null;
      // Closing the mouth of a U says something; closing in empty paper
      // from a stray line doesn't.
      final around = loopLength(outer.points);
      return gaps.first.length < around * share ? gaps : null;
    }

    var lo = 1, hi = bridges.length;
    var best = closedBy(hi);
    // Too much was closed for that to tell: try only short ones.
    while (best == null && hi > 1) {
      hi ~/= 2;
      best = closedBy(hi);
    }
    while (best != null && lo < hi) {
      final mid = (lo + hi) ~/ 2;
      final g = closedBy(mid);
      if (g == null) {
        lo = mid + 1;
      } else {
        best = g;
        hi = mid;
      }
    }
    return best ?? const [];
  }

  /// Ends that meet nothing, nearest (x, y) first, with their curves.
  List<(int node, int edge)> _looseEnds(double x, double y) {
    final ends = <(double, int, double, double)>[];
    for (var i = 0; i < _edges.length; i++) {
      final c = _edges[i].curve;
      if (c is CadArcCurve && c.full) continue;
      for (final t in const [0.0, 1.0]) {
        final (px, py) = _pointAt(c, t);
        ends.add((_dist(x, y, px, py), i, px, py));
      }
    }
    ends.sort((a, b) => a.$1.compareTo(b.$1));
    final out = <(int, int)>[];
    final seen = <int>{};
    for (final (_, i, px, py) in ends.take(20000)) {
      final n = _node(px, py);
      if (seen.add(n) && _star(n).length == 1) out.add((n, i));
      if (out.length == 100) break;
    }
    return out;
  }

  bool _near(double ax, double ay, double bx, double by) =>
      _dist(ax, ay, bx, by) <= _tol;

  // --- cutting ---

  int _node(double x, double y) {
    final cell = _tol > 0 ? _tol * 2 : 1e-12;
    final cx = (x / cell).floor(), cy = (y / cell).floor();
    for (var i = cx - 1; i <= cx + 1; i++) {
      for (var j = cy - 1; j <= cy + 1; j++) {
        for (final n in _nodeCells[(i, j)] ?? const <int>[]) {
          if (_near(x, y, _nodes[n].$1, _nodes[n].$2)) return n;
        }
      }
    }
    _nodes.add((x, y));
    (_nodeCells[(cx, cy)] ??= []).add(_nodes.length - 1);
    return _nodes.length - 1;
  }

  List<int> _piecesFor(int i) {
    if (_piecesOf[i] case final done?) return done;
    final c = _edges[i].curve;
    final (x0, y0) = _pointAt(c, 0);
    final (x1, y1) = _pointAt(c, 1);
    final cuts = <(double, int)>[(0, _node(x0, y0)), (1, _node(x1, y1))];
    final b = _edges[i].bounds;
    void cut(double x, double y) => cuts.add((_paramOf(c, x, y), _node(x, y)));
    for (final j in _tree.query(
      b.minX - _tol,
      b.minY - _tol,
      b.maxX + _tol,
      b.maxY + _tol,
    )) {
      if (j == i) continue;
      final o = _edges[j].curve;
      // An end on the side of the other curve is a cut whether or not
      // rounding lets the two cross.
      for (final t in const [0.0, 1.0]) {
        final (px, py) = _pointAt(o, t);
        final (qx, qy) = _pointAt(c, _paramOf(c, px, py));
        if (_near(px, py, qx, qy)) cut(px, py);
      }
      for (final (px, py) in intersect(c, o)) {
        cut(px, py);
      }
    }
    cuts.sort((a, b) => a.$1.compareTo(b.$1));
    final length = _lengthOf(c);
    final out = <int>[];
    var (t, n) = cuts.first;
    for (final (u, m) in cuts.skip(1)) {
      // Only a whole circle comes back to where it was.
      if (m == n && (u - t) * length <= _tol * 4) continue;
      _pieces.add(_Piece(i, t, u, n, m));
      out.add(_pieces.length - 1);
      (t, n) = (u, m);
    }
    return _piecesOf[i] = out;
  }

  int _tail(int h) => h.isEven ? _pieces[h >> 1].from : _pieces[h >> 1].to;
  int _head(int h) => _tail(h ^ 1);

  /// The half-edges that leave a node, counter-clockwise.
  List<int> _star(int node) {
    if (_stars[node] case final done?) return done;
    final (x, y) = _nodes[node];
    final r = _tol * 3;
    final ps = <int>[
      for (final i in _tree.query(x - r, y - r, x + r, y + r))
        for (final p in _piecesFor(i))
          if (_pieces[p].from == node || _pieces[p].to == node) p,
    ]..sort();
    // Of lines drawn over each other, only the first counts.
    final kept = <int>[];
    for (final p in ps) {
      final a = _pieces[p];
      final (mx, my) = _pointAt(_edges[a.edge].curve, (a.t0 + a.t1) / 2);
      final double_ = kept.any((q) {
        final b = _pieces[q];
        if (!(a.from == b.from && a.to == b.to) &&
            !(a.from == b.to && a.to == b.from)) {
          return false;
        }
        final (nx, ny) = _pointAt(_edges[b.edge].curve, (b.t0 + b.t1) / 2);
        return _dist(mx, my, nx, ny) <= _tol * 4;
      });
      if (!double_) kept.add(p);
    }
    final out = <(double, double, int)>[
      for (final p in kept) ...[
        if (_pieces[p].from == node) _leaving(p * 2),
        if (_pieces[p].to == node) _leaving(p * 2 + 1),
      ],
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    // Curves that leave in the same direction are in order of how they
    // bend. Start after the widest space, so that none are split up.
    var from = 0;
    var widest = -1.0;
    for (var i = 0; i < out.length; i++) {
      final before = i == 0 ? out.last.$1 - _tau : out[i - 1].$1;
      if (out[i].$1 - before > widest) {
        widest = out[i].$1 - before;
        from = i;
      }
    }
    final turned = [...out.skip(from), ...out.take(from)];
    for (var i = 0; i < turned.length;) {
      var j = i + 1;
      while (j < turned.length &&
          (turned[j].$1 - turned[j - 1].$1) % _tau < 1e-6) {
        j++;
      }
      if (j - i > 1) {
        turned.setRange(
          i,
          j,
          turned.sublist(i, j)..sort((a, b) => a.$2.compareTo(b.$2)),
        );
      }
      i = j;
    }
    return _stars[node] = [for (final (_, _, h) in turned) h];
  }

  /// The direction half-edge [h] leaves in, and how much it bends left.
  (double, double, int) _leaving(int h) {
    final p = _pieces[h >> 1];
    final forward = h.isEven;
    final c = _edges[p.edge].curve;
    final (dx, dy) = _heading(c, forward ? p.t0 : p.t1);
    final s = forward ? 1.0 : -1.0;
    final a = math.atan2(dy * s, dx * s) % _tau;
    return (a, c is CadArcCurve ? s / c.r : 0, h);
  }

  // --- walking ---

  /// The area left of half-edge [h], or null when the walk round it gets
  /// lost (as it could where rounding makes a tangle).
  _Face? _faceOf(int h) {
    if (_faces[h] case final done?) return done;
    final walk = <int>[];
    final seen = <int>{};
    var at = h;
    do {
      if (!seen.add(at)) return null;
      walk.add(at);
      final star = _star(_head(at));
      final back = star.indexOf(at ^ 1);
      if (back < 0) return null;
      at = star[(back - 1) % star.length];
    } while (at != h);

    // Lines that lead nowhere are walked both ways; without them the walk
    // falls apart into loops.
    final loops = <List<int>>[];
    final open = <List<int>>[[]];
    final crossed = <int>[];
    for (final e in walk) {
      if (!seen.contains(e ^ 1)) {
        open.last.add(e);
      } else if (crossed.isNotEmpty && crossed.last == e ^ 1) {
        crossed.removeLast();
        loops.add(open.removeLast());
      } else {
        crossed.add(e);
        open.add([]);
      }
    }
    loops.addAll(open);
    final face = _Face(
      [
        for (final l in loops)
          if (l.isNotEmpty) _loop(l),
      ],
      {for (final e in walk) _tail(e)},
    );
    for (final e in walk) {
      _faces[e] = face;
    }
    return face;
  }

  _Loop _loop(List<int> walk) {
    final runs = <_Run>[];
    for (final h in walk) {
      final p = _pieces[h >> 1];
      final span = p.t1 - p.t0;
      final last = runs.lastOrNull;
      if (last != null && last.edge == p.edge && last.forward == h.isEven) {
        // Something else only touches the curve here.
        last.span += span;
      } else {
        runs.add(
          _Run(p.edge, h.isEven, _tail(h), h.isEven ? p.t0 : p.t1, span),
        );
      }
    }
    if (runs.length > 1 &&
        runs.first.edge == runs.last.edge &&
        runs.first.forward == runs.last.forward) {
      final last = runs.removeLast();
      runs.first
        ..node = last.node
        ..start = last.start
        ..span += last.span;
    }
    final points = <CadPolylineVertex>[];
    for (final r in runs) {
      final (x, y) = _nodes[r.node];
      final c = _edges[r.edge].curve;
      if (c is! CadArcCurve) {
        points.add(CadPolylineVertex(x, y));
        continue;
      }
      final turn = c.sweep * r.span * (r.forward ? 1 : -1);
      // A bulge can't be more than a full turn, and is poor near one.
      final n = turn.abs() > math.pi * 1.01 ? 2 : 1;
      final bulge = math.tan(turn / n / 4);
      points.add(CadPolylineVertex(x, y, bulge: bulge));
      if (n == 2) {
        final a = c.start + c.sweep * r.start + turn / 2;
        points.add(
          CadPolylineVertex(
            c.cx + c.r * math.cos(a),
            c.cy + c.r * math.sin(a),
            bulge: bulge,
          ),
        );
      }
    }
    return _Loop(points, runs);
  }

  void _walkAll() {
    for (var i = 0; i < _edges.length; i++) {
      _walk(i);
    }
  }

  void _walk(int edge) {
    for (final p in _piecesFor(edge)) {
      if (!_star(_pieces[p].from).contains(p * 2)) continue;
      _faceOf(p * 2);
      _faceOf(p * 2 + 1);
    }
  }

  _Face? _faceAround(double x, double y) {
    if (_edges.isEmpty) return null;
    // At a slant, so as not to run along lines or through corners.
    const angle = 0.4142;
    final reach =
        2 * (_bounds.width + _bounds.height) +
        _dist(x, y, _bounds.minX, _bounds.minY);
    final dx = math.cos(angle), dy = math.sin(angle);
    final ray = CadSegment(x, y, x + dx * reach, y + dy * reach);
    final hits = <(double, int, double)>[];
    for (var i = 0; i < _edges.length; i++) {
      final c = _edges[i].curve;
      final b = _edges[i].bounds;
      if (b.maxX < x || b.maxY < y) continue;
      for (final (px, py) in intersect(ray, c)) {
        hits.add(((px - x) * dx + (py - y) * dy, i, _paramOf(c, px, py)));
      }
    }
    hits.sort((a, b) => a.$1.compareTo(b.$1));
    for (final (_, i, t) in hits) {
      final (hx, hy) = _heading(_edges[i].curve, t);
      final cross = hx * dy - hy * dx;
      if (cross.abs() < 1e-9) continue;
      for (final p in _piecesFor(i)) {
        final piece = _pieces[p];
        if (t < piece.t0 || t > piece.t1) continue;
        if (!_star(piece.from).contains(p * 2)) continue;
        // The side that faces back to the point.
        final face = _faceOf(cross < 0 ? p * 2 : p * 2 + 1);
        if (face != null &&
            face.area > 0 &&
            face.loops.any((l) => l.area > 0 && _inLoop(l.points, x, y))) {
          return face;
        }
      }
    }
    return null;
  }

  CadRegion? _region(_Face face) {
    final outer = face.outer;
    final attached = [
      for (final l in face.loops)
        if (!identical(l, outer)) l,
    ];
    final b = outer.bounds;
    // The outlines of what floats inside. What shares a corner with this
    // area is part of its own boundary, seen from outside.
    final around = Set<_Face>.identity();
    for (final i in _tree.query(b.minX, b.minY, b.maxX, b.maxY)) {
      _walk(i);
      for (final p in _piecesFor(i)) {
        for (final h in [p * 2, p * 2 + 1]) {
          final f = _faces[h];
          if (f != null && f.area < 0 && !f.nodes.any(face.nodes.contains)) {
            around.add(f);
          }
        }
      }
    }
    final inside = <(_Face, _Loop)>[
      for (final f in around)
        for (final l in f.loops)
          if (_inLoop(outer.points, l.points[0].x, l.points[0].y) &&
              !attached.any(
                (a) => _inLoop(a.points, l.points[0].x, l.points[0].y),
              ))
            (f, l),
    ];
    final boxes = _BoxTree([for (final (_, l) in inside) l.bounds]);
    bool nested(_Face f, _Loop l) {
      final CadPolylineVertex(:x, :y) = l.points[0];
      return boxes.query(x, y, x, y).any((i) {
        final (g, o) = inside[i];
        return !identical(g, f) && _inLoop(o.points, x, y);
      });
    }

    final holes = [
      ...attached,
      for (final (f, l) in inside)
        if (!nested(f, l)) l,
    ];
    final r = CadRegion._(
      outer.points,
      [for (final h in holes) h.points],
      outer.runs,
      [for (final h in holes) h.runs],
    );
    return r.area > 0 ? r : null;
  }
}

class _Edge {
  _Edge(this.curve, this.entity, this.part) : bounds = _boundsOf(curve);
  final CadCurve curve;

  /// Number of the object it is part of, or -1.
  final int entity;
  final int part;
  final CadBounds bounds;
}

class _Piece {
  _Piece(this.edge, this.t0, this.t1, this.from, this.to);
  final int edge, from, to;
  final double t0, t1;
}

/// Consecutive pieces of one curve.
class _Run {
  _Run(this.edge, this.forward, this.node, this.start, this.span);
  final int edge;
  final bool forward;
  int node;
  double start, span;
}

class _Loop {
  _Loop(this.points, this.runs);
  final List<CadPolylineVertex> points;
  final List<_Run> runs;

  /// Positive when it runs counter-clockwise.
  late final double area = signedLoopArea(points);

  /// Its extents.
  late final CadBounds bounds = () {
    final b = CadBounds();
    for (final c in _loopCurves(points)) {
      b.addBounds(_boundsOf(c));
    }
    return b;
  }();
}

class _Face {
  _Face(this.loops, this.nodes);
  final List<_Loop> loops;

  /// The loop around the others, when this is an area.
  _Loop get outer => loops.reduce((a, b) => a.area >= b.area ? a : b);

  /// Every end and crossing on the way round.
  final Set<int> nodes;

  /// Positive for an area; negative for what is around a group of curves.
  late final double area = loops.fold(0.0, (a, l) => a + l.area);
}

double _dist(double ax, double ay, double bx, double by) =>
    math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));

/// The curves of [e] that can close an area in. Ellipses and splines come
/// as chords.
List<CadCurve> _boundaryCurves(CadEntity e) {
  List<CadCurve> chords(List<CadVec3> ps, {bool closed = false}) => [
    for (var i = 1; i < ps.length; i++)
      CadSegment(ps[i - 1].x, ps[i - 1].y, ps[i].x, ps[i].y),
    if (closed && ps.length > 2)
      CadSegment(ps.last.x, ps.last.y, ps.first.x, ps.first.y),
  ];
  // Mirroring can leave a flat object facing down.
  bool down(CadVec3 n) => n.z < 0 && n.x.abs() < 1e-9 && n.y.abs() < 1e-9;
  final curves = switch (e) {
    CadEllipse() => chords(_ellipse(e)),
    CadSpline() => chords(splinePoints(e), closed: e.closed),
    // A solid's corners zigzag: the third is opposite the first.
    CadSolid(corners: [final a, final b, final c, final d], :final normal)
        when normal.isUnitZ =>
      chords([a, b, d, c], closed: true),
    CadCircle(:final normal) when down(normal) => curvesOf(
      CadCircle(
        e.props,
        center: CadVec3(-e.center.x, e.center.y),
        radius: e.radius,
      ),
    ),
    CadArc(:final normal) when down(normal) => curvesOf(
      CadArc(
        e.props,
        center: CadVec3(-e.center.x, e.center.y),
        radius: e.radius,
        startAngle: math.pi - e.endAngle,
        endAngle: math.pi - e.startAngle,
      ),
    ),
    CadPolyline(:final normal) when !e.is3d && down(normal) => curvesOf(
      CadPolyline(
        e.props,
        vertices: [
          for (final v in e.vertices)
            CadPolylineVertex(-v.x, v.y, bulge: -v.bulge),
        ],
        closed: e.closed,
      ),
    ),
    _ => curvesOf(e),
  };
  return [
    for (final c in curves)
      if (_lengthOf(c) > 0) c,
  ];
}

/// An ellipse as chords of a degree, like the edges of hatches read from
/// files.
List<CadVec3> _ellipse(CadEllipse e) {
  final n = e.normal.normalized();
  final minor = n.cross(e.majorAxis) * e.ratio;
  var sweep = (e.endParam - e.startParam) % _tau;
  if (!sweep.isFinite) return const [];
  if (sweep < 1e-9) sweep = _tau;
  final steps = math.max(8, (sweep / math.pi * 180).ceil());
  return [
    for (var i = 0; i <= steps; i++)
      e.center +
          e.majorAxis * math.cos(e.startParam + sweep * i / steps) +
          minor * math.sin(e.startParam + sweep * i / steps),
  ];
}

bool _finite(CadCurve c) => switch (c) {
  CadSegment() => (c.x0 + c.y0 + c.x1 + c.y1).isFinite,
  CadArcCurve() => (c.cx + c.cy + c.r + c.start + c.sweep).isFinite,
};

double _lengthOf(CadCurve c) => switch (c) {
  CadSegment() => _dist(c.x0, c.y0, c.x1, c.y1),
  CadArcCurve() => c.r * c.sweep,
};

(double, double) _pointAt(CadCurve c, double t) {
  switch (c) {
    case CadSegment():
      return t == 1
          ? (c.x1, c.y1)
          : (c.x0 + (c.x1 - c.x0) * t, c.y0 + (c.y1 - c.y0) * t);
    case CadArcCurve():
      final a = c.start + (c.full && t == 1 ? 0 : c.sweep * t);
      return (c.cx + c.r * math.cos(a), c.cy + c.r * math.sin(a));
  }
}

/// Where along [c] the point of it nearest (x, y) is, from 0 to 1.
double _paramOf(CadCurve c, double x, double y) {
  switch (c) {
    case CadSegment():
      final dx = c.x1 - c.x0, dy = c.y1 - c.y0;
      final l2 = dx * dx + dy * dy;
      return (((x - c.x0) * dx + (y - c.y0) * dy) / l2).clamp(0.0, 1.0);
    case CadArcCurve():
      final a = (math.atan2(y - c.cy, x - c.cx) - c.start) % _tau;
      if (a <= c.sweep) return a / c.sweep;
      return a - c.sweep < _tau - a ? 1 : 0;
  }
}

/// The direction [c] runs in at [t].
(double, double) _heading(CadCurve c, double t) {
  switch (c) {
    case CadSegment():
      final l = _lengthOf(c);
      return ((c.x1 - c.x0) / l, (c.y1 - c.y0) / l);
    case CadArcCurve():
      final a = c.start + c.sweep * t;
      return (-math.sin(a), math.cos(a));
  }
}

CadBounds _boundsOf(CadCurve c) {
  final b = CadBounds();
  for (final t in const [0.0, 1.0]) {
    final (x, y) = _pointAt(c, t);
    b.add(x, y);
  }
  if (c is CadArcCurve) {
    for (var q = 0; q < 4; q++) {
      if (c.contains(q * math.pi / 2)) {
        b.add(
          c.cx + c.r * const [1, 0, -1, 0][q],
          c.cy + c.r * const [0, 1, 0, -1][q],
        );
      }
    }
  }
  return b;
}

List<CadCurve> _loopCurves(List<CadPolylineVertex> vs) =>
    curvesOf(CadPolyline(const CadEntityProps(), vertices: vs, closed: true));

/// Whether (x, y) is inside the loop [vs], following its arcs.
bool _inLoop(List<CadPolylineVertex> vs, double x, double y) {
  var inside = false;
  for (var i = 0; i < vs.length; i++) {
    final a = vs[i], b = vs[(i + 1) % vs.length];
    // Which side of the chord it is on, positive for the left. On the chord
    // counts as just to its right, or above a level one, so that two arcs on
    // one chord agree.
    var side = (b.x - a.x) * (y - a.y) - (b.y - a.y) * (x - a.x);
    if (side == 0) side = a.y - b.y;
    if (side == 0) side = b.x - a.x;
    if ((a.y > y) != (b.y > y) && (side > 0) == (b.y > a.y)) inside = !inside;
    // Between the chord and the arc, which is on the chord's right when it
    // runs counter-clockwise.
    if (side * a.bulge >= 0) continue;
    final c = bulgeArc(a.x, a.y, b.x, b.y, a.bulge);
    if (_dist(x, y, c.cx, c.cy) < c.r) inside = !inside;
  }
  return inside;
}

/// Boxes packed into a tree, to find those that overlap another. Unlike a
/// grid it doesn't mind a page border around small details.
class _BoxTree {
  _BoxTree(List<CadBounds> boxes) {
    var level = [
      for (var i = 0; i < boxes.length; i++) _Box(boxes[i], index: i),
    ];
    while (level.length > 1) {
      level = _pack(level);
    }
    _root = level.firstOrNull;
  }

  static const _width = 12;
  _Box? _root;

  static List<_Box> _pack(List<_Box> boxes) {
    boxes.sort((a, b) => a.x.compareTo(b.x));
    final groups = (boxes.length / _width).ceil();
    final column = _width * math.sqrt(groups).ceil();
    final out = <_Box>[];
    for (var i = 0; i < boxes.length; i += column) {
      final slice = boxes.sublist(i, math.min(i + column, boxes.length))
        ..sort((a, b) => a.y.compareTo(b.y));
      for (var j = 0; j < slice.length; j += _width) {
        final children = slice.sublist(j, math.min(j + _width, slice.length));
        final b = CadBounds();
        for (final c in children) {
          b.addBounds(c.bounds);
        }
        out.add(_Box(b, children: children));
      }
    }
    return out;
  }

  List<int> query(double x0, double y0, double x1, double y1) {
    final out = <int>[];
    void visit(_Box n) {
      final b = n.bounds;
      if (b.minX > x1 || b.maxX < x0 || b.minY > y1 || b.maxY < y0) return;
      n.children.isEmpty ? out.add(n.index) : n.children.forEach(visit);
    }

    if (_root case final root?) visit(root);
    return out;
  }
}

class _Box {
  _Box(this.bounds, {this.index = -1, this.children = const []});
  final CadBounds bounds;
  final int index;
  final List<_Box> children;
  double get x => bounds.minX + bounds.maxX;
  double get y => bounds.minY + bounds.maxY;
}
