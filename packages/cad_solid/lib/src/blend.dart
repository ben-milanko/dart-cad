import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'blend_section.dart';
import 'boolean.dart';
import 'curve.dart';
import 'frame.dart';
import 'solid.dart';
import 'solid_build.dart';
import 'surface.dart';

/// [solid] with [edges] rounded to [radius].
///
/// Outer edges lose material and inner ones gain it. Edges that carry on
/// smoothly from the given ones are rounded with them, also around an inner
/// corner that is itself rounded in the same go. Where all the edges at a
/// corner are rounded, the corner becomes part of a sphere.
///
/// Handles straight edges between planes and cylinders, and circular edges
/// between surfaces around the same axis. Throws a [SolidException] for
/// other edges and when the radius doesn't fit.
Solid filletEdges(Solid solid, Iterable<SolidEdge> edges, double radius) {
  _positive(radius, 'radius');
  return _blend(solid, edges, _Shape.round(radius));
}

/// [solid] with [edges] cut off flat, [distance] back along both faces.
///
/// With [other], one side is cut back that much instead. With [angle], in
/// radians, it is cut back as far as a cut at that angle to the first face
/// goes. [along] then has the face next to each edge that [distance] is
/// measured along; edges that carry on smoothly from one follow it.
/// Distances are straight, also along curved faces, and so is the line that
/// the angle is measured from.
///
/// Handles the same edges as [filletEdges] and throws likewise. Corners
/// where chamfers meet are left sharp.
Solid chamferEdges(
  Solid solid,
  Iterable<SolidEdge> edges,
  double distance, {
  double? other,
  double? angle,
  Map<SolidEdge, SolidFace> along = const {},
}) {
  _positive(distance, 'distance');
  if (other != null) _positive(other, 'distance');
  if (angle != null && !(angle > 0 && angle < math.pi)) {
    throw const SolidException('The angle must be between 0 and 180 degrees.');
  }
  return _blend(
    solid,
    edges,
    _Shape.flat(distance, other ?? distance, angle),
    along,
  );
}

void _positive(double v, String name) {
  if (!(v > 0) || !v.isFinite) {
    throw SolidException('The $name must be above zero.');
  }
}

class _Shape {
  _Shape.round(double this.radius) : first = 0, second = 0, angle = null;
  _Shape.flat(this.first, this.second, this.angle) : radius = null;

  final double? radius;
  final double first, second;

  /// Between the first face and the cut, in place of [second].
  final double? angle;

  /// Whether it matters which face comes first.
  bool get isUneven => angle != null || first != second;
}

Solid _blend(
  Solid solid,
  Iterable<SolidEdge> edges,
  _Shape shape, [
  Map<SolidEdge, SolidFace> along = const {},
]) {
  var wanted = edges.toSet();
  if (wanted.any((e) => !solid.edges.contains(e))) {
    throw const SolidException('An edge is not part of the solid.');
  }
  while (wanted.isNotEmpty) {
    final stage = _Stage(solid, wanted, shape, along);
    final next = stage.run();
    if (stage.later.isEmpty) return next;
    (wanted, along) = stage.refind(next);
    solid = next;
  }
  return solid;
}

const _tooLarge = SolidException(
  'That is too large for the faces next to the edge, or runs into another '
  'part of the solid.',
);

const _noRoom = SolidException(
  'A corner is too uneven, or its edges too short, for a ball of that radius.',
);

