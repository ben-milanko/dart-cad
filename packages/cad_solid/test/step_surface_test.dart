import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/src/b_spline.dart';
import 'package:cad_solid/src/curve.dart';
import 'package:cad_solid/src/frame.dart';
import 'package:cad_solid/src/step_face.dart';
import 'package:cad_solid/src/step_surface.dart';
import 'package:cad_solid/src/surface.dart';
import 'package:test/test.dart';

const pi = math.pi, _x = CadVec3(1, 0, 0), _y = CadVec3(0, 1, 0);

/// The size of what [loops], as parameters of [s], bound on it. Points that
/// are the same are given once, as in a file.
double? areaOf(
  StepSurface s,
  List<List<(double, double)>> loops, {
  bool doubtful = false,
}) {
  final points = <CadVec3>[];
  int add(CadVec3 p) {
    final known = points.indexWhere((q) => (p - q).length < 1e-7);
    if (known >= 0) return known;
    points.add(p);
    return points.length - 1;
  }

  final given = [
    for (final l in loops)
      [
        for (final (i, (u, v)) in l.indexed)
          if (add(s.at(u, v)) case final id
              when i == 0 || id != add(s.at(l[i - 1].$1, l[i - 1].$2)))
            id,
      ],
  ];
  final t = StepFaceMesher(
    points,
    tolerance: 0.002,
    angle: pi / 36,
  ).fill(s, given, doubtful: doubtful);
  if (t == null) return null;
  var area = 0.0, wrong = 0.0;
  for (var i = 0; i < t.length; i += 3) {
    final [a, b, c] = [for (final k in t.sublist(i, i + 3)) points[k]];
    final n = (b - a).cross(c - a);
    area += n.length / 2;
    // On the side the surface says.
    final m = (a + b + c) * (1 / 3);
    final (u, v) = s.foot(m);
    final up = s.normal(u, v, 1e-4, 1e-4);
    if (up.dot(n) < 0) wrong += n.length / 2;
  }
  expect(wrong, lessThan(1e-3 * area));
  return area;
}

/// Even steps from [a] to [b], without the last.
List<(double, double)> way((double, double) a, (double, double) b) => [
  for (var i = 0; i < 120; i++)
    (a.$1 + (b.$1 - a.$1) * i / 120, a.$2 + (b.$2 - a.$2) * i / 120),
];

List<(double, double)> rect(double u0, double v0, double u1, double v1) => [
  ...way((u0, v0), (u1, v0)),
  ...way((u1, v0), (u1, v1)),
  ...way((u1, v1), (u0, v1)),
  ...way((u0, v1), (u0, v0)),
];

/// Exactly round, about Z: u is the angle and v is along [side], which is
/// given as distances from the axis and heights.
SplineSurface turned(
  List<(double, double)> side,
  int degree,
  List<double> knots, [
  List<double>? heavy,
]) {
  final h = math.sqrt1_2;
  const ring = [
    (1.0, 0.0), (1.0, 1.0), (0.0, 1.0), (-1.0, 1.0), (-1.0, 0.0), //
    (-1.0, -1.0), (0.0, -1.0), (1.0, -1.0), (1.0, 0.0),
  ];
  return SplineSurface(
    2,
    const [0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 4],
    degree,
    knots,
    [
      for (final (x, y) in ring)
        [for (final (r, z) in side) CadVec3(r * x, r * y, z)],
    ],
    [
      for (var i = 0; i < 9; i++)
        [
          for (var j = 0; j < side.length; j++)
            (i.isOdd ? h : 1) * (heavy?[j] ?? 1),
        ],
    ],
  );
}

/// The same with u and v changed over.
SplineSurface across(SplineSurface s) {
  List<List<T>> over<T>(List<List<T>> m) => [
    for (var j = 0; j < m.first.length; j++) [for (final r in m) r[j]],
  ];
  return SplineSurface(
    s.degreeV,
    s.knotsV,
    s.degreeU,
    s.knotsU,
    over(s.poles),
    over(s.weights!),
  );
}

