import 'dart:math' as math;

import 'curve.dart';
import 'face_graph.dart';
import 'frame.dart';
import 'solid.dart';
import 'surface.dart';

/// [solid] with neighbouring faces joined where they lie in one surface, and
/// edges joined where they are one curve, both within [tolerance].
///
/// Curved faces are only joined up to half a turn, as everywhere.
Solid tidySolid(Solid solid, double tolerance) {
  SolidShell shell(SolidShell s) =>
      SolidShell(_joinEdges(_joinFaces(s.faces, tolerance), tolerance));
  return Solid([
    for (final l in solid.lumps)
      SolidLump(shell(l.outer), [for (final v in l.voids) shell(v)]),
  ]);
}

/// The stretch of a round surface that a face covers, as angles about the
/// axis and, for a torus, around the tube.
typedef _Span = ({double middle, double half});

List<SolidFace> _joinFaces(List<SolidFace> faces, double tolerance) {
  final sides = <SolidEdge, List<int>>{};
  for (final (i, f) in faces.indexed) {
    for (final u in f.uses) {
      (sides[u.edge] ??= []).add(i);
    }
  }
  final joined = [...faces];
  final members = [for (var i = 0; i < faces.length; i++) i];
  int home(int i) {
    while (members[i] != i) {
      i = members[i];
    }
    return i;
  }

  for (final s in sides.values) {
    if (s.length != 2) continue;
    final i = home(s[0]), j = home(s[1]);
    if (i == j) continue;
    if (_join(joined[i], joined[j], tolerance) case final f?) {
      joined[i] = f;
      members[j] = i;
    }
  }
  return [
    for (var i = 0; i < faces.length; i++)
      if (members[i] == i) joined[i],
  ];
}

/// [f] and [g] as one face, or null when they aren't in the same surface or
/// don't make one simple face.
SolidFace? _join(SolidFace f, SolidFace g, double tolerance) {
  final s = f.surface, t = g.surface;
  if (s.runtimeType != t.runtimeType) return null;
  final q = g.uses.first.at(0.5);
  if (s.distance(q).abs() > tolerance || !sameSurface(f, g, tolerance)) {
    return null;
  }
  // Angles on two spheres only compare about the same axis.
  if (s is SphereSurface && s.frame.z.cross(t.frame.z).length > 1e-9) {
    return null;
  }
  // These only reach as far as the side or bend they were made for.
  if (s is! PlaneSurface && s is! RevolvedSurface && !identical(s, t)) {
    return null;
  }
  // The same way out?
  if (f.normal(q).dot(g.normal(q)) < 0) return null;
  final Surface surface;
  if (s is RevolvedSurface && t is RevolvedSurface) {
    final turn = _together(_turns(f, s), _turns(g, s));
    if (turn == null) return null;
    final m = turn.middle;
    final x = s.frame.x * math.cos(m) + s.frame.y * math.sin(m);
    final frame = frameAt(s.frame.origin, s.frame.z, x);
    switch (s) {
      case CylinderSurface():
        surface = CylinderSurface(frame, s.radius);
      case ConeSurface():
        surface = ConeSurface(frame, s.radius, s.slope);
      case SphereSurface():
        surface = SphereSurface(frame, s.radius);
      case TorusSurface():
        final tube = _together(_tubes(f, s), _tubes(g, s));
        if (tube == null) return null;
        surface = TorusSurface(frame, s.radius, s.tube, tube.middle);
    }
  } else {
    surface = s;
  }
  final uses = [...f.uses, ...g.uses];
  final count = <SolidEdge, int>{};
  for (final u in uses) {
    count[u.edge] = (count[u.edge] ?? 0) + 1;
  }
  final outline = [
    for (final u in uses)
      if (count[u.edge] == 1) u,
  ];
  if (outline.isEmpty) return null;
  final parts = FaceGraph(SolidFace(surface, const [], reversed: f.reversed))
      .parts(outline, const {});
  return parts.length == 1 ? parts.single : null;
}

/// The angles about [s]'s axis that [f] covers, seen from its own middle.
_Span _turns(SolidFace f, RevolvedSurface s) {
  final own = f.surface as RevolvedSurface;
  var lo = double.infinity, hi = double.negativeInfinity;
  for (final u in f.uses) {
    for (var i = 0; i <= 8; i++) {
      final p = u.at(i / 8);
      final (r, _) = own.profile(p);
      // No angle on the axis itself.
      if (r < 1e-6 * f.bounds.diagonal) continue;
      final a = own.turn(p);
      lo = math.min(lo, a);
      hi = math.max(hi, a);
    }
  }
  final m = (lo + hi) / 2;
  final d = own.frame.x * math.cos(m) + own.frame.y * math.sin(m);
  return (middle: s.turn(s.frame.origin + d), half: (hi - lo) / 2);
}

