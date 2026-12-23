import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'profile.dart';
import 'solid.dart';
import 'solid_build.dart';
import 'surface.dart';

/// The path a blend's cross-section follows: straight on, or about an axis.
/// Cross-sections are flat drawings, with z 0.
sealed class Spine {
  const Spine();

  /// The point at [q] in the cross-section at [t], a parameter of the edge.
  CadVec3 place(double t, CadVec3 q);

  /// [p] in the drawing of the cross-section it is in.
  CadVec3 flat(CadVec3 p);

  /// The direction [d], which is within the cross-section at [t].
  CadVec3 flatVector(double t, CadVec3 d);

  /// The parameter, near those of [e], of the cross-section [p] is in.
  double parameter(CadVec3 p, SolidEdge e);

  /// A change of parameter that moves about [distance].
  double stride(double distance);

  Solid sweep(Loop outline, double from, double to);
}

class StraightSpine extends Spine {
  StraightSpine(this.line) : _frame = frameAt(line.origin, line.direction);

  final LineCurve line;
  final Frame3 _frame;

  @override
  CadVec3 place(double t, CadVec3 q) => _frame.at(q.x, q.y, t);

  @override
  CadVec3 flat(CadVec3 p) {
    final q = _frame.local(p);
    return CadVec3(q.x, q.y);
  }

  @override
  CadVec3 flatVector(double t, CadVec3 d) =>
      CadVec3(d.dot(_frame.x), d.dot(_frame.y));

  @override
  double parameter(CadVec3 p, SolidEdge e) => line.nearest(p);

  @override
  double stride(double distance) => distance;

  @override
  Solid sweep(Loop outline, double from, double to) => extrude(
    outline,
    to - from,
    frame: Frame3(_frame.at(0, 0, from), _frame.x, _frame.y, _frame.z),
  );
}

/// About the axis of a circle. Drawings have the distance from it as x and
/// the height as y.
class RoundSpine extends Spine {
  RoundSpine(this.circle) : axis = circle.x.cross(circle.y);

  final EllipseCurve circle;
  final CadVec3 axis;

  CadVec3 _radial(double t) => circle.x * math.cos(t) + circle.y * math.sin(t);

  @override
  CadVec3 place(double t, CadVec3 q) =>
      circle.center + _radial(t) * q.x + axis * q.y;

  @override
  CadVec3 flat(CadVec3 p) {
    final d = p - circle.center, h = d.dot(axis);
    return CadVec3((d - axis * h).length, h);
  }

  @override
  CadVec3 flatVector(double t, CadVec3 d) =>
      CadVec3(d.dot(_radial(t)), d.dot(axis));

  @override
  double parameter(CadVec3 p, SolidEdge e) {
    final d = p - circle.center;
    final t = math.atan2(d.dot(circle.y), d.dot(circle.x));
    final mid = (e.from + e.to) / 2, turn = 2 * math.pi;
    return t - turn * ((t - mid) / turn).round();
  }

  @override
  double stride(double distance) => math.min(distance / circle.a, 0.3);

  @override
  Solid sweep(Loop outline, double from, double to) {
    final x = _radial(from);
    return revolve(
      outline,
      axisFrom: CadVec3.zero,
      axisTo: const CadVec3(0, 1),
      angle: to - from,
      frame: Frame3(circle.center, x, axis, x.cross(axis)),
    );
  }
}

/// One face cut across: a line or circle through the edge's point.
class _Side {
  _Side(this.edge, this.into, this.normal, [this.centre, this.radius = 0]);

  final CadVec3 edge;

  /// Unit vectors at the edge: along the face away from it, and out of the
  /// solid.
  final CadVec3 into, normal;

  final CadVec3? centre;
  final double radius;

  /// 1 where the solid is within the circle, -1 where it is around it.
  double get bulge => normal.dot(edge - centre!) > 0 ? 1 : -1;

  /// The point of the face nearest [q], or null when that is not onwards
  /// from the edge.
  CadVec3? touch(CadVec3 q) {
    if (centre case final c?) {
      final d = q - c;
      if (d.length < 1e-9 * radius) return null;
      final p = c + d.normalized() * radius;
      return (p - edge).dot(into) > 0 ? p : null;
    }
    final along = (q - edge).dot(into);
    return along > 0 ? edge + into * along : null;
  }

