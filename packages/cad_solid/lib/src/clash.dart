import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';
import 'solid.dart';

/// Two parts in the same place.
class Clash {
  const Clash(this.a, this.b, this.depth, this.point, this.box);

  /// Which parts, by their number in the list they came in.
  final int a, b;

  /// How far one reaches into the other, at least.
  final double depth;

  /// Where that is.
  final CadVec3 point;

  /// A box around the places where they were found to overlap.
  final Box3 box;
}

/// Looks for parts that overlap. Parts may touch: only overlaps deeper than
/// [tolerance] count, which should be more than the meshes are off from
/// round shapes, or a bolt clashes with the hole it fits.
class ClashChecker {
  ClashChecker(this.parts, {this.tolerance = 0.1}) : assert(tolerance > 0);

  /// Meshes and where they are.
  final List<(TriMesh, Frame3)> parts;
  final double tolerance;

  late final List<Box3> _boxes = [
    for (final (mesh, place) in parts)
      mesh.points.fold(Box3(), (box, p) => box..add(place.movePoint(p))),
  ];

  /// Parts whose surface has gaps, so that there is no telling what is
  /// inside them. They are checked as well as can be.
  late final Set<int> open = {
    for (final (i, (mesh, _)) in parts.indexed)
      if (!_Shape.of(mesh).closed) i,
  };

  /// Pairs that are close enough together to need a look.
  late final List<(int, int)> candidates = () {
    final order = List.generate(parts.length, (i) => i)
      ..removeWhere((i) => _boxes[i].isEmpty)
      ..sort((a, b) => _boxes[a].lo.x.compareTo(_boxes[b].lo.x));
    final out = <(int, int)>[];
    for (var i = 0; i < order.length; i++) {
      final a = order[i];
      for (var j = i + 1; j < order.length; j++) {
        final b = order[j];
        if (_boxes[b].lo.x > _boxes[a].hi.x - tolerance) break;
        if (_boxes[a].touches(_boxes[b], -tolerance)) {
          out.add(a < b ? (a, b) : (b, a));
        }
      }
    }
    return out..sort((p, q) => p.$1 != q.$1 ? p.$1 - q.$1 : p.$2 - q.$2);
  }();

  /// Every clash. To keep a window alive on a large assembly, go through
  /// [candidates] with [check] instead.
  List<Clash> get all => [for (final (a, b) in candidates) ?check(a, b)];

  /// The overlap of two parts, or null when they have none.
  Clash? check(int a, int b) {
    final (ma, fa) = parts[a];
    final (mb, fb) = parts[b];
    final sa = _Shape.of(ma), sb = _Shape.of(mb);
    var depth = 0.0;
    var point = CadVec3.zero;
    final box = Box3();
    // Where two bodies overlap, an edge of one runs through the other.
    for (final (p, fp, q, fq) in [(sa, fa, sb, fb), (sb, fb, sa, fa)]) {
      p.edgesInside(q, fq.inverse.moveFrame(fp), tolerance, (at, d) {
        final w = fq.movePoint(at);
        box.add(w);
        if (d > depth) {
          depth = d;
          point = w;
        }
      });
    }
    return depth > 0 ? Clash(a, b, depth, point, box) : null;
  }
}

/// [mesh] with all its triangles counter-clockwise seen from outside, for
/// meshes from elsewhere that don't promise it. Voids can't be told from
/// solid lumps in those, and come out solid.
TriMesh orientMesh(TriMesh mesh) {
  if (mesh.isClosed) return mesh;
  final n = mesh.triangleCount, t = mesh.triangles;
  final sides = _sides(mesh);
  final turned = List<bool?>.filled(n, null);
  final out = [...t];
  for (var seed = 0; seed < n; seed++) {
    if (turned[seed] != null) continue;
    turned[seed] = false;
    final lump = [seed];
    for (var k = 0; k < lump.length; k++) {
      final i = lump[k];
      for (var c = i * 3; c < i * 3 + 3; c++) {
        final a = t[c], b = t[i * 3 + (c + 1) % 3];
        final pair = sides[_side(mesh, a, b)]!;
        if (pair.length != 2) continue;
        final o = pair[0] == c ? pair[1] : pair[0];
        final j = o ~/ 3;
        if (turned[j] != null) continue;
        // Neighbours run opposite ways along the side they share.
        turned[j] = t[o] == a ? !turned[i]! : turned[i]!;
        lump.add(j);
      }
    }
    final from = mesh.points[t[seed * 3]];
    var volume = 0.0;
    for (final i in lump) {
      final (a, b, c) = mesh.triangle(i);
      final v = (a - from).dot((b - from).cross(c - from));
      volume += turned[i]! ? -v : v;
    }
    for (final i in lump) {
      if (turned[i]! != volume < 0) {
        out[i * 3 + 1] = t[i * 3 + 2];
        out[i * 3 + 2] = t[i * 3 + 1];
      }
    }
  }
  return TriMesh(
    mesh.points,
    out,
    mesh.faces,
    seams: mesh.seams,
    allSeams: mesh.allSeams,
    smoothFaces: mesh.smoothFaces,
  );
}

