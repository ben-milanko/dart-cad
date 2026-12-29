import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';

/// A triangle mesh. Triangles are counter-clockwise seen from outside.
class TriMesh {
  TriMesh(
    this.points,
    this.triangles,
    this.faces, {
    this.seams = const {},
    this.allSeams = false,
    this.smoothFaces = false,
  }) : _parts = null,
       _original = null;

  TriMesh._(
    this.points,
    this.triangles,
    this.faces, {
    required this.seams,
    required this.allSeams,
    required this.smoothFaces,
    this._parts,
    this._original,
  });

  /// What this was joined from, or moved from. What is known of those needn't
  /// be worked out again.
  final List<TriMesh>? _parts;
  final TriMesh? _original;

  final List<CadVec3> points;

  /// Edges, as pairs of [points] indexes with the lower first, where one
  /// face runs smoothly into the next. They are never [creases].
  final Set<(int, int)> seams;

  /// Whether [seams] are all there are, so that every other edge between two
  /// faces is one of the [creases], however little the surface turns there.
  final bool allSeams;

  /// Whether each face is smooth all over, so that none of its own edges
  /// are [creases], however much its triangles turn. They turn a lot near a
  /// cone's tip.
  final bool smoothFaces;

  /// [meshes] as one, with their faces numbered on from each other.
  factory TriMesh.joined(Iterable<TriMesh> meshes) {
    final parts = [...meshes];
    if (parts.length == 1) return parts.single;
    var ptCount = 0, triCount = 0, faceLen = 0;
    for (final m in parts) {
      ptCount += m.points.length;
      triCount += m.triangles.length;
      faceLen += m.faces.length;
    }
    final points = List<CadVec3>.filled(ptCount, CadVec3.zero);
    final triangles = List<int>.filled(triCount, 0);
    final faces = List<int>.filled(faceLen, 0);
    final seams = <(int, int)>{};
    var pOff = 0, tOff = 0, fOff = 0, next = 0;
    var smooth = true, all = true;
    for (final m in parts) {
      final at = pOff;
      final mp = m.points;
      points.setRange(pOff, pOff + mp.length, mp);
      pOff += mp.length;
      final mt = m.triangles;
      for (var i = 0; i < mt.length; i++) {
        triangles[tOff++] = mt[i] + at;
      }
      final mf = m.faces;
      for (var i = 0; i < mf.length; i++) {
        faces[fOff++] = mf[i] + next;
      }
      for (final (a, b) in m.seams) {
        seams.add((a + at, b + at));
      }
      smooth = smooth && m.smoothFaces;
      all = all && m.allSeams;
      next += m.faceCount;
    }
    return TriMesh._(
      points,
      triangles,
      faces,
      seams: seams,
      allSeams: all,
      smoothFaces: smooth,
      parts: parts,
    );
  }

  /// This moved from the world's axes to those of [to], whose own can be of
  /// any length, and left-handed for a mirror image.
  TriMesh moved(Frame3 to) {
    final flip = to.x.cross(to.y).dot(to.z) < 0;
    bool unit(CadVec3 v) => (v.length - 1).abs() < 1e-9;
    final rigid =
        unit(to.x) &&
        unit(to.y) &&
        unit(to.z) &&
        to.x.dot(to.y).abs() < 1e-9 &&
        to.y.dot(to.z).abs() < 1e-9 &&
        to.z.dot(to.x).abs() < 1e-9;
    return TriMesh._(
      [for (final p in points) to.movePoint(p)],
      flip
          ? [
              for (var i = 0; i < triangles.length; i += 3) ...[
                triangles[i],
                triangles[i + 2],
                triangles[i + 1],
              ],
            ]
          : triangles,
      faces,
      seams: seams,
      allSeams: allSeams,
      smoothFaces: smoothFaces,
      original: rigid ? this : null,
    );
  }

  /// Whether this is [o] moved without stretching it.
  bool hasShapeOf(TriMesh o) => identical(_original, o);

