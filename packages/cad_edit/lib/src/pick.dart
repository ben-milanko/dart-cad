import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

/// Finds the top-level entities of a display list under a point or in a
/// rectangle, using the primitives each one drew (so a block reference is
/// picked by any line of its block, and a hatch by its fill).
class CadPickIndex {
  CadPickIndex(CadDisplayList list) {
    for (final p in list.primitives) {
      final s = p.source;
      if (s == null) continue;
      final i = _index[s] ??= () {
        _entities.add(s);
        _prims.add([]);
        _bounds.add(CadBounds());
        _reach.add(CadBounds());
        return _entities.length - 1;
      }();
      _prims[i].add(p);
      _bounds[i].addBounds(p.bounds);
      _reach[i].addBounds(p.reach);
    }
    _grid = _Grid(_reach);
  }

  final _index = Map<CadEntity, int>.identity();
  final _entities = <CadEntity>[];
  final _prims = <List<CadPrimitive>>[];
  final _bounds = <CadBounds>[];

  /// Boxes to search in, which hold all of an endless line.
  final _reach = <CadBounds>[];
  late final _Grid _grid;

  int get length => _entities.length;

  /// The primitives [e] drew (empty when it drew nothing).
  List<CadPrimitive> primitivesOf(CadEntity e) {
    final i = _index[e];
    return i == null ? const [] : _prims[i];
  }

  /// Extents of what [e] drew.
  CadBounds? boundsOf(CadEntity e) {
    final i = _index[e];
    return i == null ? null : _bounds[i];
  }

  /// Extents of several entities.
  CadBounds boundsOfAll(Iterable<CadEntity> es) {
    final b = CadBounds();
    for (final e in es) {
      final x = boundsOf(e);
      if (x != null) b.addBounds(x);
    }
    return b;
  }

  /// Whether anything [e] drew is on layers [include] accepts.
  bool shows(CadEntity e, bool Function(String layer) include) {
    final i = _index[e];
    return i != null && _prims[i].any((p) => _drawnOn(i, p, include));
  }

  /// A viewport shows by its own layer, not by the model seen through it.
  bool _drawnOn(int i, CadPrimitive p, bool Function(String layer) include) =>
      _entities[i] is CadViewport ? p.isShown(include) : _shown(p, include);

  /// The entity nearest (x, y) within [tolerance] whose primitives are on
  /// layers [include] accepts, of those [where] accepts. Ties go to the one
  /// drawn last (on top).
  CadEntity? pick(
    double x,
    double y,
    double tolerance, {
    bool Function(String layer)? include,
    bool Function(CadEntity e)? where,
  }) {
    var best = -1;
    var bestD = tolerance;
    for (final i in _grid.query(
      x - tolerance,
      y - tolerance,
      x + tolerance,
      y + tolerance,
    )) {
      final b = _reach[i];
      if (x < b.minX - tolerance ||
          x > b.maxX + tolerance ||
          y < b.minY - tolerance ||
          y > b.maxY + tolerance) {
        continue;
      }
      if (where != null && !where(_entities[i])) continue;
      for (final p in _prims[i]) {
        // A clipped reference is picked by what shows in its boundary, but
        // a viewport isn't by the model seen through it.
        if (p is CadClipGroup && _entities[i] is CadViewport) continue;
        if (include != null && !_shown(p, include)) continue;
        final d = _distance(p, x, y, bestD, include);
        if (d < bestD || (d == bestD && i > best)) {
          bestD = d;
          best = i;
        }
      }
    }
    return best < 0 ? null : _entities[best];
  }

  /// Entities whose extents overlap the rectangle, in no particular order.
  Iterable<CadEntity> near(double x0, double y0, double x1, double y1) sync* {
    for (final i in _grid.query(x0, y0, x1, y1)) {
      final b = _reach[i];
      if (b.maxX >= x0 && b.minX <= x1 && b.maxY >= y0 && b.minY <= y1) {
        yield _entities[i];
      }
    }
  }