/// Half a circle, from the bottom to the top.
const _half = [(0.0, -5.0), (5.0, -5.0), (5.0, 0.0), (5.0, 5.0), (0.0, 5.0)];
final _heavy = [1.0, math.sqrt1_2, 1.0, math.sqrt1_2, 1.0];
const _two = [0.0, 0.0, 0.0, 1.0, 1.0, 2.0, 2.0, 2.0];

void main() {
  void check(
    String name,
    StepSurface Function() make,
    List<List<(double, double)>> loops,
    double area, {
    bool doubtful = false,
  }) => test(name, () {
    final got = areaOf(make(), loops, doubtful: doubtful);
    expect(got, isNotNull);
    expect(got, closeTo(area, area * 0.01));
  });

  final round = EllipseCurve.circle(CadVec3.zero, _x, _y, 5);
  const world = Frame3.world;

  group('a curve pushed along', () {
    check('part of the way round', () => StepExtrusion(round, CadVec3.unitZ), [
      rect(1, 0, 2, 10),
    ], 50);
    check('over the seam', () => StepExtrusion(round, CadVec3.unitZ), [
      rect(5, 0, 8, 10),
    ], 150);
    check(
      'slanting',
      () => StepExtrusion(
        const LineCurve(CadVec3.zero, _x),
        const CadVec3(1, 1, 0),
      ),
      [rect(0, 0, 4, 3)],
      12,
    );
    test('of a closed spline', () {
      final flat = turned(const [(5, 0), (5, 1)], 1, const [0, 0, 1, 1]);
      final ring = BSpline(
        2,
        flat.knotsU,
        [for (final r in flat.poles) r.first],
        [for (final r in flat.weights!) r.first],
      );
      final s = StepExtrusion(SplineCurve(ring), CadVec3.unitZ);
      expect(s.periodU, 4);
      final open = StepExtrusion(SplineCurve(ring.part(0, 2)), CadVec3.unitZ);
      expect(open.periodU, isNull);
      expect(areaOf(open, [rect(0, 0, 2, 3)]), closeTo(15 * pi, 0.5));
    });
  });

  group('a curve turned round', () {
    check(
      'a line beside the axis',
      () => StepRevolution(
        world,
        const LineCurve(CadVec3(5, 0, 0), CadVec3.unitZ),
      ),
      [rect(5, 0, 8, 10)],
      150,
    );
    check(
      'a line to the axis, to the tip',
      () => StepRevolution(
        world,
        LineCurve(const CadVec3(3, 0, 0), const CadVec3(-3, 0, 4).normalized()),
      ),
      [way((0, 0), (2 * pi, 0))],
      pi * 3 * 5,
    );
    check(
      'an arc into a ball, whole',
      () => StepRevolution(
        world,
        EllipseCurve.circle(CadVec3.zero, _x, CadVec3.unitZ, 5),
      ),
      const [],
      100 * pi,
    );
    check(
      'a patch of a ball on the far side of the arc',
      () => StepRevolution(
        world,
        EllipseCurve.circle(CadVec3.zero, _x, CadVec3.unitZ, 5),
      ),
      [rect(3, 0, 4, pi / 4)],
      25 * math.sin(pi / 4),
    );
    check(
      'a circle into a ring, whole',
      () => StepRevolution(
        world,
        EllipseCurve.circle(const CadVec3(10, 0, 0), _x, CadVec3.unitZ, 2),
      ),
      const [],
      4 * pi * pi * 20,
    );
    check(
      'a spline from the axis',
      () => StepRevolution(
        world,
        SplineCurve(
          BSpline(
            1,
            const [0, 0, 5, 5],
            const [CadVec3.zero, CadVec3(3, 0, 4)],
          ),
        ),
      ),
      [way((0, 5), (-2 * pi, 5))],
      pi * 3 * 5,
    );
  });

  group('splines', () {
    StepSurface ball() => StepSpline(turned(_half, 2, _two, _heavy));
    StepSurface lying() => StepSpline(across(turned(_half, 2, _two, _heavy)));

    test('know where they close and come to a point', () {
      final a = ball(), b = lying();
      expect((a.periodU, a.periodV), (4, null));
      expect(a.poles, [0, 2]);
      expect(a.polesU, isEmpty);
      expect((b.periodU, b.periodV), (null, 4));
      expect(b.polesU, [0, 2]);
      final (_, v) = a.foot(const CadVec3(0, 0, 5));
      expect(v, closeTo(2, 1e-3));
      // Half way round the back.
      final (x, y) = a.foot(const CadVec3(-3, -4, 0));
      expect((a.at(x, y) - const CadVec3(-3, -4, 0)).length, lessThan(1e-3));
    });

    check('a whole ball', ball, const [], 100 * pi);
    check('a whole ball lying down', lying, const [], 100 * pi);
    check('half a ball', ball, [way((0, 1), (4, 1))], 50 * pi);
    check('half a ball lying down', lying, [way((1, 4), (1, 0))], 50 * pi);
    check('a patch over the seam', ball, [
      rect(3.5, 0.5, 4.5, 1.5),
    ], 25 * pi / 2 * 2 * math.sin(pi / 4));
    check(
      'a tube, which is only closed',
      () => StepSpline(turned(const [(5, 0), (5, 10)], 1, const [0, 0, 1, 1])),
      [way((0, 0), (4, 0)), way((4, 1), (0, 1))],
      100 * pi,
    );
    check(
      'a tube the other way',
      () => StepSpline(
        across(turned(const [(5, 0), (5, 10)], 1, const [0, 0, 1, 1])),
      ),
      [way((0, 4), (0, 0)), way((1, 0), (1, 4))],
      100 * pi,
    );
  });

  group('others', () {
    check('an offset ball', () => const StepOffset(StepSphere(world, 5), 1), [
      rect(0, 0, 1, 1),
    ], 36 * math.sin(1));
    check(
      'an offset ball the other way round',
      () => const StepOffset(StepSwapped(StepSphere(world, 5)), 1),
      [rect(0, 0, 1, 1)],
      16 * math.sin(1),
    );
    test('pass on what they are made of', () {
      const ring = StepOffset(StepSwapped(StepTorus(world, 10, 2)), 1);
      expect((ring.periodU, ring.periodV), (2 * pi, 2 * pi));
      expect((ring.straightU, ring.straightV), (false, false));
      const cone = StepOffset(StepSwapped(StepCone(world, 5, 1)), 0);
      expect(
        [cone.poles, cone.polesU],
        [
          <double>[],
          [-5.0],
        ],
      );
      expect((cone.straightU, cone.straightV), (true, false));
      expect(const StepOffset(StepPlane(world), 1).isFlat, isTrue);
      expect(const StepPlane(world).polesU, isEmpty);
      final line = StepRevolution(world, const LineCurve(_x, _y));
      expect((line.straightV, line.periodV), (true, null));
      expect(
        StepExtrusion(const LineCurve(_x, _y), CadVec3.unitZ).isFlat,
        isTrue,
      );
    });
  });

  group('outlines', () {
    const tube = StepCone(world, 5), ball = StepSphere(world, 5);
    const ring = StepTorus(world, 10, 2);

    check('a hole in a tube', () => tube, [
      way((0, 0), (2 * pi, 0)),
      way((2 * pi, 10), (0, 10)),
      rect(2, 4, 1, 6),
    ], 100 * pi - 10);
    // The place the tube is first cut open is in that hole's way.
    check('a hole at the seam of a tube', () => tube, [
      way((0, 0), (2 * pi, 0)),
      way((2 * pi, 10), (0, 10)),
      rect(0.5, 4, -0.5, 6),
    ], 100 * pi - 10);
    check('two rings up a tube, turned the wrong way', () => tube, [
      way((2 * pi, 0), (0, 0)),
      way((0, 10), (2 * pi, 10)),
    ], 100 * pi);
    check('two rings that both turn back', () => tube, [
      way((2 * pi, 0), (0, 0)),
      way((2 * pi, 10), (0, 10)),
    ], 100 * pi);
    check('a ball with a hole', () => ball, [
      rect(2, 0, 1, 1),
    ], 100 * pi - 25 * math.sin(1));
    check(
      'a small patch that may be the wrong way round',
      () => ball,
      [rect(2, 0, 1, 1)],
      25 * math.sin(1),
      doubtful: true,
    );
    check('a ring with a hole', () => ring, [
      rect(2, -1, 1, 1),
    ], 80 * pi * pi - 2 * (20 + 4 * math.sin(1)));
    // The outer half of a ring, between two circles.
    final outer = 2 * pi * 2 * (10 * pi + 2 * 2);
    check('half a ring', () => ring, [
      way((0, -pi / 2), (2 * pi, -pi / 2)),
      way((2 * pi, pi / 2), (0, pi / 2)),
    ], outer);
    check(
      'most of a ring by mistake',
      () => ring,
      [way((2 * pi, -1), (0, -1)), way((0, 1), (2 * pi, 1))],
      2 * pi * 2 * (20 + 2 * 2 * math.sin(1)),
      doubtful: true,
    );
    check('an orange peel from pole to pole', () => ball, [
      [
        ...way((0, -pi / 2), (0, pi / 2)),
        (0, pi / 2),
        ...way((-1, pi / 2), (-1, -pi / 2)).skip(1),
      ],
    ], 50);
    check('the rest of the orange', () => ball, [
      [
        ...way((0, -pi / 2), (0, pi / 2)),
        (0, pi / 2),
        ...way((1, pi / 2), (1, -pi / 2)).skip(1),
      ],
    ], 25 * 2 * (2 * pi - 1));
    check('a triangle to the pole, over the seam', () => ball, [
      [
        ...way((5, 0), (8, 0)),
        ...way((8, 0), (8, pi / 2)),
        (8, pi / 2),
        ...way((5, pi / 2), (5, 0)).skip(1),
      ],
    ], 75);
    check('a flat outline the wrong way round', () => const StepPlane(world), [
      rect(4, 0, 0, 3),
      rect(1, 1, 2, 2),
    ], 11);

    check('only the poles, which is all of a ball', () => ball, [
      [(0, pi / 2), (0, -pi / 2)],
    ], 100 * pi);

    check('half a ball lying on the seam, by way of the pole', () => ball, [
      [
        ...way((0, 0), (pi, 0)),
        ...way((pi, 0), (pi, pi / 2)),
        (pi, pi / 2),
        ...way((2 * pi, pi / 2), (2 * pi, 0)).skip(1),
      ],
    ], 25 * pi);

    for (final wrong in [false, true]) {
      check(
        'a cone, ${wrong ? 'the wrong way round' : 'to its tip'}',
        () => const StepCone(world, 5, 1),
        [wrong ? way((0, 0), (2 * pi, 0)) : way((2 * pi, 0), (0, 0))],
        pi * 25 * math.sqrt2,
      );
    }

    test('that bound nothing', () {
      double? area(StepSurface s, List<List<(double, double)>> l) =>
          areaOf(s, l);
      expect(area(const StepPlane(world), const []), isNull);
      expect(area(tube, const []), isNull);
      // One ring of a tube has no other end.
      expect(area(tube, [way((0, 0), (2 * pi, 0))]), isNull);
      expect(area(tube, [way((2 * pi, 0), (0, 0))]), isNull);
      expect(area(tube, [way((0, 0), (4 * pi, 0.1))]), isNull);
      // Both ways round a ring at once.
      expect(area(ring, [way((0, 0), (2 * pi, 2 * pi))]), isNull);
      expect(
        area(const StepPlane(world), [
          [(0, 0), (1, 0), (2, 0)],
        ]),
        isNull,
      );
      expect(
        area(const StepPlane(world), [
          [(0, 0), (1, 1)],
        ]),
        isNull,
      );
    });
  });
}
