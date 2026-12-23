import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';

/// The points of a dimension that can be attached to an object: what it
/// measures, not where its line goes, nor the datum of an ordinate.
Iterable<int> linkablePoints(CadDimension d) sync* {
  final n = d.kind.pointCount;
  if (d.points.length != n) return;
  switch (d.kind) {
    case CadDimensionKind.radius || CadDimensionKind.diameter:
      yield* const [0, 1];
    case CadDimensionKind.ordinate:
      yield 1;
    default:
      for (var i = 0; i < n - 1; i++) {
        yield i;
      }
  }
}

bool _radial(CadDimension d) =>
    d.kind == CadDimensionKind.radius || d.kind == CadDimensionKind.diameter;

/// [d] attached to those of [objects] that have a point where one of its is,
/// so that it follows them. Where several do, as at a corner, an end comes
/// before the middle of something, then one that has more of its points, then
/// the one drawn last. With [along],
/// lying anywhere on an object is enough.
CadDimension attachDimension(
  CadDimension d,
  List<CadEntity> objects, {
  bool along = false,
}) {
  final found = <Map<int, CadDimensionLink>>[];
  for (final e in objects.reversed) {
    final links = {
      for (final i in linkablePoints(d))
        i: ?CadDimensionLink.find(e, d.points[i], along: along || _radial(d)),
    };
    if (links.isNotEmpty) found.add(links);
  }
  if (found.isEmpty) return d;
  // A radius is of one curve, and each side of an angle is one line.
  int points(Map<int, CadDimensionLink> f, int i) =>
      d.kind == CadDimensionKind.angularLines
      ? (f.containsKey(i ^ 1) ? 1 : 0)
      : f.length;
  if (_radial(d)) {
    final most = found.reduce((a, b) => b.length > a.length ? b : a);
    found.removeWhere((f) => !identical(f, most));
  }
  final links = List<CadDimensionLink?>.filled(d.points.length, null);
  for (var i = 0; i < links.length; i++) {
    var most = -1;
    for (final f in found) {
      final l = f[i];
      if (l == null) continue;
      final end = l.at != CadLinkPoint.middle && l.at != CadLinkPoint.along;
      final rank = points(f, i) + (end ? d.points.length : 0);
      if (rank > most) {
        most = rank;
        links[i] = l;
      }
    }
  }
  return d.copyWith(links: links);
}

/// [d] attached to what [to] has for the objects it is attached to, and to
/// nothing where that has none.
CadDimension relinkDimension(
  CadDimension d,
  CadEntity? Function(CadEntity object) to,
) {
  if (d.links.isEmpty || d.links.length != d.points.length) return d;
  final links = <CadDimensionLink?>[];
  for (final (i, l) in d.links.indexed) {
    final e = l == null ? null : to(l.object);
    links.add(e == null ? null : _linkAt(e, l!, d.points[i]) ?? l.on(e));
  }
  return d.copyWith(links: links.any((l) => l != null) ? links : const []);
}

/// A link like [l] to the point of [e] that is at [p].
CadDimensionLink? _linkAt(CadEntity e, CadDimensionLink l, CadVec3 p) =>
    CadDimensionLink.find(e, p, along: l.at == CadLinkPoint.along);

/// What an edit does to the dimensions of [list] that are attached to
/// objects it changes, or that it moves off them: replacements by identity,
/// for dimensions as they would be after the edit. [replace], [remove] and
/// [add] are the edit's; [moved] is the transform it applies, if it is one.
///
/// The points follow the objects. A point that the edit moves by itself,
/// and one whose object is erased, is no longer attached.
Map<CadEntity, CadDimension> followObjects(
  List<CadEntity> list, {
  required Map<CadEntity, CadEntity> replace,
  required Set<CadEntity> remove,
  required List<CadEntity> add,
  CadMatrix? moved,
}) {
  final out = Map<CadEntity, CadDimension>.identity();
  // Pieces of what the edit cuts up or joins can have the point now.
  late final made = [...add, ...replace.values];
  for (final was in list) {
    if (was is! CadDimension ||
        was.links.length != was.points.length ||
        remove.contains(was)) {
      continue;
    }
    final d = replace[was] ?? was;
    if (d is! CadDimension || d.points.length != was.points.length) continue;
    bool changed(CadDimensionLink? l) =>
        l != null &&
        (replace.containsKey(l.object) || remove.contains(l.object));
    if (identical(d.points, was.points) && !was.links.any(changed)) continue;

    final links = [...was.links], points = [...d.points];
    for (final (i, l) in was.links.indexed) {
      if (l == null) continue;
      final at = l.point;
      CadDimensionLink? now;
      if (at == null) {
        now = null;
      } else if (!changed(l)) {
        now = _same(d.points[i], at) ? l : null;
      } else {
        final next = replace[l.object];
        if (next == null || add.isNotEmpty) {
          for (final e in [?next, ...made]) {
            now ??= _linkAt(e, l, at);
          }
        }
        if (next != null) {
          // Moved together. A mirrored arc has its ends the other way round,
          // and a turned circle other angles.
          if (!_same(d.points[i], at)) now ??= _linkAt(next, l, d.points[i]);
          if (moved != null && l.at != CadLinkPoint.along) {
            now ??= _linkAt(next, l, moved.map(at));
          }
          now ??= l.on(next);
        }
      }
      links[i] = now;
      points[i] = now?.point ?? points[i];
    }
    final linked = d.copyWith(
      links: links.any((l) => l != null) ? links : const [],
    );
    final still = [
      for (var i = 0; i < points.length; i++) _same(points[i], d.points[i]),
    ];
    out[d] = still.every((s) => s) ? linked : _withPoints(linked, points);
  }
  return out;
}

