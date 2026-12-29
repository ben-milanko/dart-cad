import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

import 'edit_session.dart';

/// Finds the top-level entities of a display list under a point or in a
/// rectangle, using the primitives each one drew (so a block reference is
/// picked by any line of its block, and a hatch by its fill).
class CadPickIndex {
  CadPickIndex(CadDisplayList list) {
    final cap = math.max(16, math.min(list.primitives.length, 4096));
    _reach = Float64List(cap * 4);
    _order = Float64List(cap);
    _behind = Uint8List(cap);
    CadEntity? lastEntity;
    var lastSlot = -1;
    for (final p in list.primitives) {
      final s = p.source;
      // A viewport is picked by its border, not by the model seen in it.
      if (s == null || s is CadViewport && p is CadClipGroup) continue;
      final int i;
      if (identical(s, lastEntity)) {
        i = lastSlot;
      } else {
        final existing = _index[s];
        if (existing != null) {
          i = existing;
        } else {
          i = _entities.length;
          _ensureCapacity(i + 1);
          _index[s] = i;
          _entities.add(s);
          _prims.add([p]);
          _bounds.add(p.bounds);
          final r = p.reach;
          final o = i * 4;
          _reach[o] = r.minX;
          _reach[o + 1] = r.minY;
          _reach[o + 2] = r.maxX;
          _reach[o + 3] = r.maxY;
          _order[i] = i.toDouble();
          if (p.behind) {
            _behind[i] = 1;
            _maxBehindOrder = i.toDouble();
          }
          _length++;
          lastEntity = s;
          lastSlot = i;
          continue;
        }
      }
      final ps = _prims[i]!;
      if (ps.length == 1) {
        // Don't mutate the single primitive's own cached bounds object.
        _bounds[i] = CadBounds()..addBounds(_bounds[i]!);
      }
      ps.add(p);
      _bounds[i]!.addBounds(p.bounds);
      final r = p.reach;
      if (!r.isEmpty) {
        final o = i * 4;
        if (r.minX < _reach[o]) _reach[o] = r.minX;
        if (r.minY < _reach[o + 1]) _reach[o + 1] = r.minY;
        if (r.maxX > _reach[o + 2]) _reach[o + 2] = r.maxX;
        if (r.maxY > _reach[o + 3]) _reach[o + 3] = r.maxY;
      }
      lastEntity = s;
      lastSlot = i;
    }
    _maxOrder = _entities.isEmpty ? -1.0 : (_entities.length - 1).toDouble();
    _grid = _Grid(_reach, _entities.length);
  }

  final _index = Map<CadEntity, int>.identity();
  final _entities = <CadEntity?>[];
  final _prims = <List<CadPrimitive>?>[];
  final _bounds = <CadBounds?>[];

  /// Boxes to search in, which hold all of an endless line: flat
  /// `[minX, minY, maxX, maxY]` per slot.
  late Float64List _reach;

  /// Draw-order rank per slot; higher is drawn later (on top).
  late Float64List _order;

  /// 1 when the slot's first primitive has `behind == true`.
  late Uint8List _behind;

  int _length = 0;
  double _maxOrder = -1;
  double _maxBehindOrder = -1;
  int _edits = 0;
  late final _Grid _grid;

  void _ensureCapacity(int need) {
    final cap = _order.length;
    if (need <= cap) return;
    var next = cap * 2;
    while (next < need) {
      next *= 2;
    }
    _reach = Float64List(next * 4)..setRange(0, cap * 4, _reach);
    _order = Float64List(next)..setRange(0, cap, _order);
    _behind = Uint8List(next)..setRange(0, cap, _behind);
  }

  int get length => _length;