  /// Three indexes into [points] for each triangle.
  final List<int> triangles;

  /// The face each triangle belongs to: a flat side, or one side of a bend.
  final List<int> faces;

  /// One more than the highest number in [faces].
  late final int faceCount = () {
    var n = 0;
    for (var i = 0; i < faces.length; i++) {
      final f = faces[i] + 1;
      if (f > n) n = f;
    }
    return n;
  }();

  int get triangleCount => triangles.length ~/ 3;

  /// The corners of triangle [i].
  (CadVec3, CadVec3, CadVec3) triangle(int i) => (
    points[triangles[i * 3]],
    points[triangles[i * 3 + 1]],
    points[triangles[i * 3 + 2]],
  );

  /// Outward unit normal of triangle [i], zero when it has no area.
  CadVec3 normal(int i) {
    final base = i * 3;
    final a = points[triangles[base]];
    final b = points[triangles[base + 1]];
    final c = points[triangles[base + 2]];
    final abx = b.x - a.x, aby = b.y - a.y, abz = b.z - a.z;
    final acx = c.x - a.x, acy = c.y - a.y, acz = c.z - a.z;
    final nx = aby * acz - abz * acy;
    final ny = abz * acx - abx * acz;
    final nz = abx * acy - aby * acx;
    final len2 = nx * nx + ny * ny + nz * nz;
    if (len2 == 0) return CadVec3.zero;
    final inv = 1.0 / math.sqrt(len2);
    return CadVec3(nx * inv, ny * inv, nz * inv);
  }

  /// The outward unit normal of every triangle. One in a flat face has the
  /// face's: its own can point anywhere when it is hardly wider than a line,
  /// as between holes in a row.
  late final List<CadVec3> normals = () {
    final thin = 1e-6 * size;
    final thin2 = thin * thin;
    final count = triangleCount;
    final own = List<CadVec3>.filled(count, CadVec3.zero);
    final flat = <int, CadVec3>{}, curved = <int>{};
    final pts = points, tris = triangles, fcs = faces;
    for (var i = 0, base = 0; i < count; i++, base += 3) {
      final a = pts[tris[base]];
      final b = pts[tris[base + 1]];
      final c = pts[tris[base + 2]];
      final abx = b.x - a.x, aby = b.y - a.y, abz = b.z - a.z;
      final acx = c.x - a.x, acy = c.y - a.y, acz = c.z - a.z;
      final bcx = c.x - b.x, bcy = c.y - b.y, bcz = c.z - b.z;
      final nx = aby * acz - abz * acy;
      final ny = abz * acx - abx * acz;
      final nz = abx * acy - aby * acx;
      final cross2 = nx * nx + ny * ny + nz * nz;
      final n = cross2 == 0
          ? CadVec3.zero
          : () {
              final inv = 1.0 / math.sqrt(cross2);
              return CadVec3(nx * inv, ny * inv, nz * inv);
            }();
      own[i] = n;
      final l1 = abx * abx + aby * aby + abz * abz;
      final l2 = bcx * bcx + bcy * bcy + bcz * bcz;
      final l3 = acx * acx + acy * acy + acz * acz;
      final longest2 = l1 > l2 ? (l1 > l3 ? l1 : l3) : (l2 > l3 ? l2 : l3);
      if (cross2 <= thin2 * longest2) continue;
      final face = fcs[i];
      final ref = flat[face];
      if (ref == null) {
        flat[face] = n;
      } else if (ref.x * n.x + ref.y * n.y + ref.z * n.z < 1 - 1e-9) {
        curved.add(face);
      }
    }
    for (var i = 0; i < count; i++) {
      final face = fcs[i];
      if (!curved.contains(face)) {
        final f = flat[face];
        if (f != null) own[i] = f;
      }
    }
    return own;
  }();