  /// Entities in the rectangle. A window selects those wholly inside it;
  /// a [crossing] selection also takes those it touches. Only primitives on
  /// layers [include] accepts count, and only entities [where] accepts.
  /// Results are in draw order.
  List<CadEntity> select(
    double x0,
    double y0,
    double x1,
    double y1, {
    bool crossing = false,
    bool Function(String layer)? include,
    bool Function(CadEntity e)? where,
  }) {
    final r = (
      math.min(x0, x1),
      math.min(y0, y1),
      math.max(x0, x1),
      math.max(y0, y1),
    );
    final hits = <int>[];
    for (final i in _grid.query(r.$1, r.$2, r.$3, r.$4)) {
      if (where != null && !where(_entities[i])) continue;
      final prims = [
        for (final p in _prims[i])
          if (include == null || _drawnOn(i, p, include)) p,
      ];
      if (prims.isEmpty) continue;
      final b = CadBounds();
      for (final p in prims) {
        b.addBounds(p.reach);
      }
      if (b.isEmpty) continue;
      final inside =
          b.minX >= r.$1 && b.maxX <= r.$3 && b.minY >= r.$2 && b.maxY <= r.$4;
      if (inside) {
        hits.add(i);
      } else if (crossing &&
          b.maxX >= r.$1 &&
          b.minX <= r.$3 &&
          b.maxY >= r.$2 &&
          b.minY <= r.$4 &&
          _entities[i] is! CadViewport &&
          prims.any((p) => _touches(p, r.$1, r.$2, r.$3, r.$4, include))) {
        hits.add(i);
      }
    }
    hits.sort();
    return [for (final i in hits) _entities[i]];
  }
}

/// Grid of entity bounding boxes.
class _Grid {
  _Grid(List<CadBounds> boxes) {
    final all = CadBounds();
    for (final b in boxes) {
      all.addBounds(b);
    }
    _all = all;
    final n = math.max(1, boxes.length);
    _side = math.max(1, math.min(256, math.sqrt(n / 2).ceil()));
    // Cells start where entities do, so that fewer straddle two cells.
    _cols = CadGridAxis([
      for (final b in boxes)
        if (!b.isEmpty) b.minX,
    ], _side);
    _rows = CadGridAxis([
      for (final b in boxes)
        if (!b.isEmpty) b.minY,
    ], _side);
    final cells = List<List<int>?>.filled(_side * _side, null);
    for (var i = 0; i < boxes.length; i++) {
      final b = boxes[i];
      if (b.isEmpty) continue;
      final (c0, r0) = _cell(b.minX, b.minY);
      final (c1, r1) = _cell(b.maxX, b.maxY);
      // Huge entities (borders, viewports) go in a list scanned every time
      // rather than into thousands of cells.
      if ((c1 - c0 + 1) * (r1 - r0 + 1) > 64) {
        _big.add(i);
        continue;
      }
      for (var r = r0; r <= r1; r++) {
        for (var c = c0; c <= c1; c++) {
          (cells[r * _side + c] ??= []).add(i);
        }
      }
    }
    _cells = cells;
  }

  late final CadBounds _all;
  late final int _side;
  late final CadGridAxis _cols, _rows;
  late final List<List<int>?> _cells;
  final _big = <int>[];

  (int, int) _cell(double x, double y) => (_cols.cellOf(x), _rows.cellOf(y));

  Iterable<int> query(double x0, double y0, double x1, double y1) {
    if (_all.isEmpty ||
        x1 < _all.minX ||
        x0 > _all.maxX ||
        y1 < _all.minY ||
        y0 > _all.maxY) {
      return const [];
    }
    final (c0, r0) = _cell(x0, y0);
    final (c1, r1) = _cell(x1, y1);
    final seen = <int>{..._big};
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final cell = _cells[r * _side + c];
        if (cell != null) seen.addAll(cell);
      }
    }
    return seen;
  }
}

double _segDist(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final dx = bx - ax, dy = by - ay;
  final l2 = dx * dx + dy * dy;
  var t = l2 == 0 ? 0.0 : ((px - ax) * dx + (py - ay) * dy) / l2;
  t = t.clamp(0.0, 1.0);
  final qx = ax + t * dx - px, qy = ay + t * dy - py;
  return math.sqrt(qx * qx + qy * qy);
}