  /// Updates this index in place for [change], using [groups] as the new
  /// primitives of each entity in [CadEditChange.added]. Returns false when a
  /// full rebuild is needed (large churn, behind-layer fills, or exhausted
  /// order precision); when false is returned the index is left untouched.
  bool apply(CadEditChange change, Map<CadEntity, List<CadPrimitive>> groups) {
    final removed = change.removed, added = change.added;
    final nChanged = removed.length + added.length;
    if (nChanged == 0) return true;
    if (_entities.isEmpty ||
        nChanged > math.max(64, _length ~/ 8) ||
        _edits + nChanged > math.max(256, _entities.length ~/ 4)) {
      return false;
    }
    for (final e in removed) {
      final slot = _index[e];
      if (slot != null && _behind[slot] != 0) return false;
    }
    for (final e in added) {
      final ps = groups[e];
      if (ps == null) continue;
      for (final p in ps) {
        if (p.behind || (e is CadViewport && p is CadClipGroup)) return false;
      }
    }

    // Fast path 1: pure 1-to-1 in-place replacement (Move, Rotate, Scale,
    // Grip drag, Properties, and their Undos).
    if (change.inPlace && removed.length == added.length) {
      var allPresentOrEmpty = true;
      for (var k = 0; k < removed.length; k++) {
        if (_index[removed[k]] == null &&
            (groups[added[k]]?.isNotEmpty ?? false)) {
          allPresentOrEmpty = false;
          break;
        }
      }
      if (allPresentOrEmpty) {
        for (var k = 0; k < removed.length; k++) {
          final old = removed[k], next = added[k];
          final slot = _index.remove(old);
          if (slot == null) continue;
          final ps = groups[next];
          final o = slot * 4;
          _grid.remove(
            slot,
            _reach[o],
            _reach[o + 1],
            _reach[o + 2],
            _reach[o + 3],
          );
          if (ps == null || ps.isEmpty) {
            _entities[slot] = null;
            _prims[slot] = null;
            _bounds[slot] = null;
            _reach[o] = double.infinity;
            _reach[o + 2] = double.negativeInfinity;
            _length--;
          } else {
            _writeSlot(slot, next, ps, _order[slot]);
            _index[next] = slot;
            _grid.insert(
              slot,
              _reach[o],
              _reach[o + 1],
              _reach[o + 2],
              _reach[o + 3],
            );
          }
        }
        _edits += nChanged;
        return true;
      }
    }

    // Fast path 2: pure removal (Erase).
    if (added.isEmpty) {
      for (final old in removed) {
        _removeEntity(old);
      }
      _edits += nChanged;
      return true;
    }

    // Fast path 3: pure append at end of list (Draw, Copy, Paste).
    final list = change.list;
    if (removed.isEmpty && list.length >= added.length) {
      var atEnd = true;
      final base = list.length - added.length;
      for (var k = 0; k < added.length; k++) {
        if (!identical(list[base + k], added[k])) {
          atEnd = false;
          break;
        }
      }
      if (atEnd) {
        for (final next in added) {
          final ps = groups[next];
          if (ps == null || ps.isEmpty) continue;
          _appendEntity(next, ps, ++_maxOrder);
        }
        _edits += nChanged;
        return true;
      }
    }

    // General small edit: compute draw-order ranks from change.addedAt before
    // mutating anything so precision exhaustion falls back cleanly.
    final addedAt = change.addedAt;
    if (addedAt == null || addedAt.length != added.length) return false;
    final removedSet = Set<CadEntity>.identity()..addAll(removed);
    final addedSet = Set<CadEntity>.identity()..addAll(added);
    final orders = Float64List(added.length);
    var nextMax = _maxOrder;
    var k = 0;
    while (k < added.length) {
      // Group consecutive added entries that have no surviving indexed entity
      // between them.
      var end = k + 1;
      var hi = double.nan;
      while (end < added.length) {
        var foundBetween = false;
        for (var p = addedAt[end - 1] + 1; p < addedAt[end]; p++) {
          final e = list[p];
          if (removedSet.contains(e) || addedSet.contains(e)) continue;
          final s = _index[e];
          if (s != null && _behind[s] == 0) {
            hi = _order[s];
            foundBetween = true;
            break;
          }
        }
        if (foundBetween) break;
        end++;
      }
      var lo = _maxBehindOrder;
      for (var p = addedAt[k] - 1; p >= 0; p--) {
        final e = list[p];
        if (removedSet.contains(e) || addedSet.contains(e)) continue;
        final s = _index[e];
        if (s != null && _behind[s] == 0) {
          lo = _order[s];
          break;
        }
      }
      if (hi.isNaN) {
        for (var p = addedAt[end - 1] + 1; p < list.length; p++) {
          final e = list[p];
          if (removedSet.contains(e) || addedSet.contains(e)) continue;
          final s = _index[e];
          if (s != null && _behind[s] == 0) {
            hi = _order[s];
            break;
          }
        }
      }
      final count = end - k;
      if (hi.isNaN) {
        for (var j = 0; j < count; j++) {
          orders[k + j] = ++nextMax;
        }
      } else {
        var prev = lo;
        for (var j = 0; j < count; j++) {
          final v = lo + (hi - lo) * (j + 1) / (count + 1);
          if (!(v > prev && v < hi)) return false;
          orders[k + j] = v;
          prev = v;
        }
      }
      k = end;
    }

    for (final old in removed) {
      _removeEntity(old);
    }
    _maxOrder = nextMax;
    for (var j = 0; j < added.length; j++) {
      final next = added[j];
      final ps = groups[next];
      if (ps == null || ps.isEmpty) continue;
      _appendEntity(next, ps, orders[j]);
    }
    _edits += nChanged;
    return true;
  }

