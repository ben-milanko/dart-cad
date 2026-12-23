import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// Triangles filling the straight-sided [outer] loop (counter-clockwise)
/// less its [holes] (clockwise).
///
/// Returns indexes, three a triangle and counter-clockwise, into [outer]
/// followed by each hole in turn. Every boundary segment ends up on exactly
/// one triangle, so faces built from the same loops join without gaps.
List<int> triangulate(
  List<CadPolylineVertex> outer, [
  List<List<CadPolylineVertex>> holes = const [],
]) {
  final pts = [...outer, for (final h in holes) ...h];
  var ring = [for (var i = 0; i < outer.length; i++) i];

  // Join each hole to the outline by a doubled bridge, rightmost first.
  final starts = <(int, int)>[];
  var at = outer.length;
  for (final h in holes) {
    if (h.length > 2) starts.add((at, h.length));
    at += h.length;
  }
  int rightmost((int, int) h) {
    var best = h.$1;
    for (var i = h.$1; i < h.$1 + h.$2; i++) {
      if (pts[i].x > pts[best].x) best = i;
    }
    return best;
  }

  starts.sort((a, b) => pts[rightmost(b)].x.compareTo(pts[rightmost(a)].x));
  for (final h in starts) {
    final m = rightmost(h);
    final bridge = _bridge(pts, ring, m);
    ring = [
      ...ring.take(bridge + 1),
      for (var k = 0; k <= h.$2; k++) h.$1 + (m - h.$1 + k) % h.$2,
      ...ring.skip(bridge),
    ];
  }

  return _Ears(pts, ring).cut();
}

double _cross(CadPolylineVertex a, CadPolylineVertex b, CadPolylineVertex c) =>
    (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);

bool _same(CadPolylineVertex a, CadPolylineVertex b) =>
    a.x == b.x && a.y == b.y;

/// Position in [ring] of a vertex that sees the hole vertex [m].
int _bridge(List<CadPolylineVertex> pts, List<int> ring, int m) {
  final p = pts[m];
  // Where a ray from the hole towards +X first leaves the outline.
  var hitX = double.infinity;
  var best = 0;
  for (var i = 0; i < ring.length; i++) {
    final j = (i + 1) % ring.length;
    final a = pts[ring[i]], b = pts[ring[j]];
    // The outline is counter-clockwise, so its right-hand side goes up.
    if (a.y > p.y || b.y < p.y || a.y == b.y) continue;
    final x = a.x + (p.y - a.y) * (b.x - a.x) / (b.y - a.y);
    if (x < p.x || x >= hitX) continue;
    hitX = x;
    best = a.x > b.x ? i : j;
  }
  if (hitX == double.infinity) return best;
  // A reflex corner inside the triangle (hole, hit point, end of the edge)
  // would block the view of that end; the one nearest the ray is visible.
  final hit = CadPolylineVertex(hitX, p.y);
  final end = pts[ring[best]];
  var slope = double.infinity;
  for (var i = 0; i < ring.length; i++) {
    final q = pts[ring[i]];
    if (q.x < p.x || !_inside(p, hit, end, q)) continue;
    final n = ring.length;
    final before = pts[ring[(i + n - 1) % n]], after = pts[ring[(i + 1) % n]];
    // The doubled vertices of an earlier bridge look alike from here; only
    // the one whose corner opens towards the hole will do.
    if (!_opensTo(before, q, after, p)) continue;
    final s = q.x == p.x ? double.infinity : (q.y - p.y).abs() / (q.x - p.x);
    if (s < slope || (s == slope && q.x < pts[ring[best]].x)) {
      slope = s;
      best = i;
    }
  }
  return best;
}

/// Whether [p] is within the inside angle of the corner [a], [q], [b].
bool _opensTo(
  CadPolylineVertex a,
  CadPolylineVertex q,
  CadPolylineVertex b,
  CadPolylineVertex p,
) {
  final left = _cross(q, b, p) >= 0, right = _cross(a, q, p) >= 0;
  return _cross(a, q, b) >= 0 ? left && right : left || right;
}