/// The corner after [c] in its triangle.
int _next(int c) => c - c % 3 + (c + 1) % 3;

/// A number for the side between points [a] and [b], either way round.
int _side(TriMesh mesh, int a, int b) =>
    a < b ? a * mesh.points.length + b : b * mesh.points.length + a;

/// The corners of the triangles on each side of [mesh], which are where it
/// starts.
Map<int, List<int>> _sides(TriMesh mesh) {
  final t = mesh.triangles;
  final out = <int, List<int>>{};
  for (var c = 0; c < t.length; c++) {
    (out[_side(mesh, t[c], t[_next(c)])] ??= []).add(c);
  }
  return out;
}

/// A mesh set up for quick questions about where things are in it: a tree
/// of boxes around its triangles.
class _Shape {
  factory _Shape.of(TriMesh mesh) =>
      _cache[mesh] ??= _Shape._(orientMesh(mesh));

  static final _cache = Expando<_Shape>();

  _Shape._(this.mesh) {
    final n = mesh.triangleCount;
    _corners = Float64List(n * 9);
    final middles = Float64List(n * 3);
    for (var i = 0; i < n * 3; i++) {
      final p = mesh.points[mesh.triangles[i]];
      _corners[i * 3] = p.x;
      _corners[i * 3 + 1] = p.y;
      _corners[i * 3 + 2] = p.z;
      final m = i ~/ 3 * 3;
      middles[m] += p.x;
      middles[m + 1] += p.y;
      middles[m + 2] += p.z;
    }
    _order = Int32List.fromList([for (var i = 0; i < n; i++) i]);
    if (n > 0) _build(0, n, middles);

    final sides = _sides(mesh);
    closed = n > 0 && sides.values.every((s) => s.length.isEven);
    final normals = [for (var i = 0; i < n; i++) mesh.normal(i)];
    for (final on in sides.values) {
      final c = on.first;
      _edges.add((
        mesh.triangles[c],
        mesh.triangles[_next(c)],
        on.fold(CadVec3.zero, (s, c) => s + normals[c ~/ 3]).normalized() * -1,
      ));
    }
  }

  final TriMesh mesh;
  late final bool closed;

  /// The points at the ends, and the direction into the material.
  final _edges = <(int, int, CadVec3)>[];
  late final Float64List _corners;

  /// Triangles, sorted so that each node of the tree has a run of them.
  late final Int32List _order;

  /// Six numbers for each node, low corner then high.
  final _box = <double>[];

  /// For each node its first triangle, how many it has if it is a leaf or
  /// else 0, and its second child. The first child is the next node.
  final _node = <int>[];

  int _build(int from, int to, Float64List middles) {
    final id = _node.length ~/ 3;
    final lo = List.filled(3, double.infinity);
    final hi = List.filled(3, double.negativeInfinity);
    final low = List.filled(3, double.infinity);
    final high = List.filled(3, double.negativeInfinity);
    for (var i = from; i < to; i++) {
      final t = _order[i];
      for (var k = 0; k < 9; k++) {
        final v = _corners[t * 9 + k];
        lo[k % 3] = math.min(lo[k % 3], v);
        hi[k % 3] = math.max(hi[k % 3], v);
      }
      for (var k = 0; k < 3; k++) {
        low[k] = math.min(low[k], middles[t * 3 + k]);
        high[k] = math.max(high[k], middles[t * 3 + k]);
      }
    }
    _box
      ..addAll(lo)
      ..addAll(hi);
    _node.addAll([from, to - from, 0]);
    if (to - from <= 4) return id;
    var axis = 0;
    for (var k = 1; k < 3; k++) {
      if (high[k] - low[k] > high[axis] - low[axis]) axis = k;
    }
    final run = _order.sublist(from, to)
      ..sort((a, b) => middles[a * 3 + axis].compareTo(middles[b * 3 + axis]));
    _order.setAll(from, run);
    final mid = (from + to) ~/ 2;
    _build(from, mid, middles);
    final second = _build(mid, to, middles);
    _node[id * 3 + 1] = 0;
    _node[id * 3 + 2] = second;
    return id;
  }