  void _removeEntity(CadEntity old) {
    final slot = _index.remove(old);
    if (slot == null) return;
    final o = slot * 4;
    _grid.remove(slot, _reach[o], _reach[o + 1], _reach[o + 2], _reach[o + 3]);
    _entities[slot] = null;
    _prims[slot] = null;
    _bounds[slot] = null;
    _reach[o] = double.infinity;
    _reach[o + 2] = double.negativeInfinity;
    _length--;
  }

  void _appendEntity(CadEntity entity, List<CadPrimitive> ps, double order) {
    final slot = _entities.length;
    _ensureCapacity(slot + 1);
    _entities.add(entity);
    _prims.add(ps);
    _bounds.add(null);
    _writeSlot(slot, entity, ps, order);
    _index[entity] = slot;
    _length++;
    final o = slot * 4;
    _grid.insert(slot, _reach[o], _reach[o + 1], _reach[o + 2], _reach[o + 3]);
  }

  void _writeSlot(
    int slot,
    CadEntity entity,
    List<CadPrimitive> ps,
    double order,
  ) {
    _entities[slot] = entity;
    _prims[slot] = ps;
    _order[slot] = order;
    _behind[slot] = 0;
    final o = slot * 4;
    if (ps.length == 1) {
      final p = ps[0];
      _bounds[slot] = p.bounds;
      final r = p.reach;
      _reach[o] = r.minX;
      _reach[o + 1] = r.minY;
      _reach[o + 2] = r.maxX;
      _reach[o + 3] = r.maxY;
      return;
    }
    final b = CadBounds();
    var minX = double.infinity, minY = double.infinity;
    var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final p in ps) {
      b.addBounds(p.bounds);
      final r = p.reach;
      if (!r.isEmpty) {
        if (r.minX < minX) minX = r.minX;
        if (r.minY < minY) minY = r.minY;
        if (r.maxX > maxX) maxX = r.maxX;
        if (r.maxY > maxY) maxY = r.maxY;
      }
    }
    _bounds[slot] = b;
    _reach[o] = minX;
    _reach[o + 1] = minY;
    _reach[o + 2] = maxX;
    _reach[o + 3] = maxY;
  }

  /// The primitives [e] drew (empty when it drew nothing). A viewport drew
  /// its border: the model in it isn't its own.
  List<CadPrimitive> primitivesOf(CadEntity e) {
    final i = _index[e];
    return i == null ? const [] : _prims[i]!;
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
    if (i == null) return false;
    for (final p in _prims[i]!) {
      if (_shown(p, include)) return true;
    }
    return false;
  }

  /// Like [shows], but returns null when [e] drew no primitives in this index.
  bool? showsIfPresent(CadEntity e, bool Function(String layer) include) {
    final i = _index[e];
    if (i == null) return null;
    for (final p in _prims[i]!) {
      if (_shown(p, include)) return true;
    }
    return false;
  }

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
    var bestOrder = double.negativeInfinity;
    var bestD = tolerance;
    final reach = _reach;
    _grid.forEach(
      x - tolerance,
      y - tolerance,
      x + tolerance,
      y + tolerance,
      _entities.length,
      (i) {
        final o = i * 4;
        if (x < reach[o] - tolerance ||
            x > reach[o + 2] + tolerance ||
            y < reach[o + 1] - tolerance ||
            y > reach[o + 3] + tolerance) {
          return;
        }
        final entity = _entities[i];
        if (entity == null) return;
        if (where != null && !where(entity)) return;
        for (final p in _prims[i]!) {
          if (include != null && !_shown(p, include)) continue;
          final d = _distance(p, x, y, bestD, include);
          if (d < bestD || (d == bestD && _order[i] > bestOrder)) {
            bestD = d;
            best = i;
            bestOrder = _order[i];
          }
        }
      },
    );
    return best < 0 ? null : _entities[best];
  }

  /// Entities whose extents overlap the rectangle, in no particular order.
  Iterable<CadEntity> near(double x0, double y0, double x1, double y1) {
    final reach = _reach;
    final out = <CadEntity>[];
    _grid.forEach(x0, y0, x1, y1, _entities.length, (i) {
      final o = i * 4;
      if (reach[o + 2] >= x0 &&
          reach[o] <= x1 &&
          reach[o + 3] >= y0 &&
          reach[o + 1] <= y1) {
        final entity = _entities[i];
        if (entity != null) out.add(entity);
      }
    });
    return out;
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
    final rx0 = math.min(x0, x1), ry0 = math.min(y0, y1);
    final rx1 = math.max(x0, x1), ry1 = math.max(y0, y1);
    final hits = <int>[];
    _grid.forEach(rx0, ry0, rx1, ry1, _entities.length, (i) {
      final entity = _entities[i];
      if (entity == null) return;
      if (where != null && !where(entity)) return;
      final ps = _prims[i]!;
      if (ps.length == 1) {
        final p = ps[0];
        if (include != null && !_shown(p, include)) return;
        final b = p.reach;
        if (b.isEmpty) return;
        if (b.minX >= rx0 && b.maxX <= rx1 && b.minY >= ry0 && b.maxY <= ry1) {
          hits.add(i);
        } else if (crossing &&
            b.maxX >= rx0 &&
            b.minX <= rx1 &&
            b.maxY >= ry0 &&
            b.minY <= ry1 &&
            _touches(p, rx0, ry0, rx1, ry1, include)) {
          hits.add(i);
        }
        return;
      }
      final prims = include == null
          ? ps
          : [
              for (final p in ps)
                if (_shown(p, include)) p,
            ];
      if (prims.isEmpty) return;
      var minX = double.infinity, minY = double.infinity;
      var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
      for (final p in prims) {
        final r = p.reach;
        if (!r.isEmpty) {
          if (r.minX < minX) minX = r.minX;
          if (r.minY < minY) minY = r.minY;
          if (r.maxX > maxX) maxX = r.maxX;
          if (r.maxY > maxY) maxY = r.maxY;
        }
      }
      if (minX > maxX) return;
      if (minX >= rx0 && maxX <= rx1 && minY >= ry0 && maxY <= ry1) {
        hits.add(i);
      } else if (crossing &&
          maxX >= rx0 &&
          minX <= rx1 &&
          maxY >= ry0 &&
          minY <= ry1 &&
          prims.any((p) => _touches(p, rx0, ry0, rx1, ry1, include))) {
        hits.add(i);
      }
    });
    hits.sort((a, b) => _order[a].compareTo(_order[b]));
    return [for (final i in hits) _entities[i]!];
  }

  /// Entities the open line through [path] crosses, in draw order. It may
  /// cross itself.
  List<CadEntity> selectFence(
    List<(double, double)> path, {
    bool Function(String layer)? include,
    bool Function(CadEntity e)? where,
  }) => _along(
    path,
    include,
    where,
    (prims) => prims.any((p) => _pathTouches(p, path, false, include)),
  );

  /// Entities inside [polygon] ([crossing]: or crossed by it), in draw
  /// order.
  List<CadEntity> selectPolygon(
    List<(double, double)> polygon, {
    bool crossing = false,
    bool Function(String layer)? include,
    bool Function(CadEntity e)? where,
  }) {
    if (polygon.length < 3) return const [];
    final ring = Float64List.fromList([
      for (final (x, y) in polygon) ...[x, y],
    ]);
    final box = CadBounds();
    for (final (x, y) in polygon) {
      box.add(x, y);
    }
    bool inside(CadPrimitive p) {
      final b = p.reach;
      return b.isEmpty ||
          b.minX >= box.minX &&
              b.maxX <= box.maxX &&
              b.minY >= box.minY &&
              b.maxY <= box.maxY &&
              !_pathTouches(p, polygon, true, include) &&
              _startsIn(p, ring);
    }

    return _along(
      polygon,
      include,
      where,
      (prims) => crossing
          ? prims.any(
              (p) =>
                  _pathTouches(p, polygon, true, include) ||
                  !p.reach.isEmpty && inside(p),
            )
          : prims.every(inside) && prims.any((p) => !p.reach.isEmpty),
    );
  }

  /// Entities near [path] whose primitives pass [test].
  List<CadEntity> _along(
    List<(double, double)> path,
    bool Function(String layer)? include,
    bool Function(CadEntity e)? where,
    bool Function(List<CadPrimitive> shown) test,
  ) {
    final box = CadBounds();
    for (final (x, y) in path) {
      box.add(x, y);
    }
    if (box.isEmpty) return const [];
    final hits = <int>[];
    _grid.forEach(box.minX, box.minY, box.maxX, box.maxY, _entities.length, (
      i,
    ) {
      final e = _entities[i];
      if (e == null) return;
      if (where != null && !where(e)) return;
      final ps = _prims[i]!;
      final shown = include == null
          ? ps
          : [
              for (final p in ps)
                if (_shown(p, include)) p,
            ];
      if (shown.isNotEmpty && test(shown)) hits.add(i);
    });
    hits.sort((a, b) => _order[a].compareTo(_order[b]));
    return [for (final i in hits) _entities[i]!];
  }
}

