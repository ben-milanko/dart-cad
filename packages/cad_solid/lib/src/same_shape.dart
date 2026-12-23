import 'package:cad_model/cad_model.dart';

import 'frame.dart';
import 'mesh.dart';

/// How to move [a] so that it becomes [b], or null when they aren't copies
/// of one part. Mirror images aren't, as they are different parts to make.
///
/// Only finds copies whose points come in the same order, as those that a
/// program made from one part do.
Frame3? sameShape(TriMesh a, TriMesh b, {double tolerance = 1e-4}) {
  if (a.points.isEmpty ||
      a.points.length != b.points.length ||
      a.triangles.length != b.triangles.length) {
    return null;
  }
  for (var i = 0; i < a.triangles.length; i++) {
    if (a.triangles[i] != b.triangles[i]) return null;
  }
  // Three points well apart say how it is turned.
  int farthest(double Function(CadVec3 p) far) {
    var best = 0, most = -1.0;
    for (final (i, p) in a.points.indexed) {
      final d = far(p);
      if (d > most) {
        most = d;
        best = i;
      }
    }
    return best;
  }

  final o = a.points.first;
  final i = farthest((p) => (p - o).length);
  final along = (a.points[i] - o).normalized();
  final j = farthest((p) => (p - o).cross(along).length);
  Frame3? frame(TriMesh m) {
    final x = m.points[i] - m.points.first;
    final z = x.cross(m.points[j] - m.points.first);
    if (z.length <= 1e-12 * x.length * x.length) return null;
    return frameAt(m.points.first, z, x);
  }

  final fa = frame(a), fb = frame(b);
  if (fa == null || fb == null) return null;
  final move = fb.moveFrame(fa.inverse);
  for (final (k, p) in a.points.indexed) {
    if ((move.movePoint(p) - b.points[k]).length > tolerance) return null;
  }
  return move;
}