  CadVec3 _corner(int t, int k) => CadVec3(
    _corners[t * 9 + k * 3],
    _corners[t * 9 + k * 3 + 1],
    _corners[t * 9 + k * 3 + 2],
  );

  /// Calls [each] for triangles whose box the line from [p] to [p] + [d]
  /// goes through.
  void _along(CadVec3 p, CadVec3 d, void Function(int t) each) {
    final from = [p.x, p.y, p.z], way = [d.x, d.y, d.z];
    var node = 0;
    final later = <int>[];
    while (true) {
      var t0 = 0.0, t1 = 1.0;
      for (var k = 0; k < 3; k++) {
        // A hair wider, so that nothing slips between two boxes.
        final lo = _box[node * 6 + k] - 1e-9 - from[k];
        final hi = _box[node * 6 + k + 3] + 1e-9 - from[k];
        if (way[k].abs() < 1e-300) {
          if (lo > 0 || hi < 0) t1 = -1;
          continue;
        }
        final a = lo / way[k], b = hi / way[k];
        t0 = math.max(t0, math.min(a, b));
        t1 = math.min(t1, math.max(a, b));
      }
      if (t0 <= t1) {
        final count = _node[node * 3 + 1];
        if (count == 0) {
          later.add(_node[node * 3 + 2]);
          node++;
          continue;
        }
        final first = _node[node * 3];
        for (var i = first; i < first + count; i++) {
          each(_order[i]);
        }
      }
      if (later.isEmpty) return;
      node = later.removeLast();
    }
  }

  /// Where the line from [p] to [p] + [d] goes through triangle [t], as a
  /// fraction of it, or null.
  double? _hit(CadVec3 p, CadVec3 d, int t) {
    final a = _corner(t, 0);
    final u = _corner(t, 1) - a, v = _corner(t, 2) - a;
    final h = d.cross(v), k = u.dot(h);
    if (k.abs() <= 1e-12 * u.length * v.length * d.length) return null;
    final s = p - a, x = s.dot(h) / k;
    if (x < 0 || x > 1) return null;
    final q = s.cross(u), y = d.dot(q) / k;
    if (y < 0 || x + y > 1) return null;
    final f = v.dot(q) / k;
    return f >= 0 && f <= 1 ? f : null;
  }

  bool _inBox(CadVec3 p) =>
      p.x >= _box[0] &&
      p.y >= _box[1] &&
      p.z >= _box[2] &&
      p.x <= _box[3] &&
      p.y <= _box[4] &&
      p.z <= _box[5];

  /// Askew, so that rays seldom run into edges. The majority is right even
  /// if one does.
  static final _rays = [
    const CadVec3(0.2718, 0.3141, 0.9097).normalized(),
    const CadVec3(-0.8317, 0.4142, 0.3701).normalized(),
    const CadVec3(0.5772, -0.7071, -0.4087).normalized(),
  ];

  bool _contains(CadVec3 p) {
    if (!_inBox(p)) return false;
    final far =
        2 * (_box[3] - _box[0] + _box[4] - _box[1] + _box[5] - _box[2] + 1);
    var inside = 0;
    for (final (i, r) in _rays.indexed) {
      final d = r * far;
      var hits = 0;
      _along(p, d, (t) {
        if (_hit(p, d, t) != null) hits++;
      });
      if (hits.isOdd) inside++;
      if (inside == 2 || i - inside == 1) break;
    }
    return inside == 2;
  }