/// Whether the line through [path] (back to its start when [closed]) meets
/// what [p] draws.
bool _pathTouches(
  CadPrimitive p,
  List<(double, double)> path,
  bool closed,
  bool Function(String layer)? include,
) {
  final b = p.reach;
  final n = closed ? path.length : path.length - 1;
  for (var i = 0; i < n; i++) {
    final (ax, ay) = path[i];
    final (bx, by) = path[(i + 1) % path.length];
    if (_segHitsRect(ax, ay, bx, by, b.minX, b.minY, b.maxX, b.maxY) &&
        _segTouches(p, ax, ay, bx, by, include)) {
      return true;
    }
  }
  return false;
}

bool _segTouches(
  CadPrimitive p,
  double ax,
  double ay,
  double bx,
  double by,
  bool Function(String layer)? include,
) {
  bool line(double cx, double cy, double dx, double dy) =>
      _segsMeet(ax, ay, bx, by, cx, cy, dx, dy);
  switch (p) {
    case CadStroke(:final points, :final closed, :final arcs):
      var hit = false;
      visitCadPieces(
        points,
        closed,
        arcs,
        line: (x0, y0, x1, y1) => hit = hit || line(x0, y0, x1, y1),
        arc: (a) => hit = hit || a.intersectSegment(ax, ay, bx, by).isNotEmpty,
      );
      return hit;
    case CadSegments(:final points):
      for (var i = 0; i + 3 < points.length; i += 4) {
        if (line(points[i], points[i + 1], points[i + 2], points[i + 3])) {
          return true;
        }
      }
      return false;
    case CadFill(color: backgroundColor):
      return false;
    case CadFill(:final rings):
      var inside = false;
      for (final r in rings) {
        final n = r.length ~/ 2;
        for (var i = 0, j = n - 1; i < n; j = i++) {
          if (line(r[j * 2], r[j * 2 + 1], r[i * 2], r[i * 2 + 1])) return true;
        }
        if (_inRing(r, ax, ay)) inside = !inside;
      }
      return inside;
    // The caller has tested its box.
    case CadTextRun():
      return true;
    case CadClipGroup():
      final c = p.bounds;
      final part = _clipSeg(ax, ay, bx, by, c.minX, c.minY, c.maxX, c.maxY);
      if (part == null) return false;
      final (x0, y0, x1, y1) = part;
      return p.children.any((k) {
        final b = k.reach;
        return (include == null || _shown(k, include)) &&
            _segHitsRect(x0, y0, x1, y1, b.minX, b.minY, b.maxX, b.maxY) &&
            _segTouches(k, x0, y0, x1, y1, include);
      });
    case CadRaster():
      return false;
  }
}