/// One round of blends that don't depend on each other's results.
class _Stage {
  _Stage(
    this.solid,
    Set<SolidEdge> wanted,
    this.shape,
    Map<SolidEdge, SolidFace> along,
  ) : tolerance = math.max(
        1e-7 * solid.bounds.diagonal,
        1e-12 * math.max(solid.bounds.lo.length, solid.bounds.hi.length),
      ) {
    for (final f in solid.faces) {
      for (final u in f.uses) {
        (_beside[u.edge] ??= []).add((f, u));
      }
    }
    for (final e in solid.edges) {
      (_at[e.start] ??= []).add(e);
      (_at[e.end] ??= []).add(e);
    }
    // Take in whatever carries on smoothly, and leave out the edges within
    // round faces.
    final all = {
      for (final e in wanted)
        if (_turn(e, e.start) != 0) e,
    };
    if (all.isEmpty) {
      throw const SolidException('The faces at an edge are smooth already.');
    }
    if (shape.isUneven) {
      for (final e in all) {
        _base[e] = _beside[e]!
            .map((s) => s.$1)
            .firstWhere(
              (f) => _continues(along[e], f, e),
              orElse: () => throw const SolidException(
                'Each edge needs a face next to it to measure the first '
                'distance along.',
              ),
            );
      }
    }
    final queue = [...all];
    while (queue.isNotEmpty) {
      final e = queue.removeLast();
      for (final v in [e.start, e.end]) {
        final g = _onwards(e, v);
        if (g == null || !all.add(g)) continue;
        if (_base[e] case final base?) {
          final n = base.normal(v.point);
          double off(SolidFace f) => (f.normal(v.point) - n).length;
          final [(f, _), (h, _)] = _beside[g]!;
          _base[g] = off(f) <= off(h) ? f : h;
        }
        queue.add(g);
      }
    }
    // At a corner with inner and outer edges, the odd one out goes first:
    // the others then run on around what it becomes.
    final odd = <SolidEdge>{}, rest = <SolidEdge>{};
    for (final MapEntry(key: v, value: list) in _at.entries) {
      final sharp = [
        for (final e in list)
          if (_turn(e, v) != 0) e,
      ];
      final outer = sharp.where((e) => _turn(e, v) > 0).toSet();
      final inner = sharp.toSet().difference(outer);
      final a = outer.intersection(all), b = inner.intersection(all);
      if (a.isEmpty || b.isEmpty) continue;
      if (outer.length == inner.length) throw _crowded;
      odd.addAll(outer.length < inner.length ? a : b);
      rest.addAll(outer.length < inner.length ? b : a);
    }
    // Edges that don't take part wait as well, as they may meet some that
    // do.
    now = rest.isEmpty ? all : odd.difference(rest);
    later = all.difference(now);
    if (now.isEmpty) throw _crowded;
  }

  static const _crowded = SolidException(
    'Inner and outer edges meet at a corner in a way that is not handled. '
    'Try some of the edges on their own.',
  );

  final Solid solid;
  final _Shape shape;
  final double tolerance;

  late final Set<SolidEdge> now, later;

  final _beside = <SolidEdge, List<(SolidFace, EdgeUse)>>{};
  final _at = <SolidVertex, List<SolidEdge>>{};
  final _parts = <SolidEdge, _Part>{};

  /// The faces to measure the first distance along, where that matters.
  final _base = <SolidEdge, SolidFace>{};

  /// Whether [f], next to [e], is [base] or what is left of it.
  bool _continues(SolidFace? base, SolidFace f, SolidEdge e) =>
      base != null &&
      (identical(f, base) ||
          [0.0, 0.3, 0.5, 0.7, 1.0].every((k) {
            final p = e.at(k);
            return base.surface.distance(p).abs() <= tolerance &&
                (base.normal(p) - f.normal(p)).length < 1e-6;
          }));

  /// 1 for an outer edge at its end [v], -1 for an inner one, and 0 where
  /// its faces run on smoothly.
  int _turn(SolidEdge e, SolidVertex v) {
    // Just off the corner, as the tip of a cone has no normal.
    final t = e.from + (e.to - e.from) * (e.start == v ? 1e-3 : 1 - 1e-3);
    final p = e.curve.at(t), along = e.curve.derivative(t).normalized();
    final [(f, _), (g, u)] = _beside[e]!;
    final n = f.normal(p), m = g.normal(p);
    final into = m.cross(u.reversed ? along * -1 : along);
    final s = into.dot(n);
    if (s.abs() < 1e-5 && n.dot(m) > 0) return 0;
    return s < 0 ? 1 : -1;
  }

  /// Unit vector along [e] away from its end [v].
  CadVec3 _away(SolidEdge e, SolidVertex v) => e.start == v
      ? e.curve.derivative(e.from).normalized()
      : e.curve.derivative(e.to).normalized() * -1;

