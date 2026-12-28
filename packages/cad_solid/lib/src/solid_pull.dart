import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'mesh.dart';
import 'part_combine.dart';
import 'part_source.dart';
import 'solid.dart';
import 'solid_feature.dart';
import 'solid_mesh.dart';
import 'solid_shell.dart';
import 'solid_steps.dart';

/// A face of a solid in a part, where an insert puts it, to pull out or push
/// in, or to leave open.
class PartFace {
  PartFace(this.part, this.solid, this.face);

  final PlacedSolids part;

  /// Which of the solids of [part] it is of.
  final int solid;

  /// Its number in what that solid builds, as it is shown.
  final int face;

  /// The face nearest to [p] on the solids of [parts], and where on it that
  /// is. Null when they have none.
  static (PartFace, CadVec3)? near(Iterable<PlacedSolids> parts, CadVec3 p) {
    (PartFace, CadVec3)? best;
    var least = double.infinity;
    for (final part in parts) {
      final own = part.fromSpace(p);
      _each(part, (solid, face, a, b, c) {
        final at = nearestOnTriangle(own, a, b, c);
        final there = part.toSpace(at);
        final away = (there - p).length;
        if (away < least) {
          least = away;
          best = (PartFace(part, solid, face), there);
        }
      });
    }
    return best;
  }

  /// The highest face over [x], [y], and the point of it there.
  static (PartFace, CadVec3)? above(
    Iterable<PlacedSolids> parts,
    double x,
    double y,
  ) {
    (PartFace, CadVec3)? best;
    for (final part in parts) {
      _each(part, (solid, face, a, b, c) {
        final [p, q, r] = [
          for (final v in [a, b, c]) part.toSpace(v),
        ];
        final n = (q - p).cross(r - p);
        // Those that look down or stand upright aren't seen from above.
        if (n.z <= 1e-12 * n.length) return;
        final z = p.z - ((x - p.x) * n.x + (y - p.y) * n.y) / n.z;
        final at = CadVec3(x, y, z);
        final inside = [(p, q), (q, r), (r, p)].every(
          (e) =>
              (e.$2.x - e.$1.x) * (y - e.$1.y) -
                  (e.$2.y - e.$1.y) * (x - e.$1.x) >=
              0,
        );
        if (inside && z > (best?.$2.z ?? double.negativeInfinity)) {
          best = (PartFace(part, solid, face), at);
        }
      });
    }
    return best;
  }

  static final _meshes = Expando<List<TriMesh>>();

  static void _each(
    PlacedSolids part,
    void Function(int solid, int face, CadVec3 a, CadVec3 b, CadVec3 c) see,
  ) {
    final meshes = _meshes[part] ??= [
      for (final s in part.shown)
        s.isOut
            ? TriMesh.joined(const [])
            : meshFeature(s, tolerance: 0.02 * unitsPerMm(part.source.units)),
    ];
    for (final (solid, m) in meshes.indexed) {
      for (var t = 0; t < m.triangles.length; t += 3) {
        see(
          solid,
          m.faces[t ~/ 3],
          m.points[m.triangles[t]],
          m.points[m.triangles[t + 1]],
          m.points[m.triangles[t + 2]],
        );
      }
    }
  }

  SolidFace get _face => part.shown[solid].build().faces[face];

  /// Which way it looks, or null when it isn't flat.
  late final CadVec3? normal = () {
    if (part.shown[solid].sketchOn(face) == null) return null;
    return (part.toSpace(_face.normal(CadVec3.zero)) -
            part.toSpace(CadVec3.zero))
        .normalized();
  }();

  /// The lines round it and round its holes.
  late final List<List<CadVec3>> lines = [
    for (final loop in _face.loops)
      [
        // Each edge starts where the one before ends.
        for (final (i, u) in loop.indexed)
          for (final p in _along(u).skip(i == 0 ? 0 : 1)) part.toSpace(p),
      ],
  ];

  /// The corners where its edges meet, those that run on smoothly left out.
  late final List<CadVec3> corners = [
    for (final loop in _face.loops)
      for (final (i, u) in loop.indexed)
        if (_turns(loop[(i - 1) % loop.length], u)) part.toSpace(u.at(0)),
  ];

  static bool _turns(EdgeUse a, EdgeUse b) {
    final to = a.at(1) - a.at(0.99), from = b.at(0.01) - b.at(0);
    return to.length > 0 &&
        from.length > 0 &&
        to.normalized().dot(from.normalized()) < 0.99;
  }

  Iterable<CadVec3> _along(EdgeUse u) {
    final e = u.edge;
    final line = [
      e.at(0),
      for (final t in edgeStops(
        e,
        tolerance: 0.02 * unitsPerMm(part.source.units),
      ))
        e.curve.at(t),
      e.at(1),
    ];
    return u.reversed ? line.reversed : line;
  }

  /// The part with this face pulled out by [distance], or pushed in when that
  /// is below zero, both in the space that the insert is in. See
  /// [SolidFeature.withFacePulled]. A solid that is rolled back gets the step
  /// where it is. It keeps its id unless it is to be [separate]. Throws a
  /// [SolidException] when it can't be done.
  PartSource pulled(double distance, {bool separate = false}) =>
      _changed((s) => s.withFacePulled(face, distance / part.scale), separate);

  /// The part with the solid that this face is on hollowed out, and no wall at
  /// its faces with the numbers in [open]. [thickness] is in the space that
  /// the insert is in. See [SolidFeature.hollowed] and [pulled].
  PartSource hollowed(
    Iterable<int> open,
    double thickness, {
    bool separate = false,
  }) => _changed((s) => s.hollowed(open, thickness / part.scale), separate);

  PartSource _changed(
    SolidFeature Function(SolidFeature) change,
    bool separate,
  ) {
    final old = part.source;
    final shown = part.shown[solid];
    final start = change(shown).fitted();
    final rolled = old.rolled?.$1 == solid ? old.rolled!.$2 : null;
    final more = start.history.length - shown.history.length;
    final next = rolled == null
        ? start
        : part.solids[solid].continued(rolled, start).fitted();
    final made = PartSource.solids(
      [for (final (i, s) in part.solids.indexed) i == solid ? next : s],
      rolled: rolled == null ? old.rolled : (solid, rolled + more),
      units: old.units,
      parameters: old.parameters,
    );
    return remade(old, made, separate);
  }

  /// The numbers of the faces that this one is only a piece of, itself with
  /// them: both halves of a hole.
  late final Set<int> whole = () {
    final all = part.shown[solid].build();
    final own = wholeFaces(all, [_face]);
    return {
      for (final (i, f) in all.faces.indexed)
        if (own.contains(f)) i,
    };
  }();
}

/// The point of the triangle [a], [b], [c] that is nearest to [p].
CadVec3 nearestOnTriangle(CadVec3 p, CadVec3 a, CadVec3 b, CadVec3 c) {
  final n = (b - a).cross(c - a);
  if (n.length > 0 &&
      [
        (a, b),
        (b, c),
        (c, a),
      ].every((e) => (e.$2 - e.$1).cross(p - e.$1).dot(n) >= 0)) {
    return p - n * ((p - a).dot(n) / n.dot(n));
  }
  CadVec3 onLine(CadVec3 a, CadVec3 b) {
    final d = b - a, l = d.dot(d);
    return a +
        d * (l == 0 ? 0.0 : math.min(1, math.max(0, (p - a).dot(d) / l)));
  }

  return [
    onLine(a, b),
    onLine(b, c),
    onLine(c, a),
  ].reduce((s, t) => (s - p).length <= (t - p).length ? s : t);
}
