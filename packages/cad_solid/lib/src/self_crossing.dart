import 'package:cad_model/cad_model.dart';

import 'solid.dart';

/// A point where the skin of [solid] goes through itself, or null when it
/// doesn't: where an edge goes through a face it isn't part of. Faces that
/// only touch don't count.
CadVec3? selfCrossing(Solid solid, {double? tolerance}) =>
    findCrossing(solid, tolerance: tolerance)?.at;

/// As [selfCrossing], with the edge and the face it goes through.
({CadVec3 at, SolidEdge edge, SolidFace face})? findCrossing(
  Solid solid, {
  double? tolerance,
}) {
  final near = tolerance ?? 1e-6 * solid.bounds.diagonal;
  final own = <SolidEdge, Set<SolidFace>>{};
  for (final f in solid.faces) {
    for (final u in f.uses) {
      (own[u.edge] ??= {}).add(f);
    }
  }
  for (final e in solid.edges) {
    for (final f in solid.faces) {
      if (own[e]!.contains(f) || !e.bounds.touches(f.bounds)) continue;
      double off(double t) => f.surface.distance(e.curve.at(t));
      final roots = functionRoots(off, e.from, e.to, 1e-3 * near, samples: 24);
      for (final r in roots ?? const <Root>[]) {
        final step = 1e-3 * (e.to - e.from);
        final a = off(r.at - step), b = off(r.at + step);
        // Along the surface, or stopping at it.
        if (r.touching ||
            r.at - step < e.from ||
            r.at + step > e.to ||
            a < 0 == b < 0) {
          continue;
        }
        final p = e.curve.at(r.at);
        switch (f.locate(p, near)) {
          case Containment.outside:
            continue;
          case Containment.inside:
            return (at: p, edge: e, face: f);
          case Containment.boundary:
            // Out over the edge of the face as well. The faces beside this
            // edge still go through it if they do so next to here.
            final along = e.curve.derivative(r.at).normalized();
            for (final g in own[e]!) {
              final u = g.uses.firstWhere((u) => u.edge == e);
              final way = u.reversed ? along * -1 : along;
              var q = p + g.normal(p).cross(way) * (20 * near);
              final n = f.surface.normal(q);
              q = q - along * (f.surface.distance(q) / n.dot(along));
              if (f.locate(q, near) == Containment.inside) {
                return (at: q, edge: e, face: f);
              }
            }
        }
      }
    }
  }
  return null;
}