  /// The edge that carries on smoothly from [e] at [v], if any.
  SolidEdge? _onwards(SolidEdge e, SolidVertex v) {
    final d = _away(e, v);
    for (final g in _at[v]!) {
      if (g == e || (_away(g, v) + d).length > 1e-5) continue;
      final turn = _turn(g, v);
      if (turn == 0 || turn != _turn(e, v)) continue;
      final a = [for (final (f, _) in _beside[e]!) f.normal(v.point)];
      final b = [for (final (f, _) in _beside[g]!) f.normal(v.point)];
      bool same(CadVec3 p, CadVec3 q) => (p - q).length < 1e-5;
      if (same(a[0], b[0]) && same(a[1], b[1]) ||
          same(a[0], b[1]) && same(a[1], b[0])) {
        return g;
      }
    }
    return null;
  }

  Solid run() {
    for (final e in now) {
      _parts[e] = _Part(e, _section(e));
    }
    final patches = <(Solid, SolidVertex, bool)>[];
    for (final v in _at.keys) {
      final here = _at[v]!.where(now.contains).toList();
      if (here.isEmpty) continue;
      if (shape.radius != null) {
        final sharp = _at[v]!.where((e) => _turn(e, v) != 0).toList();
        if (sharp.length > 2 && sharp.every(now.contains)) {
          final ball = _corner(v, sharp);
          patches.add((ball, v, _parts[sharp.first]!.outer));
        }
      }
    }
    final tools = <(Solid, Set<SolidVertex>, bool)>[
      for (final (s, v, outer) in patches) (s, {v}, outer),
    ];
    final done = <SolidEdge>{};
    final contacts = <SolidEdge>[];
    for (final e in now) {
      if (done.contains(e)) continue;
      final part = _parts[e]!;
      final ring = _ring(e);
      if (ring != null) {
        done.addAll(ring);
        final body = part.whole();
        contacts.addAll(_contacts(part, body));
        tools.add((body, {e.start, e.end}, part.outer));
        continue;
      }
      if (part.to - part.from <= 1e-9 * (part.edge.to - part.edge.from)) {
        throw _tooLarge;
      }
      final body = _ended(part);
      contacts.addAll(_contacts(part, body));
      tools.add((body, {e.start, e.end}, part.outer));
    }
    for (final v in _at.keys) {
      if (_mitre(v) case final s?) {
        tools.add((s, {v}, _parts[_at[v]!.firstWhere(now.contains)]!.outer));
      }
    }
    _checkApart(tools);
    var result = solid;
    for (final outer in [true, false]) {
      final mine = [
        for (final (s, _, o) in tools)
          if (o == outer) s,
      ];
      if (mine.isEmpty) continue;
      final tool = mine.reduce(uniteSolids);
      result = outer ? subtractSolids(result, tool) : uniteSolids(result, tool);
    }
    // Blends that have eaten each other's faces leave a sharp ridge.
    for (final e in contacts) {
      final left = [for (var i = 0; i <= 20; i++) 0.02 + 0.048 * i].any(
        (k) =>
            result.locate(e.at(k), tolerance: 2 * tolerance) ==
            Containment.boundary,
      );
      if (!left) throw _tooLarge;
    }
    return result;
  }

  /// The other half of the circle [e] is half of, if both are alike.
  Set<SolidEdge>? _ring(SolidEdge e) {
    if (_onwards(e, e.start) case final g? when g == _onwards(e, e.end)) {
      final c = e.curve, d = g.curve;
      if (c is EllipseCurve &&
          d is EllipseCurve &&
          c.isCircle &&
          d.isCircle &&
          (c.center - d.center).length <= tolerance &&
          (c.a - d.a).abs() <= tolerance &&
          _parts[e]!.section.matches(_parts[g]!.section, tolerance)) {
        return {e, g};
      }
    }
    return null;
  }

  BlendSection _section(SolidEdge e) {
    var [a, b] = _beside[e]!;
    if (_base[e] case final base? when !identical(base, a.$1)) {
      (a, b) = (b, a);
    }
    return BlendSection.of(
      e,
      a,
      b,
      radius: shape.radius,
      first: shape.first,
      second: shape.second,
      angle: shape.angle,
      tolerance: tolerance,
    );
  }