/// In or on the triangle, whichever way round it goes.
bool _inside(
  CadPolylineVertex a,
  CadPolylineVertex b,
  CadPolylineVertex c,
  CadPolylineVertex p,
) {
  final u = _cross(a, b, p), v = _cross(b, c, p), w = _cross(c, a, p);
  return (u >= 0 && v >= 0 && w >= 0) || (u <= 0 && v <= 0 && w <= 0);
}

/// Cuts the corners off an outline one by one.
class _Ears {
  _Ears(this.pts, this.ring) {
    final n = ring.length;
    for (var i = 0; i < n; i++) {
      _next.add((i + 1) % n);
      _last.add((i + n - 1) % n);
    }
    var maxX = double.negativeInfinity, maxY = maxX;
    for (final i in ring) {
      final p = pts[i];
      _minX = math.min(_minX, p.x);
      _minY = math.min(_minY, p.y);
      maxX = math.max(maxX, p.x);
      maxY = math.max(maxY, p.y);
    }
    _side = math.max(1, math.sqrt(n / 2).ceil());
    final w = maxX - _minX, h = maxY - _minY;
    _perX = w > 0 ? _side / w : 0;
    _perY = h > 0 ? _side / h : 0;
    _cells = List.generate(_side * _side, (_) => []);
    for (var i = 0; i < n; i++) {
      _cellOf(i).add(i);
    }
  }

  final List<CadPolylineVertex> pts;

  /// The outline's points, by index. What follows is by place in this.
  final List<int> ring;

  final _next = <int>[], _last = <int>[];

  /// The places that are left, in squares, to find those near a corner.
  late final List<List<int>> _cells;
  late final int _side;
  var _minX = double.infinity, _minY = double.infinity;
  late final double _perX, _perY;

  CadPolylineVertex _at(int i) => pts[ring[i]];

  int _column(double x) => ((x - _minX) * _perX).floor().clamp(0, _side - 1);
  int _row(double y) => ((y - _minY) * _perY).floor().clamp(0, _side - 1);

  List<int> _cellOf(int i) =>
      _cells[_row(_at(i).y) * _side + _column(_at(i).x)];

  List<int> cut() {
    final out = <int>[];
    var left = ring.length, from = 0;
    while (left > 3) {
      final i = _ear(from, left);
      final a = _last[i], b = _next[i];
      out.addAll([ring[a], ring[i], ring[b]]);
      _next[a] = b;
      _last[b] = a;
      _cellOf(i).remove(i);
      left--;
      // Carry on past the ear just cut, which avoids fans of slivers.
      from = _next[b];
    }
    if (left == 3) {
      final a = _next[from];
      // As they come in the ring.
      final rest = [from, a, _next[a]]..sort();
      out.addAll([for (final i in rest) ring[i]]);
    }
    return out;
  }

  /// A corner that can be cut off, looking from [from].
  int _ear(int from, int left) {
    var fallback = -1;
    for (var k = 0, i = from; k < left; k++, i = _next[i]) {
      final a = _at(_last[i]), b = _at(i), c = _at(_next[i]);
      if (_cross(a, b, c) <= 0) continue;
      if (fallback < 0) fallback = i;
      if (_clear(a, b, c)) return i;
    }
    // Only a self-crossing or fully collinear remainder gets here.
    return fallback < 0 ? from : fallback;
  }

  /// Whether no other point is in or on the triangle.
  bool _clear(CadPolylineVertex a, CadPolylineVertex b, CadPolylineVertex c) {
    final x0 = _column(math.min(a.x, math.min(b.x, c.x)));
    final x1 = _column(math.max(a.x, math.max(b.x, c.x)));
    final y0 = _row(math.min(a.y, math.min(b.y, c.y)));
    final y1 = _row(math.max(a.y, math.max(b.y, c.y)));
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        for (final j in _cells[y * _side + x]) {
          final q = _at(j);
          if (_same(q, a) || _same(q, b) || _same(q, c)) continue;
          if (_inside(a, b, c, q)) return false;
        }
      }
    }
    return true;
  }
}