  /// The point a straight [distance] from the edge.
  CadVec3 back(double distance) {
    if (centre case final c?) {
      final s = distance / (2 * radius);
      if (s >= math.sqrt1_2) throw _sectionTooLarge;
      final a = 2 * math.asin(s), out = (edge - c) * (1 / radius);
      return c + (out * math.cos(a) + into * math.sin(a)) * radius;
    }
    return edge + into * distance;
  }

  /// Where the ray from [p] along [d], a unit vector, meets the face onwards
  /// from the edge, or null when it doesn't.
  CadVec3? struck(CadVec3 p, CadVec3 d) {
    if (centre case final c?) {
      final w = p - c, k = w.dot(d), h = k * k - w.dot(w) + radius * radius;
      if (h < 0) return null;
      for (final t in [-k - math.sqrt(h), -k + math.sqrt(h)]) {
        final q = p + d * t;
        if (t > 0 && (q - edge).dot(into) > 0) return q;
      }
      return null;
    }
    final det = d.x * into.y - d.y * into.x;
    if (det.abs() < 1e-12) return null;
    final w = edge - p;
    final along = (w.x * d.y - w.y * d.x) / det;
    final t = (w.x * into.y - w.y * into.x) / det;
    return t > 0 && along > 0 ? edge + into * along : null;
  }

  double bulgeTo(CadVec3 from, CadVec3 to) =>
      centre == null ? 0 : _bulge(centre!, from, to);
}

double _bulge(CadVec3 c, CadVec3 from, CadVec3 to) {
  final u = from - c, v = to - c;
  return math.tan(math.atan2(u.x * v.y - u.y * v.x, u.dot(v)) / 4);
}

const _sectionTooLarge = SolidException(
  'That is too large for the faces next to the edge.',
);

const _tooSteep = SolidException(
  'A cut at that angle does not reach the other face.',
);

/// What a blend looks like cut across its edge.
class BlendSection {
  BlendSection._(
    this.spine,
    this.first,
    this.second,
    this.outer,
    this._sideA,
    this._sideB,
    this.a,
    this.b,
    this.centre,
  );

  /// The section for [e] between two faces: rounded with [radius], or else
  /// flat between [first] along the one and [second] along the other, or at
  /// [angle] to the one.
  factory BlendSection.of(
    SolidEdge e,
    (SolidFace, EdgeUse) one,
    (SolidFace, EdgeUse) two, {
    double? radius,
    double first = 0,
    double second = 0,
    double? angle,
    required double tolerance,
  }) {
    const unhandled = SolidException(
      'Only straight edges between flat and cylindrical faces, and circular '
      'edges between faces around the same axis, can be rounded or '
      'chamfered.',
    );
    final spine = switch (e.curve) {
      final LineCurve c => StraightSpine(c),
      final EllipseCurve c when c.isCircle => RoundSpine(c),
      _ => throw unhandled,
    };
    final t = (e.from + e.to) / 2, p = e.curve.at(t);
    final along = e.curve.derivative(t).normalized();
    final flat = spine.flat(p);
    _Side side((SolidFace, EdgeUse) s) {
      final (f, u) = s;
      final n = f.normal(p);
      final into = n.cross(u.reversed ? along * -1 : along);
      final normal = spine.flatVector(t, n).normalized();
      final d = spine.flatVector(t, into).normalized();
      _Side round(CadVec3 centre, double r) =>
          _Side(flat, d, normal, spine.flat(centre), r);
      final surface = f.surface;
      if (surface is PlaneSurface) return _Side(flat, d, normal);
      if (surface is! RevolvedSurface) throw unhandled;
      final axis = surface.frame;
      switch (spine) {
        case StraightSpine(:final line):
          if (surface is CylinderSurface &&
              axis.z.cross(line.direction).length < 1e-9) {
            return round(axis.origin, surface.radius);
          }
        case RoundSpine(:final circle, axis: final z):
          if (surface is SphereSurface) {
            return round(axis.origin, surface.radius);
          }
          final off = axis.origin - circle.center;
          if (axis.z.cross(z).length < 1e-9 &&
              off.cross(z).length <= tolerance) {
            if (surface is! TorusSurface) return _Side(flat, d, normal);
            final c = CadVec3(surface.radius, off.dot(z));
            return _Side(flat, d, normal, c, surface.tube);
          }
      }
      throw unhandled;
    }

    final a = side(one), b = side(two);
    final outer = b.into.dot(a.normal) < 0;
    final CadVec3 ta, tb;
    CadVec3? centre;
    if (radius == null) {
      ta = a.back(first);
      if (angle == null) {
        tb = b.back(second);
      } else {
        // From where it starts back to the edge, turned towards the other.
        final u = (flat - ta).normalized();
        final side = u.x * b.into.y - u.y * b.into.x < 0 ? -1.0 : 1.0;
        final d =
            u * math.cos(angle) + CadVec3(-u.y, u.x) * (side * math.sin(angle));
        tb = b.struck(ta, d) ?? (throw _tooSteep);
      }
    } else {
      final found = [
        for (final q in _meets(a, b, outer ? -radius : radius))
          if ((a.touch(q), b.touch(q)) case (final u?, final v?)) (q, u, v),
      ]..sort((x, y) => (x.$1 - flat).length.compareTo((y.$1 - flat).length));
      if (found.isEmpty) throw _sectionTooLarge;
      (centre, ta, tb) = found.first;
    }
    if (spine is RoundSpine) {
      // A blend can reach the axis but not cross it.
      if ([ta, tb, ?centre].any((q) => q.x < -tolerance)) {
        throw _sectionTooLarge;
      }
    }
    CadVec3 clean(CadVec3 q) =>
        spine is RoundSpine && q.x.abs() <= tolerance ? CadVec3(0, q.y) : q;
    return BlendSection._(
      spine,
      one.$1,
      two.$1,
      outer,
      a,
      b,
      clean(ta),
      clean(tb),
      centre == null ? null : clean(centre),
    );
  }