  /// Faces at [v] on other surfaces than those of [e].
  List<SolidFace> _across(SolidEdge e, SolidVertex v) {
    final own = [for (final (f, _) in _beside[e]!) f];
    bool alike(SolidFace f, SolidFace g) =>
        identical(f, g) ||
        f.surface.runtimeType == g.surface.runtimeType &&
            f.uses.every(
              (u) => [
                0.0,
                0.3,
                0.6,
              ].every((k) => g.surface.distance(u.at(k)).abs() <= tolerance),
            );
    final out = <SolidFace>[];
    for (final g in _at[v]!) {
      for (final (f, _) in _beside[g]!) {
        if (![...own, ...out].any((o) => alike(f, o))) out.add(f);
      }
    }
    return out;
  }

  /// The body to add or remove along [part], ended properly at both corners.
  Solid _ended(_Part part) {
    final e = part.edge;
    var from = part.from, to = part.to;
    final straight = part.spine is StraightSpine;
    final cuts = <(SolidFace, SolidVertex)>[];
    // Pieces that are cut on their own, as a curved edge can come back to
    // the face it ends at.
    final tips = <Solid>[];
    for (final v in [e.start, e.end]) {
      final first = v == e.start;
      if (part.rounded.contains(v) || _onwards(e, v) != null) continue;
      final across = _across(e, v);
      final turn = _turn(e, v);
      if (across.isEmpty ||
          across.length > 1 && _at[v]!.any((g) => _turn(g, v) == -turn)) {
        throw const SolidException(
          'An edge ends at a corner that is not handled.',
        );
      }
      final d = _away(e, v);
      final at = first ? from : to;
      final out = first ? -1.0 : 1.0;
      final size = part.section.size;
      final mine = <SolidFace>[];
      var end = at, back = at;
      for (final f in across) {
        final lean = f.surface.normal(v.point).dot(d);
        if (lean.abs() < 1e-3) {
          throw const SolidException(
            'An edge runs into another face too gently to end there.',
          );
        }
        // How far the section at t is beyond the face, at each corner.
        List<double> beyond(double t) => [
          for (final q in part.section.corners)
            -f.surface.distance(part.spine.place(t, q)) * lean.sign,
        ];
        if (beyond(at).every((b) => b.abs() <= tolerance / 10)) continue;
        double search(double way, bool Function(double) done) {
          var step = part.spine.stride(size);
          for (var i = 0; i < 9; i++, step *= 1.5) {
            final t = at + way * step;
            if (beyond(t).every(done)) return t;
          }
          throw _tooLarge;
        }

        final far = search(out, (b) => b > size * 0.1);
        end = first ? math.min(end, far) : math.max(end, far);
        if (!straight || f.surface is! PlaneSurface) {
          final near = search(-out, (b) => b < -size * 0.1);
          back = first ? math.max(back, near) : math.min(back, near);
        }
        mine.add(f);
      }
      if (back == at) {
        cuts.addAll([for (final f in mine) (f, v)]);
        if (first) {
          from = end;
        } else {
          to = end;
        }
        continue;
      }
      var tip = first ? part.body(end, back) : part.body(back, end);
      for (final f in mine) {
        tip = _keepSide(tip, f.surface, v.point, d);
      }
      tips.add(tip);
      if (first) {
        from = back;
      } else {
        to = back;
      }
    }
    if (from >= to) throw _tooLarge;
    var body = part.body(from, to);
    for (final (f, v) in cuts) {
      body = _keepSide(body, f.surface, v.point, _away(e, v));
    }
    return tips.fold(body, uniteSolids);
  }