bool _same(CadVec3 a, CadVec3 b) =>
    (a - b).length <= CadDimensionLink.tolerance(a);

/// [d] measuring between [points], with its line and text in the same place
/// beside them.
CadDimension _withPoints(CadDimension d, List<CadVec3> points) {
  final from = d.points, to = [...points];
  final text = d.textPosition;
  final measured = linkablePoints(d).toList();
  final move = to[measured.first] - from[measured.first];
  CadDimension drawn(CadVec3? text) =>
      d.copyWith(points: to, textPosition: text).redrawn() ?? d;

  if (_radial(d)) {
    final by = d.kind == CadDimensionKind.radius
        ? to[1] - from[1]
        : (to[0] + to[1] - from[0] - from[1]) * 0.5;
    return drawn(text == null ? null : text + by);
  }
  if (measured.every((i) => _same(to[i], from[i] + move))) {
    // All of it moved. An ordinate's datum stays.
    to.last = from.last + move;
    return drawn(text == null ? null : text + move);
  }
  switch (d.kind) {
    case CadDimensionKind.linear || CadDimensionKind.aligned:
      final aligned = d.kind == CadDimensionKind.aligned;
      final fixed = ocsToWcs(
        d.normal,
        CadVec3(math.cos(d.angle), math.sin(d.angle)),
      );
      (CadVec3, CadVec3) axes(List<CadVec3> p) {
        final u = aligned ? (p[1] - p[0]).normalized() : fixed;
        return (u, d.normal.cross(u));
      }

      final (u0, v0) = axes(from);
      final (u1, v1) = axes(to);
      // A linear dimension's line stays; an aligned one's keeps its
      // distance.
      CadVec3 beside(CadVec3 p) {
        final a = (from[0] + from[1]) * 0.5, b = (to[0] + to[1]) * 0.5;
        final along = b + u1 * (p - a).dot(u0);
        return along + v1 * (aligned ? (p - a).dot(v0) : (p - along).dot(v1));
      }

      to[2] = beside(from[2]);
      return drawn(text == null ? null : beside(text));
    case CadDimensionKind.angularLines || CadDimensionKind.angularPoints:
      final a = d.corner?.vertex;
      final b = d.copyWith(points: to).corner?.vertex;
      if (a == null || b == null) return drawn(text);
      final old = [for (final p in from) wcsToOcs(d.normal, p)];
      final now = [for (final p in to) wcsToOcs(d.normal, p)];
      // Turned with its sides, on average.
      var turn = 0.0;
      for (final (i, j)
          in d.kind == CadDimensionKind.angularLines
              ? const [(0, 1), (2, 3)]
              : const [(0, 1), (0, 2)]) {
        final v = old[j] - old[i], w = now[j] - now[i];
        turn += math.atan2(v.x * w.y - v.y * w.x, v.x * w.x + v.y * w.y) / 2;
      }
      final c = math.cos(turn), s = math.sin(turn);
      CadVec3 about(CadVec3 p) {
        final q = wcsToOcs(d.normal, p);
        final v = q - CadVec3(a.x, a.y, q.z);
        return ocsToWcs(
          d.normal,
          CadVec3(b.x + v.x * c - v.y * s, b.y + v.x * s + v.y * c, q.z),
        );
      }

      to.last = about(from.last);
      return drawn(text == null ? null : about(text));
    case CadDimensionKind.radius ||
        CadDimensionKind.diameter ||
        CadDimensionKind.ordinate:
      return d; // Done above: an ordinate has one point that is measured.
  }
}