/// Whether each part of [p] begins inside [ring]: with nothing crossing the
/// ring, all of it is inside.
bool _startsIn(CadPrimitive p, Float64List ring) {
  switch (p) {
    case CadStroke(:final points):
      return points.length < 2 || _inRing(ring, points[0], points[1]);
    case CadSegments(:final points):
      for (var i = 0; i + 3 < points.length; i += 4) {
        if (!_inRing(ring, points[i], points[i + 1])) return false;
      }
      return true;
    case CadFill(:final rings):
      return rings.every((r) => r.length < 2 || _inRing(ring, r[0], r[1]));
    case CadTextRun() || CadClipGroup() || CadRaster():
      final b = p.bounds;
      return _inRing(ring, b.minX, b.minY) &&
          _inRing(ring, b.maxX, b.minY) &&
          _inRing(ring, b.maxX, b.maxY) &&
          _inRing(ring, b.minX, b.maxY);
  }
}

/// Whether segments ab and cd meet, ends included.
bool _segsMeet(
  double ax,
  double ay,
  double bx,
  double by,
  double cx,
  double cy,
  double dx,
  double dy,
) {
  double side(double px, double py, double qx, double qy, double x, double y) =>
      (qx - px) * (y - py) - (qy - py) * (x - px);
  final c = side(ax, ay, bx, by, cx, cy), d = side(ax, ay, bx, by, dx, dy);
  final a = side(cx, cy, dx, dy, ax, ay), b = side(cx, cy, dx, dy, bx, by);
  // The boxes settle segments on one line.
  return c * d <= 0 &&
      a * b <= 0 &&
      math.max(ax, bx) >= math.min(cx, dx) &&
      math.max(cx, dx) >= math.min(ax, bx) &&
      math.max(ay, by) >= math.min(cy, dy) &&
      math.max(cy, dy) >= math.min(ay, by);
}