  /// Enclosed volume. Only meaningful when [isClosed].
  double get volume {
    var v = 0.0;
    final pts = points, tris = triangles;
    for (var i = 0; i + 2 < tris.length; i += 3) {
      final a = pts[tris[i]], b = pts[tris[i + 1]], c = pts[tris[i + 2]];
      v +=
          (a.x * (b.y * c.z - b.z * c.y) +
              a.y * (b.z * c.x - b.x * c.z) +
              a.z * (b.x * c.y - b.y * c.x)) /
          6;
    }
    return v;
  }

  double get area {
    var s = 0.0;
    final pts = points, tris = triangles;
    for (var i = 0; i + 2 < tris.length; i += 3) {
      final a = pts[tris[i]], b = pts[tris[i + 1]], c = pts[tris[i + 2]];
      final abx = b.x - a.x, aby = b.y - a.y, abz = b.z - a.z;
      final acx = c.x - a.x, acy = c.y - a.y, acz = c.z - a.z;
      final nx = aby * acz - abz * acy;
      final ny = abz * acx - abx * acz;
      final nz = abx * acy - aby * acx;
      s += math.sqrt(nx * nx + ny * ny + nz * nz) * 0.5;
    }
    return s;
  }

  /// Opposite corners of the box around the mesh; both zero when empty.
  late final (CadVec3, CadVec3) bounds = () {
    if (points.isEmpty) return (CadVec3.zero, CadVec3.zero);
    final first = points[0];
    var minX = first.x, minY = first.y, minZ = first.z;
    var maxX = minX, maxY = minY, maxZ = minZ;
    for (var i = 1; i < points.length; i++) {
      final p = points[i];
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.z < minZ) minZ = p.z;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
      if (p.z > maxZ) maxZ = p.z;
    }
    return (CadVec3(minX, minY, minZ), CadVec3(maxX, maxY, maxZ));
  }();

  /// From corner to corner of the box around it.
  late final double size = () {
    final (lo, hi) = bounds;
    return (hi - lo).length;
  }();

  /// Every edge, as a pair of [points] indexes with the lower first, with
  /// the triangles on it.
  late final Map<(int, int), List<int>> edgeTriangles = () {
    if (_original case final o?) return o.edgeTriangles;
    // Numbers are much quicker to look up than pairs.
    final edges = <int, List<int>>{};
    final n = points.length;
    final tris = triangles;
    for (var i = 0, t = 0; i + 2 < tris.length; i += 3, t++) {
      final a = tris[i], b = tris[i + 1], c = tris[i + 2];
      (edges[a < b ? a * n + b : b * n + a] ??= []).add(t);
      (edges[b < c ? b * n + c : c * n + b] ??= []).add(t);
      (edges[c < a ? c * n + a : a * n + c] ??= []).add(t);
    }
    return {
      for (final MapEntry(:key, :value) in edges.entries)
        (key ~/ n, key % n): value,
    };
  }();

  /// What [creases] finds.
  late final Set<(int, int)> sharpEdges =
      _original?.sharpEdges ?? creases().toSet();

  /// True when the surface has no holes: along every edge as many triangles
  /// run one way as the other. A slicer needs this.
  late final bool isClosed = () {
    if (_original case final o?) return o.isClosed;
    if (_parts case final parts?) {
      return parts.isNotEmpty && parts.every((m) => m.isClosed);
    }
    final balance = <int, int>{};
    final n = points.length;
    final tris = triangles;
    void addEdge(int a, int b) {
      if (a < b) {
        final key = a * n + b;
        balance[key] = (balance[key] ?? 0) + 1;
      } else {
        final key = b * n + a;
        balance[key] = (balance[key] ?? 0) - 1;
      }
    }

    for (var i = 0; i + 2 < tris.length; i += 3) {
      final a = tris[i], b = tris[i + 1], c = tris[i + 2];
      addEdge(a, b);
      addEdge(b, c);
      addEdge(c, a);
    }
    if (tris.isEmpty) return false;
    for (final v in balance.values) {
      if (v != 0) return false;
    }
    return true;
  }();

  /// Edges worth drawing, as pairs of [points] indexes: open ones, and
  /// those where the surface turns by more than [angle] radians, or at all
  /// where that is known ([allSeams]).
  List<(int, int)> creases({double angle = math.pi / 9}) {
    final limit = math.cos(angle);
    bool sharp(int a, int b) =>
        !(smoothFaces && faces[a] == faces[b]) &&
        (allSeams && faces[a] != faces[b] ||
            normals[a].dot(normals[b]) < limit);
    return [
      for (final MapEntry(:key, :value) in edgeTriangles.entries)
        if (!seams.contains(key) &&
            (value.length != 2 || sharp(value[0], value[1])))
          key,
    ];
  }
}

