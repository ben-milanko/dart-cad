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
    final points = <CadVec3>[];
    final triangles = <int>[], faces = <int>[];
    final seams = <(int, int)>{};
    var next = 0;
    var smooth = true, all = true;
    for (final m in parts) {
      final at = points.length;
      points.addAll(m.points);
      triangles.addAll([for (final i in m.triangles) i + at]);
      faces.addAll([for (final f in m.faces) f + next]);
      seams.addAll([for (final (a, b) in m.seams) (a + at, b + at)]);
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
  int get faceCount => faces.fold(0, (n, f) => math.max(n, f + 1));

  int get triangleCount => triangles.length ~/ 3;

  /// The corners of triangle [i].
  (CadVec3, CadVec3, CadVec3) triangle(int i) => (
    points[triangles[i * 3]],
    points[triangles[i * 3 + 1]],
    points[triangles[i * 3 + 2]],
  );

  /// Outward unit normal of triangle [i], zero when it has no area.
  CadVec3 normal(int i) {
    final (a, b, c) = triangle(i);
    return (b - a).cross(c - a).normalized();
  }

  /// The outward unit normal of every triangle. One in a flat face has the
  /// face's: its own can point anywhere when it is hardly wider than a line,
  /// as between holes in a row.
  late final List<CadVec3> normals = () {
    final (lo, hi) = bounds;
    final thin = 1e-6 * (hi - lo).length;
    final own = [for (var i = 0; i < triangleCount; i++) normal(i)];
    final flat = <int, CadVec3>{}, curved = <int>{};
    for (final (i, face) in faces.indexed) {
      final (a, b, c) = triangle(i);
      final longest = math.max(
        (b - a).length,
        math.max((c - b).length, (a - c).length),
      );
      if ((b - a).cross(c - a).length <= thin * longest) continue;
      if ((flat[face] ??= own[i]).dot(own[i]) < 1 - 1e-9) curved.add(face);
    }
    return [
      for (final (i, face) in faces.indexed)
        curved.contains(face) ? own[i] : flat[face] ?? own[i],
    ];
  }();

  /// Enclosed volume. Only meaningful when [isClosed].
  double get volume {
    var v = 0.0;
    for (var i = 0; i < triangleCount; i++) {
      final (a, b, c) = triangle(i);
      v += a.dot(b.cross(c)) / 6;
    }
    return v;
  }

  double get area {
    var s = 0.0;
    for (var i = 0; i < triangleCount; i++) {
      final (a, b, c) = triangle(i);
      s += (b - a).cross(c - a).length / 2;
    }
    return s;
  }

  /// Opposite corners of the box around the mesh; both zero when empty.
  (CadVec3, CadVec3) get bounds {
    if (points.isEmpty) return (CadVec3.zero, CadVec3.zero);
    var lo = points.first, hi = points.first;
    for (final p in points) {
      lo = CadVec3(
        math.min(lo.x, p.x),
        math.min(lo.y, p.y),
        math.min(lo.z, p.z),
      );
      hi = CadVec3(
        math.max(hi.x, p.x),
        math.max(hi.y, p.y),
        math.max(hi.z, p.z),
      );
    }
    return (lo, hi);
  }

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
    for (var i = 0; i < triangles.length; i++) {
      final a = triangles[i], b = triangles[i - i % 3 + (i + 1) % 3];
      (edges[a < b ? a * n + b : b * n + a] ??= []).add(i ~/ 3);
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
    for (var i = 0; i < triangles.length; i++) {
      final a = triangles[i], b = triangles[i - i % 3 + (i + 1) % 3];
      final key = a < b ? a * n + b : b * n + a;
      balance[key] = (balance[key] ?? 0) + (a < b ? 1 : -1);
    }
    return triangles.isNotEmpty && balance.values.every((n) => n == 0);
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
  MeshBuilder({this.weld = 1e-6});

  /// Points closer than this are one.
  final double weld;

  final _points = <CadVec3>[];
  final _triangles = <int>[];
  final _faces = <int>[];
  final _grid = <(int, int, int), List<int>>{};
  int _face = -1;

  /// Starts a new face; the triangles that follow belong to it.
  int nextFace() => ++_face;

  /// Starts on the next piece of a part that can move by itself, for those who
  /// want to know what is on which.
  void nextPlace() {}

  int point(CadVec3 p) {
    // Cells are two weld distances wide, so any match is in this cell or
    // the nearer neighbour on each axis.
    int cell(double v) => (v / (2 * weld)).floor();
    int near(double v) {
      final f = v / (2 * weld);
      return f - f.floor() < 0.5 ? -1 : 1;
    }

    final x = cell(p.x), y = cell(p.y), z = cell(p.z);
    for (final i in [x, x + near(p.x)]) {
      for (final j in [y, y + near(p.y)]) {
        for (final k in [z, z + near(p.z)]) {
          for (final q in _grid[(i, j, k)] ?? const <int>[]) {
            if ((_points[q] - p).length <= weld) return q;
          }
        }
      }
    }
    _points.add(p);
    (_grid[(x, y, z)] ??= []).add(_points.length - 1);
    return _points.length - 1;
  }

  void triangle(CadVec3 a, CadVec3 b, CadVec3 c) {
    final i = point(a), j = point(b), k = point(c);
    if (i == j || j == k || k == i) return;
    _triangles.addAll([i, j, k]);
    _faces.add(_face);
  }

  void quad(CadVec3 a, CadVec3 b, CadVec3 c, CadVec3 d) {
    triangle(a, b, c);
    triangle(a, c, d);
  }

  TriMesh build({bool smoothFaces = false}) =>
      TriMesh(_points, _triangles, _faces, smoothFaces: smoothFaces);
}