  /// The part of [body] on the side of [s] that [d] points to from [p].
  Solid _keepSide(Solid body, Surface s, CadVec3 p, CadVec3 d) {
    final reach = 2 * body.bounds.diagonal + (body.bounds.center - p).length;
    final up = s.normal(p).dot(d) > 0;
    switch (s) {
      case PlaneSurface():
        final z = up ? s.frame.z : s.frame.z * -1;
        final f = frameAt(p, z, s.frame.x);
        return intersectSolids(
          body,
          boxSolid(
            2 * reach,
            2 * reach,
            reach,
            frame: Frame3(f.at(-reach, -reach), f.x, f.y, f.z),
          ),
        );
      case CylinderSurface():
        final h = s.profile(p).$2;
        final post = cylinderSolid(
          s.radius,
          2 * reach,
          frame: Frame3(
            s.frame.at(0, 0, h - reach),
            s.frame.x,
            s.frame.y,
            s.frame.z,
          ),
        );
        return up ? subtractSolids(body, post) : intersectSolids(body, post);
      case SphereSurface():
        final ball = sphereSolid(s.radius, frame: s.frame);
        return up ? subtractSolids(body, ball) : intersectSolids(body, ball);
      case ConeSurface():
        final h = reach + (p - s.tip).length, k = math.tan(s.slope).abs();
        final cone = coneSolid(
          0,
          h,
          topRadius: h * k,
          frame: s.slope > 0
              ? Frame3(s.tip, s.frame.x, s.frame.y, s.frame.z)
              : Frame3(s.tip, s.frame.x, s.frame.y * -1, s.frame.z * -1),
        );
        return up ? subtractSolids(body, cone) : intersectSolids(body, cone);
      case TorusSurface():
        final ring = torusSolid(s.radius, s.tube, frame: s.frame);
        return up ? subtractSolids(body, ring) : intersectSolids(body, ring);
      case LoftSurface():
        throw const SolidException(
          'An inner edge that ends at a twisted side of a loft cannot be blended.',
        );
      case ExtrudedSurface() || TurnedSurface() || SplineSurface():
        throw const SolidException(
          'An inner edge that ends at a side along a free curve cannot be '
          'blended.',
        );
      case BendEndSurface():
        throw const SolidException(
          'An inner edge that ends at the end of a bend cannot be blended.',
        );
    }
  }

  /// What two blends share beyond the corner [v], where a third edge that
  /// bends the other way keeps them from meeting.
  Solid? _mitre(SolidVertex v) {
    final here = _at[v]!.where(now.contains).toList();
    if (here.length != 2 || _onwards(here[0], v) != null) return null;
    final turn = _turn(here[0], v);
    if (!_at[v]!.any((e) => _turn(e, v) == -turn)) return null;
    final [a, b] = [for (final e in here) _parts[e]!];
    final sin = _away(a.edge, v).cross(_away(b.edge, v)).length;
    final size = 3 * math.max(a.section.size, b.section.size) / sin;
    Solid beyond(_Part p) {
      final s = p.spine.stride(size), e = p.edge;
      return v == e.start
          ? p.body(e.from - s, e.from + s / 10)
          : p.body(e.to - s / 10, e.to + s);
    }

    return intersectSolids(beyond(a), beyond(b));
  }