/// Collects triangles, merging points that coincide.
class MeshBuilder {
  MeshBuilder({this.weld = 1e-6}) : _invCell = 0.5 / weld, _weld2 = weld * weld;

  /// Points closer than this are one.
  final double weld;
  final double _invCell;
  final double _weld2;

  final _points = <CadVec3>[];
  final _triangles = <int>[];
  final _faces = <int>[];
  final _grid = <int, List<int>>{};
  int _face = -1;

  static int _hash(int x, int y, int z) =>
      ((x * 73856093) ^ (y * 19349663) ^ (z * 83492791)) & 0x3FFFFFFF;

  /// Starts a new face; the triangles that follow belong to it.
  int nextFace() => ++_face;

  /// Starts on the next piece of a part that can move by itself, for those who
  /// want to know what is on which.
  void nextPlace() {}

  int point(CadVec3 p) {
    // Cells are two weld distances wide, so any match is in this cell or
    // the nearer neighbour on each axis.
    final fx = p.x * _invCell, fy = p.y * _invCell, fz = p.z * _invCell;
    final x0 = fx.floor(), y0 = fy.floor(), z0 = fz.floor();
    final x1 = fx - x0 < 0.5 ? x0 - 1 : x0 + 1;
    final y1 = fy - y0 < 0.5 ? y0 - 1 : y0 + 1;
    final z1 = fz - z0 < 0.5 ? z0 - 1 : z0 + 1;
    final px = p.x, py = p.y, pz = p.z, w2 = _weld2;
    for (var ix = 0; ix < 2; ix++) {
      final cx = ix == 0 ? x0 : x1;
      final hx = cx * 73856093;
      for (var iy = 0; iy < 2; iy++) {
        final cy = iy == 0 ? y0 : y1;
        final hxy = hx ^ (cy * 19349663);
        for (var iz = 0; iz < 2; iz++) {
          final cz = iz == 0 ? z0 : z1;
          final bucket = _grid[(hxy ^ (cz * 83492791)) & 0x3FFFFFFF];
          if (bucket == null) continue;
          for (var b = 0; b < bucket.length; b++) {
            final q = bucket[b];
            final o = _points[q];
            final dx = o.x - px, dy = o.y - py, dz = o.z - pz;
            if (dx * dx + dy * dy + dz * dz <= w2) return q;
          }
        }
      }
    }
    final id = _points.length;
    _points.add(p);
    (_grid[_hash(x0, y0, z0)] ??= []).add(id);
    return id;
  }

  void triangle(CadVec3 a, CadVec3 b, CadVec3 c) {
    final i = point(a), j = point(b), k = point(c);
    if (i == j || j == k || k == i) return;
    _triangles
      ..add(i)
      ..add(j)
      ..add(k);
    _faces.add(_face);
  }

  void quad(CadVec3 a, CadVec3 b, CadVec3 c, CadVec3 d) {
    triangle(a, b, c);
    triangle(a, c, d);
  }

  TriMesh build({bool smoothFaces = false}) =>
      TriMesh(_points, _triangles, _faces, smoothFaces: smoothFaces);
}