  /// Distance from [p] to the surface, or [limit] if that is less.
  double _distance(CadVec3 p, [double limit = double.infinity]) {
    var best = limit * limit;
    final at = [p.x, p.y, p.z];
    double away(int node) {
      var s = 0.0;
      for (var k = 0; k < 3; k++) {
        final d = math.max(
          _box[node * 6 + k] - at[k],
          at[k] - _box[node * 6 + k + 3],
        );
        if (d > 0) s += d * d;
      }
      return s;
    }

    void visit(int node, double from) {
      if (from >= best) return;
      final count = _node[node * 3 + 1];
      if (count > 0) {
        final first = _node[node * 3];
        for (var i = first; i < first + count; i++) {
          final d = _nearest(p, _order[i]) - p;
          best = math.min(best, d.dot(d));
        }
        return;
      }
      final a = node + 1, b = _node[node * 3 + 2];
      final da = away(a), db = away(b);
      if (da < db) {
        visit(a, da);
        visit(b, db);
      } else {
        visit(b, db);
        visit(a, da);
      }
    }

    visit(0, away(0));
    return math.sqrt(best);
  }

  /// The point of triangle [t] nearest [p].
  CadVec3 _nearest(CadVec3 p, int t) {
    final a = _corner(t, 0), b = _corner(t, 1), c = _corner(t, 2);
    final n = (b - a).cross(c - a), l = n.dot(n);
    if (l > 0) {
      final q = p - n * ((p - a).dot(n) / l);
      if ((b - a).cross(q - a).dot(n) >= 0 &&
          (c - b).cross(q - b).dot(n) >= 0 &&
          (a - c).cross(q - c).dot(n) >= 0) {
        return q;
      }
    }
    var best = a, least = double.infinity;
    for (final (s, e) in [(a, b), (b, c), (c, a)]) {
      final d = e - s, m = d.dot(d);
      final f = m == 0 ? 0.0 : ((p - s).dot(d) / m).clamp(0.0, 1.0);
      final q = s + d * f, o = q - p;
      if (o.dot(o) < least) {
        least = o.dot(o);
        best = q;
      }
    }
    return best;
  }

  /// Tells [found] of points of this shape, placed by [place], that are
  /// more than [tolerance] deep in [other], in the coordinates of [other].
  void edgesInside(
    _Shape other,
    Frame3 place,
    double tolerance,
    void Function(CadVec3 at, double depth) found,
  ) {
    if (_order.isEmpty || other._order.isEmpty) return;
    final box = other._box;
    final points = [for (final p in mesh.points) place.movePoint(p)];
    // Points off the surface that are known to be inside or outside. An
    // edge that doesn't go through the surface says it for both its ends.
    final inside = List<bool?>.filled(points.length, null);
    // Whether they are on the surface or next to it, once looked at.
    final near = List<bool?>.filled(points.length, null);
    bool isNear(int i) =>
        near[i] ??= other._distance(points[i], tolerance) < tolerance;
    for (final (from, to, into) in _edges) {
      final a = points[from], b = points[to];
      if (math.max(a.x, b.x) < box[0] ||
          math.max(a.y, b.y) < box[1] ||
          math.max(a.z, b.z) < box[2] ||
          math.min(a.x, b.x) > box[3] ||
          math.min(a.y, b.y) > box[4] ||
          math.min(a.z, b.z) > box[5]) {
        continue;
      }
      final d = b - a, length = d.length;
      final stops = <double>[0, 1];
      other._along(a, d, (t) {
        if (other._hit(a, d, t) case final f?) stops.add(f);
      });
      stops.sort();
      final whole = stops.length == 2;
      for (var i = 0; i + 1 < stops.length; i++) {
        if ((stops[i + 1] - stops[i]) * length < 1e-6 * tolerance) continue;
        final m = a + d * ((stops[i] + stops[i + 1]) / 2);
        final reach = 4 * tolerance;
        final off = other._distance(m, reach);
        if (off > tolerance) {
          final known = whole
              ? (isNear(from) ? null : inside[from]) ??
                    (isNear(to) ? null : inside[to])
              : null;
          final within = known ?? other._contains(m);
          if (whole) inside[from] = inside[to] = within;
          if (within) {
            found(m, off < reach ? off : other._distance(m));
            continue;
          }
          if (off >= reach) continue;
        }
        // Faces that lie in one plane leave the edge itself on the surface
        // of the other part, so look a little inside as well.
        final p = m + place.moveVector(into) * reach;
        final depth = other._distance(p, reach);
        if (depth > tolerance && other._contains(p)) found(p, depth);
      }
    }
  }
}