/// Grid of entity bounding boxes.
class _Grid {
  _Grid(Float64List boxes, int count) {
    var minX = double.infinity, minY = double.infinity;
    var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    var nonEmpty = 0;
    for (var i = 0, o = 0; i < count; i++, o += 4) {
      final x0 = boxes[o], y0 = boxes[o + 1];
      final x1 = boxes[o + 2], y1 = boxes[o + 3];
      if (x0 > x1) continue;
      nonEmpty++;
      if (x0 < minX) minX = x0;
      if (y0 < minY) minY = y0;
      if (x1 > maxX) maxX = x1;
      if (y1 > maxY) maxY = y1;
    }
    _minX = minX;
    _minY = minY;
    _maxX = maxX;
    _maxY = maxY;
    final n = math.max(1, count);
    _side = math.max(1, math.min(256, math.sqrt(n / 2).ceil()));
    // Cells start where entities do, so that fewer straddle two cells.
    final xs = Float64List(nonEmpty), ys = Float64List(nonEmpty);
    for (var i = 0, o = 0, k = 0; i < count; i++, o += 4) {
      if (boxes[o] > boxes[o + 2]) continue;
      xs[k] = boxes[o];
      ys[k++] = boxes[o + 1];
    }
    _cols = CadGridAxis(xs, _side);
    _rows = CadGridAxis(ys, _side);
    final cells = List<List<int>?>.filled(_side * _side, null);
    final side = _side;
    for (var i = 0, o = 0; i < count; i++, o += 4) {
      final x0 = boxes[o], x1 = boxes[o + 2];
      if (x0 > x1) continue;
      final c0 = _cols.cellOf(x0), r0 = _rows.cellOf(boxes[o + 1]);
      final c1 = _cols.cellOf(x1), r1 = _rows.cellOf(boxes[o + 3]);
      // Huge entities (borders, viewports) go in a list scanned every time
      // rather than into thousands of cells.
      if ((c1 - c0 + 1) * (r1 - r0 + 1) > 64) {
        _big.add(i);
        continue;
      }
      for (var r = r0; r <= r1; r++) {
        final row = r * side;
        for (var c = c0; c <= c1; c++) {
          (cells[row + c] ??= []).add(i);
        }
      }
    }
    _cells = cells;
  }