  /// The corner at [v] between a ball that touches all its faces and those
  /// faces, up to where the blends along [edges] begin.
  Solid _corner(SolidVertex v, List<SolidEdge> edges) {
    const unlike = SolidException(
      'No ball of that radius touches all the faces at a corner.',
    );
    final r = shape.radius!;
    final first = _parts[edges.first]!;
    final f = _across(first.edge, v).firstOrNull;
    if (f == null) throw unlike;
    final side = first.outer ? -r : r;
    final centre = first.section.centre!;
    double off(double t) =>
        f.surface.distance(first.spine.place(t, centre)) *
            (f.reversed ? -1 : 1) -
        side;
    final roots =
        functionRoots(off, first.edge.from, first.edge.to, tolerance / 100) ??
        const [];
    if (roots.isEmpty) throw _tooLarge;
    final t = v == first.edge.start ? roots.first.at : roots.last.at;
    final c = first.spine.place(t, centre);

    // The faces of the patch, from shared corners and edges.
    final corners = <SolidVertex>[SolidVertex(v.point)];
    SolidVertex corner(CadVec3 p) {
      for (final q in corners) {
        if ((q.point - p).length <= tolerance) return q;
      }
      corners.add(SolidVertex(p));
      return corners.last;
    }

    final faces = <SolidFace>[];
    final arcs = <SolidEdge>[];
    final skins = <(SolidFace, List<SolidEdge>)>[];
    for (final e in edges) {
      final part = _parts[e]!;
      final s = part.spine.parameter(c, e);
      if ((part.spine.place(s, part.section.centre!) - c).length > tolerance) {
        throw unlike;
      }
      if (s <= e.from || s >= e.to) throw _noRoom;
      part.round(v, s);
      final foot = corner(e.curve.at(s));
      final a = corner(part.spine.place(s, part.section.a));
      final b = corner(part.spine.place(s, part.section.b));
      final rib = v == e.start
          ? SolidEdge(e.curve, e.from, s, corners.first, foot)
          : SolidEdge(e.curve, s, e.to, foot, corners.first);
      final (ea, eb) = part.sides(s, foot, a, b);
      final arc = _arc(c, a, b);
      arcs.add(arc);
      final d = _away(e, v);
      final n = (v == e.start ? 1.0 : -1.0);
      final along = e.curve.derivative(s).normalized() * n;
      assert(along.dot(d) > 0);
      faces.add(
        _faceOf(PlaneSurface(frameAt(c, along, foot.point - c)), false, [
          ea,
          arc,
          eb,
        ]),
      );
      for (final (skin, edge) in [
        (part.section.first, ea),
        (part.section.second, eb),
      ]) {
        final same = skins.where((s) => identical(s.$1, skin)).firstOrNull;
        if (same == null) {
          skins.add((skin, [rib, edge]));
        } else {
          same.$2.addAll([rib, edge]);
        }
      }
    }
    if (skins.any((s) => s.$2.length != 4)) throw unlike;
    for (final (skin, uses) in skins) {
      faces.add(
        _faceOf(
          _turnedTo(skin.surface, uses.map((e) => e.middle)),
          skin.reversed == first.outer,
          uses,
        ),
      );
    }
    final ball = SphereSurface(frameAt(c, CadVec3.unitZ), r);
    faces.add(_faceOf(_turnedTo(ball, arcs.map((e) => e.middle)), true, arcs));
    final patch = Solid([SolidLump(SolidShell(faces))]);
    if (patch.problems(tolerance: 5 * tolerance).isNotEmpty) throw unlike;
    return patch;
  }

  /// The lines where the blend meets its faces. Throws when these are not
  /// really on them, all along [body].
  List<SolidEdge> _contacts(_Part part, Solid body) {
    final out = <SolidEdge>[];
    for (final e in body.edges) {
      for (final q in [part.section.a, part.section.b]) {
        double off(CadVec3 p) =>
            (part.spine.place(part.spine.parameter(p, e), q) - p).length;
        if ([0.1, 0.5].any((k) => off(e.at(k)) > tolerance)) continue;
        for (final k in [0.02, 0.25, 0.5, 0.75, 0.98]) {
          if (solid.locate(e.at(k), tolerance: 2 * tolerance) !=
              Containment.boundary) {
            throw _tooLarge;
          }
        }
        out.add(e);
      }
    }
    return out;
  }

  /// Checks that no two bodies overlap unless they share a corner, or there
  /// is just a short edge between them.
  void _checkApart(List<(Solid, Set<SolidVertex>, bool)> tools) {
    bool meet(Set<SolidVertex> u, Set<SolidVertex> v) => u.any(v.contains);
    for (var i = 0; i < tools.length; i++) {
      for (var j = i + 1; j < tools.length; j++) {
        final (a, u, _) = tools[i];
        final (b, v, _) = tools[j];
        if (meet(u, v) || !a.bounds.touches(b.bounds, -tolerance)) continue;
        if (tools.any((t) => meet(t.$2, u) && meet(t.$2, v))) continue;
        if (!intersectSolids(a, b).isEmpty) throw _tooLarge;
      }
    }
  }