/// The angles around the tube that [f] covers.
_Span _tubes(SolidFace f, TorusSurface s) {
  final own = f.surface as TorusSurface;
  var lo = double.infinity, hi = double.negativeInfinity;
  for (final u in f.uses) {
    for (var i = 0; i <= 8; i++) {
      final v = own.toChart(u.at(i / 8)).y / own.tube;
      lo = math.min(lo, v);
      hi = math.max(hi, v);
    }
  }
  final m = (lo + hi) / 2 + own.midTube;
  final flip = own.frame.z.dot(s.frame.z) < 0;
  return (middle: flip ? -m : m, half: (hi - lo) / 2);
}

/// Both spans as one, or null when that is over half a turn.
_Span? _together(_Span a, _Span b) {
  final d = b.middle - a.middle;
  final m = d - 2 * math.pi * (d / (2 * math.pi)).round();
  final lo = math.min(-a.half, m - b.half), hi = math.max(a.half, m + b.half);
  if (hi - lo > math.pi + 1e-6) return null;
  return (middle: a.middle + (lo + hi) / 2, half: (hi - lo) / 2);
}

List<SolidFace> _joinEdges(List<SolidFace> faces, double tolerance) {
  final ends = <SolidVertex, Set<SolidEdge>>{};
  for (final f in faces) {
    for (final u in f.uses) {
      (ends[u.edge.start] ??= {}).add(u.edge);
      (ends[u.edge.end] ??= {}).add(u.edge);
    }
  }
  // Each new edge with the ones it replaces, in order along it.
  final chain = <SolidEdge, List<SolidEdge>>{};
  for (final v in [...ends.keys]) {
    final two = ends[v]!;
    if (two.length != 2) continue;
    final e = two.first, g = two.last;
    final whole = _joinTwo(e, g, v, tolerance);
    if (whole == null) continue;
    // The second may run the other way.
    final last = e.end == v;
    var more = chain.remove(g) ?? [g];
    if (last != (g.start == v)) more = more.reversed.toList();
    final had = chain.remove(e) ?? [e];
    chain[whole] = last ? [...had, ...more] : [...more, ...had];
    ends.remove(v);
    for (final w in [whole.start, whole.end]) {
      ends[w]!
        ..remove(e)
        ..remove(g)
        ..add(whole);
    }
  }
  if (chain.isEmpty) return faces;
  final into = {
    for (final MapEntry(:key, :value) in chain.entries)
      for (final e in value) e: key,
  };
  return [
    for (final f in faces)
      if (!f.uses.any((u) => into.containsKey(u.edge)))
        f
      else
        SolidFace(f.surface, [
          for (final l in f.loops)
            [
              for (final u in l)
                if (into[u.edge] case final whole?)
                  ...() {
                    // Once for the first piece that this loop comes to.
                    final back = !_sameWay(u, whole);
                    final list = chain[whole]!;
                    return u.edge == (back ? list.last : list.first)
                        ? [EdgeUse(whole, reversed: back)]
                        : const <EdgeUse>[];
                  }()
                else
                  u,
            ],
        ], reversed: f.reversed),
  ];
}

bool _sameWay(EdgeUse u, SolidEdge whole) {
  final p = u.at(0.5), t = whole.nearest(p);
  final e = u.edge;
  final d = e.curve.derivative((e.from + e.to) / 2);
  return d.dot(whole.curve.derivative(t)) > 0 != u.reversed;
}

/// [e] and [g], which meet at [v] and nowhere else, as one edge running the
/// way [e] does. Null when they aren't on one curve.
SolidEdge? _joinTwo(SolidEdge e, SolidEdge g, SolidVertex v, double tolerance) {
  final last = e.end == v;
  final far = g.start == v ? g.end : g.start;
  final near = last ? e.start : e.end;
  // The two halves of a circle stay two.
  if (far == near) return null;
  final c = e.curve;
  if (c.runtimeType != g.curve.runtimeType) return null;
  if ((c is CrossingCurve || c is SplineCurve) && !identical(c, g.curve)) {
    return null;
  }
  for (final k in [0.0, 0.25, 0.5, 0.75, 1.0]) {
    final p = g.at(k);
    if ((c.at(c.nearest(p)) - p).length > tolerance) return null;
  }
  // They have to go on, not turn back.
  final d = c.derivative(last ? e.to : e.from);
  final h = g.curve.derivative(g.start == v ? g.from : g.to);
  if (d.dot(h) * (last ? 1 : -1) * (g.start == v ? 1 : -1) <= 0) return null;
  var t = c.nearest(far.point);
  final period = c.period;
  if (period != null) {
    final from = last ? e.to : e.from;
    t += period * ((from - t) / period).round();
    while (last && t <= e.to) {
      t += period;
    }
    while (!last && t >= e.from) {
      t -= period;
    }
    if ((last ? t - e.from : e.to - t) > period * (0.5 + 1e-7)) return null;
  }
  return last
      ? SolidEdge(c, e.from, t, e.start, far)
      : SolidEdge(c, t, e.to, far, e.end);
}
