import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'frame.dart';

enum AnchorKind {
  /// A flat face: a point on it, and the direction out of the part.
  plane,

  /// A straight line: an edge, or the middle of a hole or shaft.
  axis,
  point,
}

/// The place on a part that a mate holds on to, in the part's coordinates.
///
/// It says where the plane, line or point is rather than which face it was,
/// so it works on parts from other programs, and can be found again after
/// the part has changed.
class MateAnchor {
  const MateAnchor.plane(this.point, this.direction)
    : kind = AnchorKind.plane,
      radius = null;

  const MateAnchor.axis(this.point, this.direction, {this.radius})
    : kind = AnchorKind.axis;

  const MateAnchor.point(this.point)
    : kind = AnchorKind.point,
      direction = CadVec3.zero,
      radius = null;

  const MateAnchor._(this.kind, this.point, this.direction, this.radius);

  final AnchorKind kind;
  final CadVec3 point;

  /// Unit length; zero for a point.
  final CadVec3 direction;

  /// Of the hole or shaft an axis is the middle of, or null.
  final double? radius;

  MateAnchor moved(Frame3 m) =>
      MateAnchor._(kind, m.movePoint(point), m.moveVector(direction), radius);

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'point': vectorToJson(point),
    if (kind != AnchorKind.point) 'direction': vectorToJson(direction),
    'radius': ?radius,
  };

  factory MateAnchor.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    final kind = AnchorKind.values.byName(m['kind'] as String);
    final direction = kind == AnchorKind.point
        ? CadVec3.zero
        : vectorFromJson(m['direction']).normalized();
    if (kind != AnchorKind.point && direction.length < 0.5) {
      throw const FormatException('A mate without a direction');
    }
    return MateAnchor._(
      kind,
      vectorFromJson(m['point']),
      direction,
      (m['radius'] as num?)?.toDouble(),
    );
  }
}

List<double> vectorToJson(CadVec3 v) => [v.x, v.y, v.z];

/// Throws a [FormatException] or [TypeError] for anything but three finite
/// numbers.
CadVec3 vectorFromJson(Object? json) {
  if (json is List && json.length == 3) {
    final [x, y, z] = [for (final v in json) (v as num).toDouble()];
    if (x.isFinite && y.isFinite && z.isFinite) return CadVec3(x, y, z);
  }
  throw const FormatException('Not a point');
}

enum MateKind {
  /// Brings the two together: faces flat against each other, holes and
  /// edges in line, a point onto a face, line or point. [Mate.value] is the
  /// distance to keep between them.
  touch,

  /// Keeps faces and lines parallel, however far apart.
  parallel,

  /// Keeps [Mate.value] radians between them.
  angle,
}

/// One end of a mate: an anchor on one of an assembly's parts.
class MateEnd {
  const MateEnd(this.part, this.anchor);

  /// Id of the part within the assembly.
  final int part;
  final MateAnchor anchor;
}

/// A rule about where two parts are relative to each other.
class Mate {
  const Mate({
    required this.id,
    required this.kind,
    required this.a,
    required this.b,
    this.value = 0,
    this.aligned = false,
  });

  final int id;
  final MateKind kind;
  final MateEnd a, b;

  /// A distance or, for [MateKind.angle], radians. A distance from a face
  /// is out of the part, and negative into it.
  final double value;

  /// Whether the directions of the two ends are the same rather than
  /// opposite. Two faces that aren't aligned face each other.
  final bool aligned;

  /// Whether a mate of [kind] can hold [a] and [b].
  static bool fits(MateKind kind, MateAnchor a, MateAnchor b) =>
      kind == MateKind.touch ||
      a.kind != AnchorKind.point && b.kind != AnchorKind.point;

  Mate copyWith({double? value, bool? aligned, MateEnd? a, MateEnd? b}) => Mate(
    id: id,
    kind: kind,
    a: a ?? this.a,
    b: b ?? this.b,
    value: value ?? this.value,
    aligned: aligned ?? this.aligned,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'a': {'part': a.part, ...a.anchor.toJson()},
    'b': {'part': b.part, ...b.anchor.toJson()},
    if (value != 0) 'value': value,
    if (aligned) 'aligned': true,
  };