  /// The edges still to do, in [next], and the faces they are measured along.
  (Set<SolidEdge>, Map<SolidEdge, SolidFace>) refind(Solid next) {
    final out = <SolidEdge>{};
    final along = <SolidEdge, SolidFace>{};
    for (final e in later) {
      final found = [
        for (final g in next.edges)
          if ([
            0.0,
            0.3,
            0.5,
            0.7,
            1.0,
          ].every((k) => e.distance(g.at(k)) <= 3 * tolerance))
            g,
      ];
      if (found.isEmpty) throw _tooLarge;
      out.addAll(found);
      if (_base[e] case final base?) {
        for (final g in found) {
          along[g] = base;
        }
      }
    }
    if (shape.radius == null) {
      // A chamfer leaves a short edge between two that met.
      final ends = {
        for (final e in out) ...[e.start, e.end],
      };
      final met = [
        for (final e in later)
          for (final v in [e.start, e.end])
            if (later.any((g) => g != e && (g.start == v || g.end == v))) v,
      ];
      final reach = _parts.values.map((p) => p.section.size).reduce(math.max);
      for (final g in next.edges) {
        if (out.contains(g) || !ends.contains(g.start)) continue;
        if (!ends.contains(g.end)) continue;
        final near = met.any((v) => (g.middle - v.point).length <= 2 * reach);
        if (!near) continue;
        out.add(g);
        for (final base in _base.values.toSet()) {
          if (next.faces.any(
            (f) => f.uses.any((u) => u.edge == g) && _continues(base, f, g),
          )) {
            along[g] = base;
          }
        }
      }
    }
    return (out, along);
  }
}

/// An edge being blended.
class _Part {
  _Part(this.edge, this.section) : from = edge.from, to = edge.to;

  final SolidEdge edge;
  final BlendSection section;

  Spine get spine => section.spine;
  bool get outer => section.outer;

  /// The stretch between rounded corners.
  double from, to;
  final rounded = <SolidVertex>{};

  void round(SolidVertex v, double t) {
    rounded.add(v);
    if (v == edge.start) {
      from = t;
    } else {
      to = t;
    }
  }

  Solid body(double from, double to) => spine.sweep(section.outline, from, to);

  Solid whole() => spine.sweep(section.outline, 0, 2 * math.pi);

  /// The outline's sides at [t], from [foot] to [a] and to [b].
  (SolidEdge, SolidEdge) sides(
    double t,
    SolidVertex foot,
    SolidVertex a,
    SolidVertex b,
  ) {
    SolidEdge side(CadVec3? centre, SolidVertex end) => centre == null
        ? SolidEdge.line(foot, end)
        : _arc(spine.place(t, centre), foot, end);
    return (side(section.centreA, a), side(section.centreB, b));
  }
}

/// The shorter arc about [c] from one corner to another.
SolidEdge _arc(CadVec3 c, SolidVertex from, SolidVertex to) {
  final u = from.point - c, x = u.normalized();
  final w = to.point - c;
  final y = (w - x * w.dot(x)).normalized();
  return SolidEdge(
    EllipseCurve.circle(c, x, y, u.length),
    0,
    math.atan2(w.dot(y), w.dot(x)),
    from,
    to,
  );
}

/// The face on [surface] within [edges], which make one closed chain.
SolidFace _faceOf(Surface surface, bool reversed, List<SolidEdge> edges) {
  final left = edges.skip(1).toList();
  final loop = [EdgeUse(edges.first)];
  while (left.isNotEmpty) {
    final v = loop.last.end;
    final i = left.indexWhere((e) => e.start == v || e.end == v);
    if (i < 0) throw _tooLarge;
    final e = left.removeAt(i);
    loop.add(EdgeUse(e, reversed: e.start != v));
  }
  SolidFace face(EdgeLoop l) => SolidFace(surface, [l], reversed: reversed);
  final f = face(loop);
  final area = f.outline.single.fold(
    0.0,
    (s, e) => s + e.a.x * e.b.y - e.b.x * e.a.y,
  );
  return area > 0 ? f : face([for (final u in loop.reversed) u.opposite]);
}

/// [s] with its chart turned to the middle of [points].
Surface _turnedTo(Surface s, Iterable<CadVec3> points) {
  if (s is! RevolvedSurface) return s;
  final f = s.frame;
  var sum = CadVec3.zero;
  for (final p in points) {
    sum = sum + p;
  }
  final mid = sum * (1 / points.length);
  final x = s.radial(mid);
  final turned = Frame3(f.origin, x, f.z.cross(x), f.z);
  switch (s) {
    case CylinderSurface():
      return CylinderSurface(turned, s.radius);
    case SphereSurface():
      final d = (mid - f.origin).normalized();
      return SphereSurface(frameAt(f.origin, ocsAxes(d).$1, d), s.radius);
    case ConeSurface():
    case TorusSurface():
      // No corner that can be rounded has one of these.
      return s;
  }
}
