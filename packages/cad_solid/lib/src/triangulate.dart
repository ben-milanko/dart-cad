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

  final out = <int>[];
  var from = 0;
  while (ring.length > 3) {
    final i = _ear(pts, ring, from);
    final n = ring.length;
    out.addAll([ring[(i + n - 1) % n], ring[i], ring[(i + 1) % n]]);
    ring.removeAt(i);
    // Carry on past the ear just cut, which avoids fans of slivers.
    from = i + 1;
  }
  if (ring.length == 3) out.addAll(ring);
  return out;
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

/// Position in [ring] of a corner that can be cut off, looking from [from].
int _ear(List<CadPolylineVertex> pts, List<int> ring, int from) {
  final n = ring.length;
  var fallback = -1;
  for (var k = 0; k < n; k++) {
    final i = (from + k) % n;
    final a = pts[ring[(i + n - 1) % n]];
    final b = pts[ring[i]];
    final c = pts[ring[(i + 1) % n]];
    if (_cross(a, b, c) <= 0) continue;
    if (fallback < 0) fallback = i;
    var clear = true;
    for (var j = 0; j < n && clear; j++) {
      final q = pts[ring[j]];
      if (_same(q, a) || _same(q, b) || _same(q, c)) continue;
      clear = !_inside(a, b, c, q);
    }
    if (clear) return i;
  }
  // Only a self-crossing or fully collinear remainder gets here.
  return fallback < 0 ? from % n : fallback;
}