  factory Mate.fromJson(Object? json) {
    final m = json as Map<String, Object?>;
    MateEnd end(Object? e) => MateEnd(
      (e as Map<String, Object?>)['part'] as int,
      MateAnchor.fromJson(e),
    );
    final mate = Mate(
      id: m['id'] as int,
      kind: MateKind.values.byName(m['kind'] as String),
      a: end(m['a']),
      b: end(m['b']),
      value: (m['value'] as num? ?? 0).toDouble(),
      aligned: m['aligned'] == true,
    );
    if (!mate.value.isFinite ||
        !fits(mate.kind, mate.a.anchor, mate.b.anchor)) {
      throw const FormatException('Not a mate');
    }
    return mate;
  }

  /// How far the parts placed by [a] and [b] are from obeying this: the
  /// largest of a distance and, over [reach], what an angle amounts to.
  double error(Frame3 a, Frame3 b, {double reach = 1}) {
    var worst = 0.0;
    for (final r in equations(a, b, reach)) {
      worst = math.max(worst, r.error.abs());
    }
    return worst;
  }

  /// What must be zero for parts placed by [a] and [b] to obey this, as
  /// lengths. An angle counts as the distance it makes at [reach].
  List<MateEquation> equations(Frame3 a, Frame3 b, double reach) {
    var p = this.a.anchor.moved(a), q = this.b.anchor.moved(b);
    // Put the plane, or else the line, second.
    final swapped = p.kind.index < q.kind.index;
    if (swapped) (p, q) = (q, p);
    final d = p.direction, e = q.direction;
    final out = <MateEquation>[];
    void add(
      double error, {
      CadVec3 p = CadVec3.zero,
      CadVec3 d = CadVec3.zero,
      CadVec3 q = CadVec3.zero,
      CadVec3 e = CadVec3.zero,
    }) => out.add(
      swapped
          ? MateEquation(error, q, e, p, d)
          : MateEquation(error, p, d, q, e),
    );

    final mixed = p.kind != q.kind;
    void parallel() {
      if (mixed) {
        // A line along a face.
        add(d.dot(e) * reach, d: e * reach, e: d * reach);
        return;
      }
      final s = aligned ? 1.0 : -1.0;
      for (final k in _axes) {
        add((d - e * s).dot(k) * reach, d: k * reach, e: k * (-s * reach));
      }
    }

    if (kind == MateKind.parallel) {
      parallel();
      return out;
    }
    if (kind == MateKind.angle) {
      final want = mixed ? math.pi / 2 - value : value;
      final cross = d.cross(e);
      final sine = cross.length, cosine = d.dot(e);
      if (!mixed && math.sin(want).abs() < 1e-9) {
        final s = math.cos(want) > 0 ? 1.0 : -1.0;
        for (final k in _axes) {
          add((d - e * s).dot(k) * reach, d: k * reach, e: k * (-s * reach));
        }
        return out;
      }
      // The way the angle grows, which is any way when it is zero.
      final up = sine < 1e-9 ? ocsAxes(d).$1 : cross * (1 / sine);
      final off = math.atan2(sine, cosine) - want;
      add(off * reach, d: d.cross(up) * reach, e: up.cross(e) * reach);
      return out;
    }

    final w = p.point - q.point;
    switch (q.kind) {
      case AnchorKind.plane:
        if (p.kind != AnchorKind.point) parallel();
        // From two faces, the one that was chosen second sets the side.
        add(w.dot(e) - value, p: e, q: e * -1, e: w);
      case AnchorKind.axis:
        if (p.kind == AnchorKind.axis) parallel();
        final side = w - e * w.dot(e);
        if (value.abs() > 1e-12 && side.length > 1e-9) {
          final n = side.normalized();
          add(side.length - value.abs(), p: n, q: n * -1, e: n * -w.dot(e));
        } else {
          for (final k in _axes) {
            final f = k - e * e.dot(k);
            add(side.dot(k), p: f, q: f * -1, e: k * -w.dot(e) - w * e.dot(k));
          }
        }
      case AnchorKind.point:
        if (value.abs() > 1e-12 && w.length > 1e-9) {
          final n = w.normalized();
          add(w.length - value.abs(), p: n, q: n * -1);
        } else {
          for (final k in _axes) {
            add(w.dot(k), p: k, q: k * -1);
          }
        }
    }
    return out;
  }

  static const _axes = [CadVec3(1, 0, 0), CadVec3(0, 1, 0), CadVec3(0, 0, 1)];
}

/// An [error] that a mate wants to be zero, and how fast it grows as its
/// ends' points and directions change.
class MateEquation {
  const MateEquation(this.error, this.pa, this.da, this.pb, this.db);

  final double error;
  final CadVec3 pa, da, pb, db;
}
