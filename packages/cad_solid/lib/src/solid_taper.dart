import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';

import 'curve.dart';
import 'frame.dart';
import 'outline.dart';
import 'profile.dart';
import 'solid.dart';
import 'surface.dart';

/// [loop] upside down, running the other way so that its inside stays on
/// the same side.
Loop mirroredLoop(Loop loop) => reverseLoop([
  for (final v in loop) CadPolylineVertex(v.x, -v.y, bulge: -v.bulge),
]);

/// The solid from [loops], as [checkedOutlines] gives them, on the [frame]'s
/// XY plane up to [height], with sides that lean over the material by
/// [taper].
Solid taperedSolid(
  List<Loop> loops,
  double height,
  double taper,
  Frame3 frame,
) {
  if (!(taper.abs() < math.pi / 2 - 1e-3)) {
    throw const SolidException('The taper must be less than a right angle.');
  }
  if (loops.any(hasSplines)) {
    throw const SolidException('Sides along a free curve can\'t lean yet.');
  }
  final shift = height * math.tan(taper);
  final lines = [for (final l in loops) _Outline.of(l, shift)];
  // On the way as well, since an outline can close up and open again.
  for (final k in [0.25, 0.5, 0.75, 1.0]) {
    try {
      checkedOutlines(lines.first.at(shift * k), [
        for (final l in lines.skip(1)) l.at(shift * k),
      ]);
    } on SolidException {
      throw _closes;
    }
  }

  final sides = <SolidFace>[];
  final bottoms = <EdgeLoop>[], tops = <EdgeLoop>[];
  for (final outline in lines) {
    final sides0 = outline.sides, n = sides0.length;
    final far = outline.at(shift);
    final surfaces = [for (final s in sides0) s.surface(frame, taper)];
    final low = [for (final s in sides0) SolidVertex(frame.at(s.a.x, s.a.y))];
    final high = [for (final v in far) SolidVertex(frame.at(v.x, v.y, height))];
    final rails = [
      for (var i = 0; i < n; i++)
        if (outline.corners[i].straight)
          SolidEdge.line(low[i], high[i])
        else
          () {
            const steps = 16;
            final curve = CrossingCurve(
              surfaces[(i + n - 1) % n],
              surfaces[i],
              [
                for (var k = 0; k <= steps; k++)
                  () {
                    final p = outline.corners[i].at(shift * k / steps);
                    return frame.at(p.x, p.y, height * k / steps);
                  }(),
              ],
              closed: false,
            );
            return SolidEdge(curve, 0, curve.length, low[i], high[i]);
          }(),
    ];
    final bottom = <EdgeUse>[], top = <EdgeUse>[];
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final under = sides0[i].edge(frame, 0, 0, low[i], low[j]);
      final over = sides0[i].edge(frame, shift, height, high[i], high[j]);
      bottom.add(EdgeUse(under));
      top.add(EdgeUse(over));
      sides.add(
        SolidFace(surfaces[i], [
          [
            EdgeUse(under),
            EdgeUse(rails[j]),
            EdgeUse(over, reversed: true),
            EdgeUse(rails[i], reversed: true),
          ],
        ], reversed: sides0[i].turn < 0),
      );
    }
    bottoms.add([for (final u in bottom.reversed) u.opposite]);
    tops.add(top);
  }
  final solid = Solid([
    SolidLump(
      SolidShell([
        SolidFace(
          PlaneSurface(
            Frame3(frame.origin, frame.x, frame.y * -1, frame.z * -1),
          ),
          bottoms,
        ),
        SolidFace(
          PlaneSurface(
            Frame3(frame.at(0, 0, height), frame.x, frame.y, frame.z),
          ),
          tops,
        ),
        ...sides,
      ]),
    ),
  ]);
  if (solid.problems().isNotEmpty) throw _closes;
  return solid;
}

const _closes = SolidException(
  'With that taper, the outline or a hole closes up before the far end.',
);

/// An outline whose sides can all be moved to their left.
class _Outline {
  _Outline._(this.sides) {
    for (var i = 0; i < sides.length; i++) {
      corners.add(
        _Corner(sides[(i + sides.length - 1) % sides.length], sides[i]),
      );
    }
  }

  factory _Outline.of(Loop loop, double shift) {
    List<_Side> sides(Loop l) => [
      for (var i = 0; i < l.length; i++) _Side(l[i], l[(i + 1) % l.length]),
    ];
    final plain = _Outline._(sides(loop));
    // Arcs that get longer than half a turn are cut in two beforehand.
    final far = plain.at(shift);
    if (!far.any((v) => v.bulge.abs() > 1 + 1e-9)) return plain;
    return _Outline._(
      sides([
        for (final (i, v) in loop.indexed)
          if (far[i].bulge.abs() <= 1 + 1e-9)
            v
          else
            ...() {
              final arc = OutlineArc(v, loop[(i + 1) % loop.length]);
              final m = arc.center + arc.direction(0.5) * arc.radius;
              final half = math.tan(arc.sweep / 8);
              return [
                CadPolylineVertex(v.x, v.y, bulge: half),
                CadPolylineVertex(m.x, m.y, bulge: half),
              ];
            }(),
      ]),
    );
  }

  final List<_Side> sides;

  /// The corner that each side starts at.
  final corners = <_Corner>[];