  double _minX = double.infinity, _minY = double.infinity;
  double _maxX = double.negativeInfinity, _maxY = double.negativeInfinity;
  late final int _side;
  late final CadGridAxis _cols, _rows;
  late final List<List<int>?> _cells;
  final _big = <int>[];
  Int32List _seen = Int32List(0);
  int _stamp = 0;

  void insert(int id, double x0, double y0, double x1, double y1) {
    if (x0 > x1) return;
    if (x0 < _minX) _minX = x0;
    if (y0 < _minY) _minY = y0;
    if (x1 > _maxX) _maxX = x1;
    if (y1 > _maxY) _maxY = y1;
    final c0 = _cols.cellOf(x0), r0 = _rows.cellOf(y0);
    final c1 = _cols.cellOf(x1), r1 = _rows.cellOf(y1);
    if ((c1 - c0 + 1) * (r1 - r0 + 1) > 64) {
      _big.add(id);
      return;
    }
    final side = _side;
    for (var r = r0; r <= r1; r++) {
      final row = r * side;
      for (var c = c0; c <= c1; c++) {
        (_cells[row + c] ??= []).add(id);
      }
    }
  }

  void remove(int id, double x0, double y0, double x1, double y1) {
    if (x0 > x1) return;
    final c0 = _cols.cellOf(x0), r0 = _rows.cellOf(y0);
    final c1 = _cols.cellOf(x1), r1 = _rows.cellOf(y1);
    if ((c1 - c0 + 1) * (r1 - r0 + 1) > 64) {
      _removeFrom(_big, id);
      return;
    }
    final side = _side;
    for (var r = r0; r <= r1; r++) {
      final row = r * side;
      for (var c = c0; c <= c1; c++) {
        _removeFrom(_cells[row + c], id);
      }
    }
  }

  static void _removeFrom(List<int>? list, int id) {
    if (list == null) return;
    for (var i = list.length - 1; i >= 0; i--) {
      if (list[i] == id) {
        final last = list.removeLast();
        if (i < list.length) list[i] = last;
        return;
      }
    }
  }

  void forEach(
    double x0,
    double y0,
    double x1,
    double y1,
    int slots,
    void Function(int id) visit,
  ) {
    if (_minX > _maxX || x1 < _minX || x0 > _maxX || y1 < _minY || y0 > _maxY) {
      return;
    }
    final c0 = _cols.cellOf(x0), r0 = _rows.cellOf(y0);
    final c1 = _cols.cellOf(x1), r1 = _rows.cellOf(y1);
    if (c0 == c1 && r0 == r1 && _big.isEmpty) {
      final cell = _cells[r0 * _side + c0];
      if (cell == null) return;
      for (var k = 0; k < cell.length; k++) {
        visit(cell[k]);
      }
      return;
    }
    if (_seen.length < slots) {
      var cap = math.max(64, _seen.length * 2);
      while (cap < slots) {
        cap *= 2;
      }
      _seen = Int32List(cap);
      _stamp = 0;
    }
    if (++_stamp == 0x7FFFFFFF) {
      _seen.fillRange(0, _seen.length, 0);
      _stamp = 1;
    }
    final stamp = _stamp, seen = _seen;
    for (var k = 0; k < _big.length; k++) {
      final id = _big[k];
      seen[id] = stamp;
      visit(id);
    }
    final side = _side;
    for (var r = r0; r <= r1; r++) {
      final row = r * side;
      for (var c = c0; c <= c1; c++) {
        final cell = _cells[row + c];
        if (cell == null) continue;
        for (var k = 0; k < cell.length; k++) {
          final id = cell[k];
          if (seen[id] == stamp) continue;
          seen[id] = stamp;
          visit(id);
        }
      }
    }
  }
}