  final Spine spine;
  final SolidFace first, second;

  /// Whether material goes, rather than being added.
  final bool outer;

  final _Side _sideA, _sideB;

  /// Where the blend meets the two faces.
  final CadVec3 a, b;

  /// The middle of the rounding.
  final CadVec3? centre;

  /// The middles of the faces, where these are round in the section.
  CadVec3? get centreA => _sideA.centre;
  CadVec3? get centreB => _sideB.centre;

  List<CadVec3> get corners => [_sideA.edge, a, b];

  late final double size = [
    (a - _sideA.edge).length,
    (b - _sideA.edge).length,
  ].reduce(math.max);

  Loop get outline {
    CadPolylineVertex at(CadVec3 p, double bulge) =>
        CadPolylineVertex(p.x, p.y, bulge: bulge);
    final p = _sideA.edge;
    return [
      at(p, _sideA.bulgeTo(p, a)),
      at(a, centre == null ? 0 : _bulge(centre!, a, b)),
      at(b, _sideB.bulgeTo(b, p)),
    ];
  }

  /// Whether [o] is the same drawing about the same axis.
  bool matches(BlendSection o, double tolerance) {
    if (outer != o.outer) return false;
    double off(CadVec3 p, CadVec3 q) =>
        (spine.flat(o.spine.place(0, p)) - q).length;
    bool same(CadVec3 u, CadVec3 v) =>
        off(u, a) <= tolerance && off(v, b) <= tolerance;
    return same(o.a, o.b) || same(o.b, o.a);
  }
}

/// Points [off] outwards from both sides, negative for inwards.
List<CadVec3> _meets(_Side a, _Side b, double off) {
  if (a.centre == null && b.centre == null) {
    final p = a.edge + a.normal * off, q = b.edge + b.normal * off;
    final d = a.into, e = b.into;
    final det = d.x * e.y - d.y * e.x;
    final w = q - p;
    return [p + d * ((w.x * e.y - w.y * e.x) / det)];
  }
  if (a.centre == null) return _meets(b, a, off);
  final c = a.centre!, r = a.radius + a.bulge * off;
  if (r <= 0) return const [];
  final CadVec3 foot;
  final CadVec3 along;
  if (b.centre == null) {
    final p = b.edge + b.normal * off;
    along = b.into;
    foot = p + along * (c - p).dot(along);
  } else {
    final s = b.radius + b.bulge * off, d = b.centre! - c, l = d.length;
    if (s <= 0 || l < 1e-12 * r) return const [];
    foot = c + d * ((l * l + r * r - s * s) / (2 * l * l));
    along = CadVec3(-d.y, d.x) * (1 / l);
  }
  final h = r * r - (foot - c).dot(foot - c);
  if (h < -1e-12 * r * r) return const [];
  final k = math.sqrt(math.max(h, 0));
  return [foot + along * k, foot - along * k];
}