  /// The outline with its sides moved [shift] to their left. Throws when
  /// one of them is gone by then.
  Loop at(double shift) {
    final p = [for (final c in corners) c.at(shift)];
    return [
      for (var i = 0; i < p.length; i++)
        () {
          final s = sides[i], a = p[i], b = p[(i + 1) % p.length];
          if (s.arc == null) {
            if ((b - a).dot(s.along) <= 0) throw _closes;
            return CadPolylineVertex(a.x, a.y);
          }
          if (s.radius(shift) <= 0) throw _closes;
          final c = s.arc!.center, u = a - c, v = b - c;
          var t = math.atan2(u.x * v.y - u.y * v.x, u.dot(v)) * s.turn;
          // A long arc may have grown past half a turn, a short one can
          // only have turned inside out.
          if (t < 0 && s.arc!.sweep.abs() > math.pi / 2) t += 2 * math.pi;
          if (t <= 0 || t > 1.9 * math.pi) throw _closes;
          return CadPolylineVertex(a.x, a.y, bulge: math.tan(t / 4) * s.turn);
        }(),
    ];
  }
}

/// A straight side or an arc of an outline, with the material on its left.
class _Side {
  _Side(CadPolylineVertex from, CadPolylineVertex to)
    : a = CadVec3(from.x, from.y),
      b = CadVec3(to.x, to.y),
      turn = from.bulge.sign,
      arc = from.bulge == 0 ? null : OutlineArc(from, to);

  final CadVec3 a, b;
  final OutlineArc? arc;

  /// 1 for a left turn, -1 for a right one, 0 for straight on.
  final double turn;

  CadVec3 get along => (b - a).normalized();

  static CadVec3 _left(CadVec3 v) => CadVec3(-v.y, v.x);

  /// Unit vector to the left at the start or end.
  CadVec3 left({required bool end}) => switch (arc) {
    null => _left(along),
    final c => c.direction(end ? 1 : 0) * -turn,
  };

  /// The arc's radius after moving [shift] to the left.
  double radius(double shift) => arc!.radius - turn * shift;

  Surface surface(Frame3 frame, double taper) {
    final c = arc;
    if (c == null) {
      final x = frame.moveVector(along);
      final z =
          frame.moveVector(_left(along)) * -math.cos(taper) +
          frame.z * math.sin(taper);
      return PlaneSurface(Frame3(frame.at(a.x, a.y), x, z.cross(x), z));
    }
    return ConeSurface(
      frameAt(
        frame.at(c.center.x, c.center.y),
        frame.z,
        frame.moveVector(c.direction(0.5)),
      ),
      c.radius,
      -turn * taper,
    );
  }

  SolidEdge edge(
    Frame3 frame,
    double shift,
    double height,
    SolidVertex from,
    SolidVertex to,
  ) {
    final c = arc;
    if (c == null) return SolidEdge.line(from, to);
    final o = frame.at(c.center.x, c.center.y, height);
    final x = (from.point - o).normalized();
    final y = frame.z.cross(x) * turn;
    final d = to.point - o;
    var t = math.atan2(d.dot(y), d.dot(x));
    if (t < 0) t += 2 * math.pi;
    return SolidEdge(
      EllipseCurve.circle(o, x, y, radius(shift)),
      0,
      t,
      from,
      to,
    );
  }
}

/// Where one side ends and the next begins.
class _Corner {
  _Corner(this.one, this.two) {
    final n = one.left(end: true), m = two.left(end: false);
    _smooth = (n - m).length < 1e-6;
    if (!_smooth && (n + m).length < 1e-6) throw _closes;
    if (_smooth || straight) return;
    // Which of the crossings is this corner.
    final ways = _crossings(0);
    if (ways.isEmpty) throw _closes;
    _second = (ways[1] - two.a).length < (ways[0] - two.a).length;
  }

  final _Side one, two;
  late final bool _smooth;
  bool _second = false;

  /// Whether the corner moves in a straight line.
  bool get straight => _smooth || one.arc == null && two.arc == null;

  CadVec3 at(double shift) {
    final p = two.a;
    final n = one.left(end: true), m = two.left(end: false);
    if (_smooth) return p + (n + m) * (shift / 2);
    if (straight) return p + (n + m) * (shift / (1 + n.dot(m)));
    final ways = _crossings(shift);
    if (ways.isEmpty) throw _closes;
    return ways[_second ? 1 : 0];
  }

  /// Both points where the moved sides, carried on, cross.
  List<CadVec3> _crossings(double shift) {
    final round = two.arc == null ? one : two,
        other = two.arc == null ? two : one;
    final c = round.arc!.center, r = round.radius(shift);
    if (r <= 0) return const [];
    final CadVec3 foot, along;
    if (other.arc == null) {
      final p = other.a + other.left(end: false) * shift;
      along = other.along;
      foot = p + along * (c - p).dot(along);
    } else {
      final d = other.arc!.center - c, l = d.length, s = other.radius(shift);
      if (s <= 0 || l < 1e-12 * r) return const [];
      foot = c + d * ((l * l + r * r - s * s) / (2 * l * l));
      along = CadVec3(-d.y, d.x) * (1 / l);
    }
    final h = r * r - (foot - c).dot(foot - c);
    if (h < 0) return const [];
    return [foot + along * math.sqrt(h), foot - along * math.sqrt(h)];
  }
}