double _segDist2(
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
  if (t < 0) {
    t = 0;
  } else if (t > 1) {
    t = 1;
  }
  final qx = ax + t * dx - px, qy = ay + t * dy - py;
  return qx * qx + qy * qy;
}

double _segDist(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) => math.sqrt(_segDist2(px, py, ax, ay, bx, by));

double _polyDist(Float64List pts, double x, double y, bool closed) {
  final n = pts.length ~/ 2;
  if (n == 0) return double.infinity;
  if (n == 1) {
    final dx = pts[0] - x, dy = pts[1] - y;
    return math.sqrt(dx * dx + dy * dy);
  }
  var best = double.infinity;
  final segs = closed ? n : n - 1;
  for (var i = 0; i < segs; i++) {
    final j = i + 1 == n ? 0 : i + 1;
    final d = _segDist2(
      x,
      y,
      pts[i * 2],
      pts[i * 2 + 1],
      pts[j * 2],
      pts[j * 2 + 1],
    );
    if (d < best) best = d;
  }
  return math.sqrt(best);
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

/// The layer of whichever of [drawn] is nearest (x, y) within [tolerance],
/// also of what is in a viewport. Only layers [include] accepts count.
String? layerNearest(
  Iterable<CadPrimitive> drawn,
  double x,
  double y,
  double tolerance, {
  bool Function(String layer)? include,
}) {
  String? best;
  var bestD = tolerance;
  void look(Iterable<CadPrimitive> ps) {
    for (final p in ps) {
      if (p is CadClipGroup) {
        look(p.children);
        continue;
      }
      if (include != null && !p.isShown(include)) continue;
      final d = _distance(p, x, y, bestD, include);
      if (d <= bestD) {
        bestD = d;
        best = p.layer;
      }
    }
  }

  look(drawn);
  return best;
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
        final d = _segDist2(
          x,
          y,
          points[i],
          points[i + 1],
          points[i + 2],
          points[i + 3],
        );
        if (d < best) best = d;
      }
      return math.sqrt(best);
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
  // Fast reject on segment bounding box, then Liang–Barsky clip.
  if (ax < x0 && bx < x0 ||
      ax > x1 && bx > x1 ||
      ay < y0 && by < y0 ||
      ay > y1 && by > y1) {
    return false;
  }
  var t0 = 0.0, t1 = 1.0;
  final dx = bx - ax, dy = by - ay;
  if (dx != 0) {
    var a = (x0 - ax) / dx, b = (x1 - ax) / dx;
    if (dx < 0) (a, b) = (b, a);
    if (a > t0) t0 = a;
    if (b < t1) t1 = b;
    if (t0 > t1) return false;
  }
  if (dy != 0) {
    var a = (y0 - ay) / dy, b = (y1 - ay) / dy;
    if (dy < 0) (a, b) = (b, a);
    if (a > t0) t0 = a;
    if (b < t1) t1 = b;
    if (t0 > t1) return false;
  }
  return true;
}

/// The part of a segment inside a rectangle, or null when it misses.
(double, double, double, double)? _clipSeg(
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
  if (dx == 0) {
    if (ax < x0 || ax > x1) return null;
  } else {
    var a = (x0 - ax) / dx, b = (x1 - ax) / dx;
    if (dx < 0) (a, b) = (b, a);
    if (a > t0) t0 = a;
    if (b < t1) t1 = b;
    if (t0 > t1) return null;
  }
  if (dy == 0) {
    if (ay < y0 || ay > y1) return null;
  } else {
    var a = (y0 - ay) / dy, b = (y1 - ay) / dy;
    if (dy < 0) (a, b) = (b, a);
    if (a > t0) t0 = a;
    if (b < t1) t1 = b;
    if (t0 > t1) return null;
  }
  return (ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1);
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