double _polyDist(Float64List pts, double x, double y, bool closed) {
  final n = pts.length ~/ 2;
  if (n == 0) return double.infinity;
  if (n == 1) {
    return math.sqrt(math.pow(pts[0] - x, 2) + math.pow(pts[1] - y, 2));
  }
  var best = double.infinity;
  final segs = closed ? n : n - 1;
  for (var i = 0; i < segs; i++) {
    final j = (i + 1) % n;
    final d = _segDist(
      x,
      y,
      pts[i * 2],
      pts[i * 2 + 1],
      pts[j * 2],
      pts[j * 2 + 1],
    );
    if (d < best) best = d;
  }
  return best;
}

bool _inRing(Float64List r, double x, double y) {
  var inside = false;
  final n = r.length ~/ 2;
  for (var i = 0, j = n - 1; i < n; j = i++) {
    final xi = r[i * 2], yi = r[i * 2 + 1];
    final xj = r[j * 2], yj = r[j * 2 + 1];
    if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

/// Distance from (x, y) to [p]. Only what [include] accepts counts inside
/// a clipped reference, and only within [limit].
double _distance(
  CadPrimitive p,
  double x,
  double y,
  double limit,
  bool Function(String layer)? include,
) {
  switch (p) {
    case CadStroke(:final points, :final closed, :final arcs):
      if (arcs == null) return _polyDist(points, x, y, closed);
      var best = double.infinity;
      visitCadPieces(
        points,
        closed,
        arcs,
        line: (ax, ay, bx, by) =>
            best = math.min(best, _segDist(x, y, ax, ay, bx, by)),
        arc: (a) => best = math.min(best, a.distanceTo(x, y)),
      );
      return best;
    case CadSegments(:final points):
      var best = double.infinity;
      for (var i = 0; i + 3 < points.length; i += 4) {
        final d = _segDist(
          x,
          y,
          points[i],
          points[i + 1],
          points[i + 2],
          points[i + 3],
        );
        if (d < best) best = d;
      }
      return best;
    // A mask is picked by its frame, like an image, so that what lies on top
    // of it stays within reach.
    case CadFill(color: backgroundColor):
      return double.infinity;
    case CadFill(:final rings):
      var inside = false;
      var best = double.infinity;
      for (final r in rings) {
        if (_inRing(r, x, y)) inside = !inside;
        final d = _polyDist(r, x, y, true);
        if (d < best) best = d;
      }
      return inside ? 0 : best;
    case CadTextRun():
      final b = p.bounds;
      final dx = math.max(0.0, math.max(b.minX - x, x - b.maxX));
      final dy = math.max(0.0, math.max(b.minY - y, y - b.maxY));
      return math.sqrt(dx * dx + dy * dy);
    case CadClipGroup():
      return _clippedDistance(p, x, y, limit, include);
    // Images are picked by their frame, which is a stroke of its own.
    case CadRaster():
      return double.infinity;
  }
}

/// Whether any of [p] is on layers [include] accepts. A clipped reference
/// shows when anything in it does.
bool _shown(CadPrimitive p, bool Function(String layer) include) =>
    p is CadClipGroup
    ? p.children.any((c) => _shown(c, include))
    : p.isShown(include);

/// Distance to what [g] shows at (x, y), or infinity when that is outside
/// its boundary or further than [limit].
double _clippedDistance(
  CadClipGroup g,
  double x,
  double y,
  double limit,
  bool Function(String layer)? include,
) {
  var best = double.infinity;
  if (!_inRing(g.clip, x, y)) return best;
  for (final p in g.children) {
    // A reference can hold a whole model, so look closely only at what is
    // near.
    final b = p.bounds, r = math.min(best, limit);
    if (x < b.minX - r || x > b.maxX + r || y < b.minY - r || y > b.maxY + r) {
      continue;
    }
    if (include != null && !_shown(p, include)) continue;
    final d = _distance(p, x, y, r, include);
    if (d < best) best = d;
  }
  return best;
}

/// Whether the rectangle touches what [g] shows. The boundary counts as
/// its bounding box, which it nearly always is.
bool _clippedTouches(
  CadClipGroup g,
  double x0,
  double y0,
  double x1,
  double y1,
  bool Function(String layer)? include,
) {
  final c = g.bounds;
  final ax = math.max(x0, c.minX), ay = math.max(y0, c.minY);
  final bx = math.min(x1, c.maxX), by = math.min(y1, c.maxY);
  if (ax > bx || ay > by) return false;
  return g.children.any((p) {
    final b = p.bounds;
    if (b.maxX < ax || b.minX > bx || b.maxY < ay || b.minY > by) return false;
    return (include == null || _shown(p, include)) &&
        _touches(p, ax, ay, bx, by, include);
  });
}

bool _segHitsRect(
  double ax,
  double ay,
  double bx,
  double by,
  double x0,
  double y0,
  double x1,
  double y1,
) {
  // Liang–Barsky clip.
  var t0 = 0.0, t1 = 1.0;
  final dx = bx - ax, dy = by - ay;
  for (final (p, q) in [
    (-dx, ax - x0),
    (dx, x1 - ax),
    (-dy, ay - y0),
    (dy, y1 - ay),
  ]) {
    if (p == 0) {
      if (q < 0) return false;
    } else {
      final t = q / p;
      if (p < 0) {
        if (t > t1) return false;
        if (t > t0) t0 = t;
      } else {
        if (t < t0) return false;
        if (t < t1) t1 = t;
      }
    }
  }
  return true;
}

bool _polyHitsRect(
  Float64List pts,
  bool closed,
  double x0,
  double y0,
  double x1,
  double y1,
) {
  final n = pts.length ~/ 2;
  if (n == 1) {
    return pts[0] >= x0 && pts[0] <= x1 && pts[1] >= y0 && pts[1] <= y1;
  }
  final segs = closed ? n : n - 1;
  for (var i = 0; i < segs; i++) {
    final j = (i + 1) % n;
    if (_segHitsRect(
      pts[i * 2],
      pts[i * 2 + 1],
      pts[j * 2],
      pts[j * 2 + 1],
      x0,
      y0,
      x1,
      y1,
    )) {
      return true;
    }
  }
  return false;
}

bool _arcHitsRect(CadArcSpan a, double x0, double y0, double x1, double y1) {
  // Inside from one end, or through a side.
  final (x, y) = a.at(a.t0);
  return x >= x0 && x <= x1 && y >= y0 && y <= y1 ||
      a.intersectSegment(x0, y0, x1, y0).isNotEmpty ||
      a.intersectSegment(x1, y0, x1, y1).isNotEmpty ||
      a.intersectSegment(x1, y1, x0, y1).isNotEmpty ||
      a.intersectSegment(x0, y1, x0, y0).isNotEmpty;
}

bool _touches(
  CadPrimitive p,
  double x0,
  double y0,
  double x1,
  double y1,
  bool Function(String layer)? include,
) {
  switch (p) {
    case CadStroke(:final points, :final closed, :final arcs):
      if (arcs == null) return _polyHitsRect(points, closed, x0, y0, x1, y1);
      var hit = false;
      visitCadPieces(
        points,
        closed,
        arcs,
        line: (ax, ay, bx, by) =>
            hit = hit || _segHitsRect(ax, ay, bx, by, x0, y0, x1, y1),
        arc: (a) => hit = hit || _arcHitsRect(a, x0, y0, x1, y1),
      );
      return hit;
    case CadSegments(:final points):
      for (var i = 0; i + 3 < points.length; i += 4) {
        if (_segHitsRect(
          points[i],
          points[i + 1],
          points[i + 2],
          points[i + 3],
          x0,
          y0,
          x1,
          y1,
        )) {
          return true;
        }
      }
      return false;
    case CadFill(color: backgroundColor):
      return false;
    case CadFill(:final rings):
      for (final r in rings) {
        if (_polyHitsRect(r, true, x0, y0, x1, y1)) return true;
      }
      // The rectangle may sit wholly inside the fill.
      var inside = false;
      for (final r in rings) {
        if (_inRing(r, x0, y0)) inside = !inside;
      }
      return inside;
    case CadTextRun():
      final b = p.bounds;
      return b.maxX >= x0 && b.minX <= x1 && b.maxY >= y0 && b.minY <= y1;
    case CadClipGroup():
      return _clippedTouches(p, x0, y0, x1, y1, include);
    case CadRaster():
      return false;
  }
}
