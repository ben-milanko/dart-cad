import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

/// What is measured from or to, in space.
sealed class CadGauge {
  const CadGauge();
}

/// A corner, the middle of an edge or a round one, a point of a scan.
class CadGaugePoint extends CadGauge {
  const CadGaugePoint(this.at);
  final CadVec3 at;
}

/// A straight edge, or the axis of something round.
class CadGaugeLine extends CadGauge {
  const CadGaugeLine(this.a, this.b);
  final CadVec3 a, b;

  double get length => (b - a).length;
}

/// A flat face.
class CadGaugePlane extends CadGauge {
  const CadGaugePlane(this.at, this.normal);

  /// Where on the face it was picked.
  final CadVec3 at;

  /// A unit vector, to the side it was seen from.
  final CadVec3 normal;
}

/// What is between two [CadGauge]s.
class CadSpaceMeasure {
  const CadSpaceMeasure({this.distance, this.from, this.to, this.angle});

  /// The shortest way between them; null between faces, or a face and an
  /// edge, that aren't parallel.
  final double? distance;

  /// Where that way begins and ends.
  final CadVec3? from, to;

  /// Between two edges at most a quarter turn, between two faces the angle
  /// they make on the side they were seen from. In radians. Null when
  /// either has no direction, or they are parallel.
  final double? angle;

  /// From [from] to [to] along the axes; null without a distance.
  CadVec3? get delta => switch ((from, to)) {
    (final a?, final b?) => b - a,
    _ => null,
  };
}

/// Measures from [a] to [b]. Within [parallel] radians they count as
/// parallel.
CadSpaceMeasure measureInSpace(
  CadGauge a,
  CadGauge b, {
  double parallel = 1e-3,
}) {
  CadSpaceMeasure way(CadVec3 p, CadVec3 q, [double? angle]) =>
      CadSpaceMeasure(distance: (q - p).length, from: p, to: q, angle: angle);
  CadVec3 onto(CadGaugePlane f, CadVec3 p) =>
      p - f.normal * (p - f.at).dot(f.normal);
  CadVec3 along(CadGaugeLine l, CadVec3 p) {
    final d = (l.b - l.a).normalized();
    return l.a + d * (p - l.a).dot(d);
  }

  switch ((a, b)) {
    case (CadGaugePoint(at: final p), CadGaugePoint(at: final q)):
      return way(p, q);
    case (CadGaugePoint(at: final p), final CadGaugeLine l):
      return way(p, along(l, p));
    case (CadGaugePoint(at: final p), final CadGaugePlane f):
      return way(p, onto(f, p));
    case (final CadGaugeLine k, final CadGaugeLine l):
      final u = (k.b - k.a).normalized(), v = (l.b - l.a).normalized();
      final n = u.cross(v);
      final angle = math.atan2(n.length, u.dot(v).abs());
      if (angle < parallel) {
        // Across from the middle of the part they run beside each other.
        double t(CadVec3 p) => (p - k.a).dot(u);
        final low = math.max(0.0, math.min(t(l.a), t(l.b)));
        final high = math.min(k.length, math.max(t(l.a), t(l.b)));
        final m = k.a + u * ((low + high) / 2);
        return way(m, along(l, m));
      }
      final w = l.a - k.a, n2 = n.dot(n);
      final p = k.a + u * (w.cross(v).dot(n) / n2);
      final q = l.a + v * (w.cross(u).dot(n) / n2);
      return way(p, q, angle);
    case (final CadGaugeLine l, final CadGaugePlane f):
      final u = (l.b - l.a).normalized();
      final angle = math.asin(math.min(1.0, u.dot(f.normal).abs()));
      if (angle >= parallel) return CadSpaceMeasure(angle: angle);
      final m = (l.a + l.b) * 0.5;
      return way(m, onto(f, m));
    case (final CadGaugePlane f, final CadGaugePlane g):
      final n = f.normal.cross(g.normal);
      final turn = math.atan2(n.length, f.normal.dot(g.normal));
      if (turn < parallel || turn > math.pi - parallel) {
        return way(f.at, onto(g, f.at));
      }
      return CadSpaceMeasure(angle: math.pi - turn);
    // The other way about.
    case (CadGaugeLine() || CadGaugePlane(), CadGaugePoint()) ||
        (CadGaugePlane(), CadGaugeLine()):
      final m = measureInSpace(b, a, parallel: parallel);
      return CadSpaceMeasure(
        distance: m.distance,
        from: m.to,
        to: m.from,
        angle: m.angle,
      );
  }
}
