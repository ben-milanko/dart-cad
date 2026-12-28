import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';
import 'profile.dart';
import 'triangulate.dart';

/// Material cut through by a section: an outline and the holes in it, with
/// straight sides, in the coordinates of the cutting plane.
typedef CutRegion = ({Loop outer, List<Loop> holes});

/// What is left of a closed mesh on one side of a plane.
class MeshCut {
  const MeshCut(this.mesh, this.regions);

  /// The rest of the part, closed where it was cut by faces numbered after
  /// those it had.
  final TriMesh mesh;

  /// The cut material, in the plane's own coordinates.
  final List<CutRegion> regions;
}

/// Takes away the part of [mesh] on the side of [plane] its Z axis points
/// to. A side of the part that lies in the plane isn't cut material.
MeshCut cutMesh(TriMesh mesh, Frame3 plane) {
  final (lo, hi) = mesh.bounds;
  final near = 1e-7 * (hi - lo).length;
  final points = [...mesh.points];
  final heights = [
    for (final p in points)
      switch (plane.local(p).z) {
        final z when z.abs() <= near => 0.0,
        final z => z,
      },
  ];
  // Where an edge goes through the plane, one point for the triangles on
  // both sides of it.
  final crossings = <(int, int), int>{};
  int crossing(int a, int b) => crossings[a < b ? (a, b) : (b, a)] ??= () {
    final (i, j) = a < b ? (a, b) : (b, a);
    final t = heights[i] / (heights[i] - heights[j]);
    points.add(points[i] + (points[j] - points[i]) * t);
    return points.length - 1;
  }();

  final triangles = <int>[], faces = <int>[];
  void add(int a, int b, int c, int face) {
    triangles.addAll([a, b, c]);
    faces.add(face);
  }

  for (var i = 0; i < mesh.triangleCount; i++) {
    final t = [for (var k = 0; k < 3; k++) mesh.triangles[i * 3 + k]];
    final face = mesh.faces[i];
    if (t.every((v) => heights[v] <= 0)) {
      if (t.any((v) => heights[v] < 0) || mesh.normals[i].dot(plane.z) > 0) {
        add(t[0], t[1], t[2], face);
      }
      continue;
    }
    if (t.every((v) => heights[v] >= 0)) continue;
    final kept = <int>[];
    for (var k = 0; k < 3; k++) {
      final a = t[k], b = t[(k + 1) % 3];
      if (heights[a] <= 0) kept.add(a);
      if (heights[a] * heights[b] < 0) kept.add(crossing(a, b));
    }
    for (var k = 2; k < kept.length; k++) {
      add(kept[0], kept[k - 1], kept[k], face);
    }
  }

  // The rest is open along the cut. Its edges there, turned round, go round
  // the material that is cut.
  final sides = <(int, int)>{};
  for (var i = 0; i < triangles.length; i++) {
    final a = triangles[i], b = triangles[i - i % 3 + (i + 1) % 3];
    if (!sides.remove((b, a))) sides.add((a, b));
  }
  final after = <int, List<int>>{};
  for (final (a, b) in sides) {
    (after[b] ??= []).add(a);
  }
  final loops = <List<int>>[];
  while (after.isNotEmpty) {
    final start = after.keys.first;
    final loop = [start];
    while (true) {
      final ways = after[loop.last];
      if (ways == null) break;
      final next = ways.removeLast();
      if (ways.isEmpty) after.remove(loop.last);
      if (next == start) {
        if (loop.length > 2) loops.add(loop);
        break;
      }
      loop.add(next);
    }
  }

  CadPolylineVertex flat(int i) {
    final p = plane.local(points[i]);
    return CadPolylineVertex(p.x, p.y);
  }

  final outers = <(List<int>, Loop, List<(List<int>, Loop)>)>[];
  final holes = <(List<int>, Loop)>[];
  for (final l in loops) {
    final loop = [for (final i in l) flat(i)];
    if (loopArea(loop) > 0) {
      outers.add((l, loop, []));
    } else {
      holes.add((l, loop));
    }
  }
  // The smallest outline round a hole is the one it is in.
  outers.sort((a, b) => loopArea(a.$2).compareTo(loopArea(b.$2)));
  for (final h in holes) {
    for (final o in outers) {
      if (loopContains(o.$2, h.$2.first.x, h.$2.first.y)) {
        o.$3.add(h);
        break;
      }
    }
  }
  var face = mesh.faceCount;
  for (final (names, loop, inside) in outers) {
    final all = [...names, for (final h in inside) ...h.$1];
    final t = triangulate(loop, [for (final h in inside) h.$2]);
    for (var i = 0; i < t.length; i += 3) {
      add(all[t[i]], all[t[i + 1]], all[t[i + 2]], face);
    }
    face++;
  }
  // One that lies in the plane now has a cut face beside it.
  bool kept((int, int) seam) {
    final a = heights[seam.$1], b = heights[seam.$2];
    return a <= 0 && b <= 0 && a + b < 0;
  }

  return MeshCut(
    TriMesh(
      points,
      triangles,
      faces,
      seams: {
        ...mesh.seams.where(kept),
        for (final (a, b) in mesh.seams)
          if (crossings[(a, b)] case final c?) heights[a] < 0 ? (a, c) : (b, c),
      },
      allSeams: mesh.allSeams,
      smoothFaces: mesh.smoothFaces,
    ),
    [
      for (final (_, loop, inside) in outers)
        (outer: loop, holes: [for (final h in inside) h.$2]),
    ],
  );
}
