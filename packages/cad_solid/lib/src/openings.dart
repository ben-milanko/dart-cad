import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';

/// Holes that aren't round, in the flat sides of [mesh] that face the viewer
/// of [view]: how far each reaches in the view's X and Y. Those that something
/// is in front of are there too.
List<CadBounds> openings(TriMesh mesh, Frame3 view) {
  final (lo, hi) = mesh.bounds;
  final near = 1e-6 * (hi - lo).length;
  final next = <int, Map<int, int>>{};
  final beyond = <(int, int), double>{};
  double depth(int v) => mesh.points[v].dot(view.z);
  for (final MapEntry(key: (a, b), value: list)
      in mesh.edgeTriangles().entries) {
    if (list.length != 2) continue;
    for (final (t, other) in [(list[0], list[1]), (list[1], list[0])]) {
      final face = mesh.faces[t];
      if (mesh.faces[other] == face || mesh.normals[t].dot(view.z) < 1 - 1e-9) {
        continue;
      }
      // The way round that has the side to its left.
      final v = [for (var k = 0; k < 3; k++) mesh.triangles[t * 3 + k]];
      final at = v.indexOf(a);
      final (from, to) = v[(at + 1) % 3] == b ? (a, b) : (b, a);
      (next[face] ??= {})[from] = to;
      beyond[(from, to)] = [
        for (var k = 0; k < 3; k++)
          depth(mesh.triangles[other * 3 + k]) - depth(a),
      ].reduce((x, y) => x.abs() > y.abs() ? x : y);
    }
  }
  final out = <CadBounds>[];
  for (final steps in next.values) {
    while (steps.isNotEmpty) {
      final loop = <int>[];
      var at = steps.keys.first;
      var deep = true;
      for (var to = steps.remove(at); to != null; to = steps.remove(at)) {
        loop.add(at);
        // Something standing on the side isn't a hole.
        deep = deep && beyond[(at, to)]! < near;
        at = to;
      }
      if (!deep || loop.length < 3) continue;
      final ring = [
        for (final v in loop)
          CadVec3(mesh.points[v].dot(view.x), mesh.points[v].dot(view.y)),
      ];
      final b = CadBounds();
      var area = 0.0;
      for (final (i, p) in ring.indexed) {
        b.add(p.x, p.y);
        final q = ring[(i + 1) % ring.length];
        area += p.x * q.y - q.x * p.y;
      }
      if (area >= 0) continue;
      final mid = CadVec3(b.minX + b.width / 2, b.minY + b.height / 2);
      final far = [for (final p in ring) (p - mid).length];
      final round =
          ring.length > 8 &&
          far.reduce(math.max) - far.reduce(math.min) < 1e-3 * far.first;
      if (!round) out.add(b);
    }
  }
  return out;
}
