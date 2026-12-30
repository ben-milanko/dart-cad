import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const props = CadEntityProps();
const yAxis = (CadVec3.zero, CadVec3(0, 1));

CadLine line(double x0, double y0, double x1, double y1) =>
    CadLine(props, start: CadVec3(x0, y0), end: CadVec3(x1, y1));

CadSpline through(
  List<(double, double)> points, {
  bool closed = false,
  CadVec3? end,
}) => CadSpline(
  props,
  degree: 3,
  fitPoints: [for (final (x, y) in points) CadVec3(x, y)],
  closed: closed,
  endTangent: end,
);

Loop only(List<CadEntity> entities) {
  final (:loops, :spare) = outlinesOf(entities);
  expect(spare, isEmpty);
  return loops.single;
}

/// 20 by 10 about (40, 0).
final ellipse = only([
  const CadEllipse(
    props,
    center: CadVec3(40, 0),
    majorAxis: CadVec3(20, 0),
    ratio: 0.5,
  ),
]);

final blob = only([
  through([
    (60, 0),
    (45, 14),
    (28, 18),
    (20, 1),
    (34, -9),
    (42, -20),
  ], closed: true),
]);

/// A nose: flat below, straight along the axis, and a curve that reaches it
/// level or, when [sharp], at an angle.
Loop nose({bool sharp = false}) => only([
  line(0, 0, 30, 0),
  through([
    (30, 0),
    (26, 14),
    (14, 30),
    (0, 40),
  ], end: sharp ? const CadVec3(-1, 1) : const CadVec3(-1, 0)),
  line(0, 40, 0, 0),
]);

double volume(Solid s) =>
    meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60).volume;

/// Checks that [s] is sound, and closed as a mesh with the volume [want].
void expectSolid(Solid s, double want) {
  expect(s.problems(), isEmpty);
  final m = meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60);
  expect(m.isClosed, isTrue);
  expect(m.volume, closeTo(want, 1e-3 * want));
}

void expectClose(CadVec3 a, CadVec3 b, [double near = 1e-9]) =>
    expect((a - b).length, lessThan(near), reason: '$a is not $b');

