import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'solid.dart';
import 'surface.dart';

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
  final zero = 1e-3 * near;
  final own = Map<SolidEdge, Set<SolidFace>>.identity();
  for (final f in solid.faces) {
    for (final u in f.uses) {
      (own[u.edge] ??= Set<SolidFace>.identity()).add(f);
    }
  }
  ({CadVec3 at, SolidEdge edge, SolidFace face})? checkHit(
    SolidEdge e,
    SolidFace f,
    double t,
  ) {
    final p = e.curve.at(t);
    switch (f.locate(p, near)) {
      case Containment.outside:
        return null;
      case Containment.inside:
        return (at: p, edge: e, face: f);
      case Containment.boundary:
        // Out over the edge of the face as well. The faces beside this
        // edge still go through it if they do so next to here.
        final along = e.curve.derivative(t).normalized();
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
        return null;
    }
  }

  for (final e in solid.edges) {
    final eBounds = e.bounds;
    final eCurve = e.curve;
    final eStep = 1e-3 * (e.to - e.from);
    for (final f in solid.faces) {
      if (own[e]!.contains(f) || !eBounds.touches(f.bounds)) continue;
      final surface = f.surface;
      if (eCurve is LineCurve && surface is PlaneSurface) {
        final u = surface.distance(eCurve.at(e.from));
        final v = surface.distance(eCurve.at(e.to));
        if (u.abs() <= zero && v.abs() <= zero) continue;
        if ((u <= 0 && v <= 0) || (u >= 0 && v >= 0)) continue;
        final t = e.from + (e.to - e.from) * u / (u - v);
        if (t - eStep < e.from || t + eStep > e.to) continue;
        final hit = checkHit(e, f, t);
        if (hit != null) return hit;
        continue;
      }
      if (eCurve is LineCurve && surface is CylinderSurface) {
        final sf = surface.frame;
        final rel = eCurve.origin - sf.origin;
        final rx = rel.dot(sf.x), ry = rel.dot(sf.y);
        final dx = eCurve.direction.dot(sf.x), dy = eCurve.direction.dot(sf.y);
        final qa = dx * dx + dy * dy;
        final r = surface.radius;
        final band = 1e-6 * (r + e.to - e.from) + 10 * zero;
        if (qa <= 1e-18) {
          // Parallel to cylinder axis: constant distance, never strictly crosses.
          continue;
        }
        final qb = rx * dx + ry * dy;
        final r2 = rx * rx + ry * ry;
        final rMin2 = r2 - qb * qb / qa;
        final rMin = rMin2 <= 0 ? 0.0 : math.sqrt(rMin2);
        if (rMin > r + band) continue;
        if (rMin < r - band) {
          final disc = qb * qb - qa * (r2 - r * r);
          if (disc > 0) {
            final sq = math.sqrt(disc);
            final t1 = (-qb - sq) / qa, t2 = (-qb + sq) / qa;
            if (t1 - eStep >= e.from && t1 + eStep <= e.to) {
              final hit = checkHit(e, f, t1);
              if (hit != null) return hit;
            }
            if (t2 - eStep >= e.from && t2 + eStep <= e.to) {
              final hit = checkHit(e, f, t2);
              if (hit != null) return hit;
            }
          }
          continue;
        }
      }
      if (eCurve is EllipseCurve && surface is PlaneSurface) {
        final n = surface.frame.z;
        final c0 = surface.distance(eCurve.center);
        final ca = eCurve.a * eCurve.x.dot(n);
        final cb = eCurve.b * eCurve.y.dot(n);
        final amp = math.sqrt(ca * ca + cb * cb);
        final band = 1e-6 * (amp + c0.abs()) + 10 * zero;
        if (amp <= zero || c0.abs() > amp + band) continue;
        if (c0.abs() < amp - band) {
          final phi = math.atan2(cb, ca);
          final delta = math.acos((-c0 / amp).clamp(-1.0, 1.0));
          for (var sign = -1; sign <= 1; sign += 2) {
            var t = phi + sign * delta;
            t += 2 * math.pi * ((e.from - t) / (2 * math.pi)).ceil();
            while (t <= e.to) {
              if (t - eStep >= e.from && t + eStep <= e.to) {
                final hit = checkHit(e, f, t);
                if (hit != null) return hit;
              }
              t += 2 * math.pi;
            }
          }
          continue;
        }
      }
      double off(double t) => surface.distance(eCurve.at(t));
      final roots = functionRoots(off, e.from, e.to, zero, samples: 24);
      for (final r in roots ?? const <Root>[]) {
        final a = off(r.at - eStep), b = off(r.at + eStep);
        // Along the surface, or stopping at it.
        if (r.touching ||
            r.at - eStep < e.from ||
            r.at + eStep > e.to ||
            a < 0 == b < 0) {
          continue;
        }
        final hit = checkHit(e, f, r.at);
        if (hit != null) return hit;
      }
    }
  }
  return null;
}