void main() {
  group('a spline', () {
    final s = BSpline(
      3,
      const [0, 0, 0, 0, 1, 2.5, 4, 4, 4, 4],
      const [
        CadVec3(0, 0),
        CadVec3(2, 5),
        CadVec3(6, 6),
        CadVec3(9, 1),
        CadVec3(14, 2),
        CadVec3(15, 8),
      ],
      const [1, 2, 0.7, 1, 1.5, 1],
    );

    test('has the points and slopes of its definition', () {
      final drawn = splinePoints(
        CadSpline(
          props,
          degree: 3,
          knots: s.knots,
          controlPoints: s.poles,
          weights: s.weights!,
        ),
      );
      for (var i = 0; i < drawn.length; i++) {
        expectClose(s.at(4 * i / (drawn.length - 1)).$1, drawn[i]);
      }
      const h = 1e-5;
      for (final t in [0.3, 1.7, 3.9]) {
        final (_, v, a) = s.at(t);
        final p = s.at(t + h), q = s.at(t - h);
        expectClose((p.$1 - q.$1) * (1 / (2 * h)), v, 1e-6);
        expectClose((p.$2 - q.$2) * (1 / (2 * h)), a, 1e-5);
      }
      // Straight on beyond the ends.
      expectClose(s.at(5).$1, s.end + s.at(4).$2);
      expectClose(s.at(-1).$1, s.start - s.at(0).$2);
    });

    test('is the same in parts and the other way round', () {
      final p = s.part(0.4, 3);
      for (final t in [0.4, 0.9, 1.0, 2.2, 3.0]) {
        expectClose(p.at(t).$1, s.at(t).$1);
        expectClose(p.at(t).$2, s.at(t).$2);
        expectClose(s.reversed.at(4 - t).$1, s.at(t).$1);
      }
      expect(p.from, 0.4);
      expect(p.to, 3);
    });

    test('finds the nearest point', () {
      for (final t in [-0.5, 0.0, 0.2, 1.0, 2.9, 4.0, 4.4]) {
        final (p, v, _) = s.at(t);
        final n = CadVec3(-v.y, v.x).normalized();
        expect(s.nearest(p + n * 0.1), closeTo(t, 1e-9));
      }
    });

    test('is saved as it is', () {
      final again = BSpline.fromJson(jsonDecode(jsonEncode(s.toJson())));
      expect(jsonEncode(again.toJson()), jsonEncode(s.toJson()));
      for (final change in [
        {'degree': 0},
        {
          'knots': [0, 1],
        },
        {
          'weights': [1],
        },
      ]) {
        expect(
          () => BSpline.fromJson({...s.toJson(), ...change}),
          throwsArgumentError,
        );
      }
    });

    test('that can\'t be used is refused', () {
      BSpline? of(List<double> knots, {List<double> weights = const []}) =>
          BSpline.fromEntity(
            CadSpline(
              props,
              degree: 2,
              knots: knots,
              controlPoints: const [
                CadVec3(0, 0),
                CadVec3(1, 1),
                CadVec3(2, 0),
              ],
              weights: weights,
            ),
          );
      expect(of(const [0, 0, 0, 1, 1, 1]), isNotNull);
      expect(of(const [0, 0, 0, 1, 1, 1], weights: [1, 1, 1])!.weights, isNull);
      expect(of(const [0, 0, 0, 1, 1, 1], weights: [1, 0, 1]), isNull);
      expect(of(const [0, 0, 1, 0, 1, 1]), isNull);
      expect(of(const [0, 0, 1, 1, 1, 1]), isNull);
      expect(of(const []), isNull);
      // An unclamped one is trimmed to where it is defined.
      final open = of(const [0, 1, 2, 3, 4, 5])!;
      expect(open.from, 2);
      expectClose(open.start, const CadVec3(0.5, 0.5));
    });

    test('is divided at corners, bends and long turns', () {
      BSpline bent(List<CadVec3> poles, List<double> knots) =>
          BSpline(2, knots, poles);
      final corner = bent(
        const [
          CadVec3(0, 0),
          CadVec3(1, 0),
          CadVec3(2, 0.2),
          CadVec3(2, 1),
          CadVec3(1, 2),
        ],
        const [0, 0, 0, 1, 1, 2, 2, 2],
      );
      expect(corner.pieces, hasLength(2));
      expectClose(corner.pieces.first.end, const CadVec3(2, 0.2));
      final wave = BSpline(
        3,
        const [0, 0, 0, 0, 1, 1, 1, 1],
        const [CadVec3(0, 0), CadVec3(1, 2), CadVec3(2, -2), CadVec3(3, 0)],
      );
      expect(wave.pieces, hasLength(2));
      expectClose(wave.pieces.first.end, const CadVec3(1.5, 0));
      // Once round, in pieces of at most 150 degrees.
      expect(blob.length, greaterThan(2));
      expect(blob, everyElement(isA<SplineVertex>()));
    });

    test('that jumps or stands still makes no outline', () {
      final gap = BSpline(
        1,
        const [0, 0, 1, 1, 2, 2],
        const [CadVec3(0, 0), CadVec3(1, 0), CadVec3(2, 0), CadVec3(3, 1)],
      );
      expect(() => gap.pieces, throwsA(isA<SolidException>()));
      final still = BSpline(
        2,
        const [0, 0, 0, 1, 1, 1],
        const [CadVec3(0, 0), CadVec3(0, 0), CadVec3(2, 0)],
      );
      expect(() => splineSides(still), throwsA(isA<SolidException>()));
      final (:loops, :spare) = outlinesOf([
        CadSpline(
          props,
          degree: 2,
          knots: still.knots,
          controlPoints: still.poles,
        ),
      ]);
      expect(loops, isEmpty);
      expect(spare, hasLength(1));
    });
  });

  group('outlines', () {
    test('of ellipses are exact', () {
      expect(loopArea(ellipse), closeTo(pi * 200, 1e-8));
      final (mx, my) = loopMoments(ellipse);
      expect(mx, closeTo(40 * pi * 200, 1e-6));
      expect(my, closeTo(0, 1e-6));
      for (final v in flattenLoop(ellipse)) {
        final a = (v.x - 40) / 20, b = v.y / 10;
        expect(a * a + b * b, closeTo(1, 1e-12));
      }
      // Seen from below it goes the other way.
      final under = only([
        const CadEllipse(
          props,
          center: CadVec3(40, 0),
          majorAxis: CadVec3(20, 0),
          ratio: 0.5,
          normal: CadVec3(0, 0, -1),
        ),
      ]);
      expect(loopArea(under), closeTo(-pi * 200, 1e-8));
      final half = only([
        const CadEllipse(
          props,
          center: CadVec3.zero,
          majorAxis: CadVec3(20, 0),
          ratio: 0.5,
          endParam: pi,
        ),
        line(20, 0, -20, 0),
      ]);
      expect(loopArea(half), closeTo(pi * 100, 1e-8));
    });

    test('are joined from pieces in any order and direction', () {
      final all = [
        line(0, 0, 40, 0),
        const CadArc(
          props,
          center: CadVec3(40, 10),
          radius: 10,
          startAngle: -pi / 2,
          endAngle: pi / 2,
        ),
        through([(40, 20), (25, 26), (10, 18)]),
        const CadPolyline(
          props,
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(-5, 9, bulge: 0.3),
            CadPolylineVertex(10, 18),
          ],
        ),
      ];
      final area = loopArea(only(all)).abs();
      for (final order in [
        [3, 2, 1, 0],
        [2, 0, 3, 1],
        [1, 3, 0, 2],
      ]) {
        expect(
          loopArea(only([for (final i in order) all[i]])).abs(),
          closeTo(area, 1e-9),
        );
      }
      const text = CadPoint(props, position: CadVec3.zero);
      final stray = line(0, 0, -30, 3);
      final round = circle(100, 0, 3);
      final sources = Map<Loop, List<CadEntity>>.identity();
      final found = outlinesOf([stray, text, ...all, round], sources: sources);
      expect(found.loops, hasLength(2));
      expect(sources.keys, unorderedEquals(found.loops));
      expect(sources[found.loops.first], [round]);
      expect(sources[found.loops.last], unorderedEquals(all));
      expect(found.spare, unorderedEquals([stray, text]));
    });

    test('skip what isn\'t seen in plan', () {
      final lone = <CadEntity>[
        const CadEllipse(
          props,
          center: CadVec3.zero,
          majorAxis: CadVec3(2, 0, 1),
          ratio: 0.5,
        ),
        CadSpline(
          props,
          degree: 3,
          closed: true,
          fitPoints: const [CadVec3(0, 0), CadVec3(5, 0, 2), CadVec3(3, 4)],
        ),
        const CadSpline(props, degree: 3),
        line(1, 1, 1, 1),
      ];
      expect(outlinesOf(lone).loops, isEmpty);
      expect(outlinesOf(lone).spare, lone);
    });

    test('are drawn, saved, turned and mirrored as they are', () {
      final loop = nose();
      final again = loopFromJson(jsonDecode(jsonEncode(loopToJson(loop))));
      expect(jsonEncode(loopToJson(again)), jsonEncode(loopToJson(loop)));
      final drawn = loopEntities(loop, props);
      expect(drawn.whereType<CadSpline>(), isNotEmpty);
      expect(loopArea(only(drawn)).abs(), closeTo(loopArea(loop).abs(), 1e-9));
      expect(loopArea(reverseLoop(loop)), closeTo(-loopArea(loop), 1e-9));
      expect(loopArea(mirrorLoop(loop)), closeTo(loopArea(loop), 1e-9));
      final big = mapLoop(loop, (p) => p * 2);
      expect(loopArea(big), closeTo(4 * loopArea(loop), 1e-9));
    });

    test('that are straight splines have plain sides', () {
      final loop = only([
        through([(0, 0), (4, 0), (10, 0)]),
        line(10, 0, 10, 5),
        line(10, 5, 0, 0),
      ]);
      expect(hasSplines(loop), isFalse);
      expect(extrude(loop, 3).faces, hasLength(5));
    });

    test('with a gap or a point that is no number are refused', () {
      final loop = [...nose()];
      final at = loop.indexWhere((v) => v is SplineVertex);
      final curve = (loop[at] as SplineVertex).curve;
      for (final end in [const CadVec3(1, 1), const CadVec3(double.nan, 0)]) {
        loop[at] = SplineVertex(curve.between(curve.start, end));
        expect(() => extrude(loop, 5), throwsA(isA<SolidException>()));
      }
    });
  });

  group('extruded', () {
    test('up, down and with a hole', () {
      final area = loopArea(blob).abs();
      expectSolid(extrude(blob, 12), area * 12);
      expectSolid(extrude(blob, -12), area * 12);
      final ring = extrude(
        blob,
        12,
        holes: [mapLoop(ellipse, (p) => CadVec3(p.x / 4 + 28, p.y / 4))],
        frame: turnAbout(const CadVec3(1, 2, 3), const CadVec3(1, 1, 0), 1),
      );
      expectSolid(ring, (area - pi * 200 / 16) * 12);
      final moved = ring.moved(
        turnAbout(const CadVec3(5, 0, 0), const CadVec3(0, 1, 1), 2),
      );
      expectSolid(moved, (area - pi * 200 / 16) * 12);
    });

    test('faces know their points, sides and pictures', () {
      final s = extrude(ellipse, 10);
      for (final f in s.faces.where((f) => f.surface is ExtrudedSurface)) {
        final p = f.fromChart(
          (f.toChart(f.uses.first.at(0)) + f.toChart(f.uses.first.at(1))) *
                  0.5 +
              const CadVec3(0, 5),
        );
        expect(f.locate(p, 1e-7), Containment.inside);
        final n = f.normal(p);
        expect(n.dot(p - const CadVec3(40, 0)), greaterThan(0));
        expect(f.surface.distance(p + n * 0.5), closeTo(0.5, 1e-9));
        expect(f.surface.distance(p - n * 0.5), closeTo(-0.5, 1e-9));
        expectClose(f.fromChart(f.toChart(p)), p);
      }
      expect(s.locate(const CadVec3(40, 0, 5)), Containment.inside);
      expect(s.locate(const CadVec3(59, 6, 5)), Containment.outside);
      expect(s.seams, hasLength(4));
    });

    test('is cut and joined', () {
      final s = extrude(ellipse, 10), whole = volume(s);
      // Flat cuts across and along give lines and splines.
      final slab = boxSolid(
        30,
        40,
        4,
        frame: const Frame3(
          CadVec3(35, -20, 3),
          CadVec3(1, 0),
          CadVec3(0, 1),
          CadVec3.unitZ,
        ),
      );
      final slot = subtractSolids(s, slab), plug = intersectSolids(s, slab);
      expect(slot.problems(), isEmpty);
      expect(
        {for (final e in slot.edges) e.curve.runtimeType},
        {LineCurve, SplineCurve},
      );
      expect(volume(slot) + volume(plug), closeTo(whole, 1e-3 * whole));
      final back = uniteSolids(slot, plug);
      expectSolid(back, whole);
      // A round hole through the side.
      final pin = cylinderSolid(
        2,
        60,
        frame: const Frame3(
          CadVec3(37, -30, 5),
          CadVec3(1, 0),
          CadVec3(0, 0, -1),
          CadVec3(0, 1),
        ),
      );
      final drilled = subtractSolids(s, pin);
      expect(drilled.problems(), isEmpty);
      expect(
        volume(drilled) + volume(intersectSolids(s, pin)),
        closeTo(whole, 1e-3 * whole),
      );
      // Two with the same outline on top of each other, and one in the other.
      final upper = extrude(
        ellipse,
        5,
        frame: const Frame3(
          CadVec3(0, 0, 10),
          CadVec3(1, 0),
          CadVec3(0, 1),
          CadVec3.unitZ,
        ),
      );
      expectSolid(uniteSolids(s, upper), whole * 1.5);
      final post = extrude(mapLoop(ellipse, (p) => p * 0.5 + _shift), 20);
      expectSolid(uniteSolids(s, post), whole + volume(post) / 2);
    });

    test('lies flat for drawing views', () {
      final s = extrude(ellipse, 10);
      final side = faceOutlines(s, const CadVec3(1, 0.3));
      expect(side, hasLength(2));
      for (final o in side) {
        expect(o.curve, isA<LineCurve>());
        expect((o.points.last - o.points.first).length, closeTo(10, 1e-9));
      }
      expect(faceOutlines(s, CadVec3.unitZ), isEmpty);
    });
  });

  group('turned', () {
    test('all round and in part', () {
      final (moment, _) = loopMoments(blob);
      for (final a in [2 * pi, 4.0, 1.0, -1.0]) {
        expectSolid(
          revolve(blob, axisFrom: yAxis.$1, axisTo: yAxis.$2, angle: a),
          moment.abs() * a.abs(),
        );
      }
    });

    for (final sharp in [false, true]) {
      test(sharp ? 'to a sharp tip' : 'to a smooth end', () {
        final loop = nose(sharp: sharp);
        final (moment, _) = loopMoments(loop);
        final s = revolve(loop, axisFrom: yAxis.$1, axisTo: yAxis.$2);
        expectSolid(s, moment.abs() * 2 * pi);
        final faces = s.faces.where((f) => f.surface is TurnedSurface);
        expect(faces.map((f) => f.surface.tip != null).any((t) => t), sharp);
        for (final f in faces) {
          final p = pointsWithin(f);
          expectClose(f.fromChart(f.toChart(p)), p);
          final n = f.normal(p);
          expect(f.surface.distance(p + n * 0.1), closeTo(0.1, 1e-9));
          expect(s.locate(p - n * 0.1), Containment.inside);
          expect(s.locate(p + n * 0.1), Containment.outside);
        }
        final box = boxSolid(
          40,
          60,
          80,
          frame: const Frame3(
            CadVec3(3, -10, -40),
            CadVec3(1, 0),
            CadVec3(0, 1),
            CadVec3.unitZ,
          ),
        );
        final half = subtractSolids(s, box);
        expect(half.problems(), isEmpty);
        expect(
          volume(half) + volume(intersectSolids(s, box)),
          closeTo(volume(s), 1e-3 * volume(s)),
        );
      });
    }

    test('with both ends on the axis', () {
      final egg = only([
        through([(0, 0), (12, 10), (9, 25), (0, 30)]),
        line(0, 30, 0, 0),
      ]);
      expectSolid(
        revolve(egg, axisFrom: yAxis.$1, axisTo: yAxis.$2),
        loopMoments(egg).$1.abs() * 2 * pi,
      );
    });

    test('is cut square to the axis in circles', () {
      final s = revolve(ellipse, axisFrom: yAxis.$1, axisTo: yAxis.$2);
      final top = boxSolid(
        200,
        200,
        20,
        frame: const Frame3(
          CadVec3(-100, 5, 100),
          CadVec3(1, 0),
          CadVec3(0, 0, -1),
          CadVec3(0, 1),
        ),
      );
      final cut = subtractSolids(s, top);
      expect(cut.problems(), isEmpty);
      final rim = cut.edges.where(
        (e) => (e.start.point.y - 5).abs() < 1e-6 && e.curve is EllipseCurve,
      );
      expect(rim, isNotEmpty);
      for (final e in rim) {
        expect(
          CadVec3(e.middle.x, e.middle.z).length,
          anyOf(
            closeTo(40 + 20 * math.sqrt(0.75), 1e-6),
            closeTo(40 - 20 * math.sqrt(0.75), 1e-6),
          ),
        );
      }
    });

    test('refuses an outline that touches the axis on the way', () {
      final loop = only([
        through([(8, 0), (0, 10), (8, 20)]),
        line(8, 20, 20, 10),
        line(20, 10, 8, 0),
      ]);
      expect(
        () => revolve(loop, axisFrom: yAxis.$1, axisTo: yAxis.$2),
        throwsA(isA<SolidException>()),
      );
    });

    test('keeps a curve whose control points are across the axis', () {
      final loop = only([
        through([(8, 0), (0.5, 10), (8, 20)]),
        line(8, 20, 20, 10),
        line(20, 10, 8, 0),
      ]);
      expectSolid(
        revolve(loop, axisFrom: yAxis.$1, axisTo: yAxis.$2),
        loopMoments(loop).$1.abs() * 2 * pi,
      );
    });

    test('has outlines from any side', () {
      final s = revolve(ellipse, axisFrom: yAxis.$1, axisTo: yAxis.$2);
      for (final d in [
        const CadVec3(1, 0),
        const CadVec3(0, 1),
        const CadVec3(1, 0.4, 0.3),
      ]) {
        final all = faceOutlines(s, d);
        expect(all, isNotEmpty);
        for (final o in all) {
          for (final p in o.points) {
            expect(o.face.surface.distance(p).abs(), lessThan(1e-5));
            expect(
              o.face.surface.normal(p).dot(d.normalized()).abs(),
              lessThan(1e-4),
            );
          }
        }
      }
    });
  });

  test('swept along lines and arcs', () {
    final small = mapLoop(ellipse, (p) => (p - const CadVec3(40, 0)) * 0.2);
    final path = outlinePath(const [
      CadPolylineVertex(0, 0),
      CadPolylineVertex(40, 0),
      CadPolylineVertex(40, 30, bulge: 0.41421356237309503),
      CadPolylineVertex(20, 50),
    ]);
    final s = sweep(small, path);
    // The middle of the outline is on the path, mitres and all.
    expectSolid(s, pi * 8 * (40 + 30 + 10 * pi));
  });

  test('STEP files have the curves as they are', () {
    final s = extrude(blob, 10),
        t = revolve(ellipse, axisFrom: yAxis.$1, axisTo: yAxis.$2);
    final a = encodeStep([(name: 'a', solid: s)]);
    expect(a, contains('SURFACE_OF_LINEAR_EXTRUSION'));
    expect(a, contains("B_SPLINE_CURVE_WITH_KNOTS('',3,"));
    final b = encodeStep([(name: 'b', solid: t)]);
    expect(b, contains('SURFACE_OF_REVOLUTION'));
    expect(b, contains('RATIONAL_B_SPLINE_CURVE((1.0,0.7071'));
  });

  test('a feature keeps them, scaled and mirrored too', () {
    final f = SolidFeature(
      kind: SolidKind.extrusion,
      sizes: const {SolidSize.height: 10, SolidSize.taper: 0},
      outline: ellipse,
      holes: [circleLoop(40, 0, 3)],
    );
    expect(f.canSketch, isFalse);
    expect(f.volume, closeTo((200 * pi - 9 * pi) * 10, 1e-6));
    final again = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
    expect(jsonEncode(again.toJson()), jsonEncode(f.toJson()));
    expect(f.scaled(2).volume, closeTo(8 * f.volume, 1e-5));
    final m = f.mirrored(MirrorPlane(CadVec3.zero, const CadVec3(1, 0)));
    expectSolid(m.build(), f.volume);
    expect(m.build().bounds.center.x, closeTo(-40, 1e-6));
  });

  test('what can\'t have free curves says so', () {
    expect(
      () => extrude(ellipse, 5, taper: 0.1),
      throwsA(isA<SolidException>()),
    );
    expect(
      () => SheetMetalPart(outline: ellipse, thickness: 1),
      throwsA(isA<SheetMetalException>()),
    );
    expect(
      () => SheetMetalPart(
        outline: rectangleLoop(0, -30, 90, 60),
        holes: [ellipse],
        thickness: 1,
      ).mesh(),
      throwsA(isA<SheetMetalException>()),
    );
    final s = extrude(nose(), 10);
    final rim = s.edges.firstWhere((e) => e.curve is SplineCurve);
    expect(() => filletEdges(s, {rim}, 1), throwsA(isA<SolidException>()));
  });
}

const _shift = CadVec3(20, 0);

CadCircle circle(double x, double y, double r) =>
    CadCircle(props, center: CadVec3(x, y), radius: r);

/// A point in the middle of [f], give or take.
CadVec3 pointsWithin(SolidFace f) {
  var sum = CadVec3.zero, n = 0;
  for (final u in f.uses) {
    sum = sum + f.toChart(u.at(0.5));
    n++;
  }
  return f.fromChart(sum * (1 / n));
}
