import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;
const props = CadEntityProps();

double volume(Solid s) =>
    meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60).volume;

void expectSolid(Solid s, double want) {
  expect(s.problems(), isEmpty);
  final m = meshSolid(s, tolerance: s.bounds.diagonal / 20000, angle: pi / 60);
  expect(m.isClosed, isTrue);
  expect(m.volume, closeTo(want, 1e-3 * want));
}

Matcher refuses(String words) => throwsA(
  isA<SolidException>().having((e) => e.message, 'message', contains(words)),
);

LoftSection at(double height, Loop outline) =>
    (outline: outline, height: height);

Loop square(double half) => rectangleLoop(-half, -half, 2 * half, 2 * half);

Loop ellipse(double long, double short) => outlinesOf([
  CadEllipse(
    props,
    center: CadVec3.zero,
    majorAxis: CadVec3(long, 0),
    ratio: short / long,
  ),
]).loops.single;

/// A closed curve through points about the middle, [by] times as large.
Loop blob([double by = 1]) => outlinesOf([
  CadSpline(
    props,
    degree: 3,
    closed: true,
    fitPoints: [
      for (final (i, r) in const [6.0, 5.0, 7.0, 5.5, 6.5, 5.0].indexed)
        CadVec3(by * r * math.cos(i * pi / 3), by * r * math.sin(i * pi / 3)),
    ],
  ),
]).loops.single;

/// A 12 x 8 plate with round corners.
final rounded = () {
  const q = 0.41421356237309503;
  return const [
    CadPolylineVertex(-4, -4),
    CadPolylineVertex(4, -4, bulge: q),
    CadPolylineVertex(6, -2),
    CadPolylineVertex(6, 2, bulge: q),
    CadPolylineVertex(4, 4),
    CadPolylineVertex(-4, 4, bulge: q),
    CadPolylineVertex(-6, 2),
    CadPolylineVertex(-6, -2, bulge: q),
  ];
}();

/// The integral of [f] from 0 to 1, exact up to the third power.
double integral(double Function(double t) f) {
  var sum = 0.0;
  for (var i = 0; i < 200; i++) {
    sum += f(i / 200) + 4 * f((i + 0.5) / 200) + f((i + 1) / 200);
  }
  return sum / 1200;
}

/// The sine of the largest angle at which stretches of a free surface meet
/// inside a face.
double crease(Solid s) {
  var out = 0.0;
  for (final t in s.faces.map((f) => f.surface).whereType<SplineSurface>()) {
    CadVec3 normal(double u, double v) {
      final p = t.at(u, v);
      return p.u.cross(p.v).normalized();
    }

    final wide = t.toU - t.fromU, tall = t.toV - t.fromV;
    for (var k = 0; k <= 10; k++) {
      final v = t.fromV + tall * k / 10, u = t.fromU + wide * k / 10;
      for (final x in t.stopsU.skip(1).take(t.stopsU.length - 2)) {
        final n = normal(x - 1e-8 * wide, v), m = normal(x + 1e-8 * wide, v);
        out = math.max(out, n.cross(m).length);
      }
      for (final y in t.stopsV.skip(1).take(t.stopsV.length - 2)) {
        final n = normal(u, y - 1e-8 * tall), m = normal(u, y + 1e-8 * tall);
        out = math.max(out, n.cross(m).length);
      }
    }
  }
  return out;
}

void main() {
  final frame = turnAbout(const CadVec3(1, 2, 3), const CadVec3(1, 1, 0), 0.7);
  final barrel = [
    at(0, circleLoop(0, 0, 2)),
    at(4, circleLoop(0, 0, 3)),
    at(8, circleLoop(0, 0, 2)),
  ];
  // How wide it is from 0 to 4, by hand: level in the middle, and without
  // curvature at the end.
  double wide(double t) => 2 + 1.5 * t - 0.5 * t * t * t;

  test('runs through its outlines without an edge between them', () {
    final s = loft(barrel, smooth: true, frame: frame);
    // Straight, it has twice as many sides.
    expect(loft(barrel).faces.length - 2, 2 * (s.faces.length - 2));
    // Beside the upright edges, which do go through it.
    final middle = frame.at(3 * math.cos(0.3), 3 * math.sin(0.3), 4);
    expect(s.edges.where((e) => e.distance(middle) < 1e-6), isEmpty);
    expect(
      loft(barrel, frame: frame).edges.where((e) => e.distance(middle) < 1e-6),
      isNotEmpty,
    );
    expectSolid(s, 8 * pi * integral((t) => math.pow(wide(t), 2).toDouble()));
    for (final (z, r) in [(0.0, 2.0), (2.0, wide(0.5)), (4.0, 3.0)]) {
      for (final a in [0.1, 2.0, 4.0]) {
        final x = r * math.cos(a), y = r * math.sin(a);
        expect(s.locate(frame.at(x, y, z)), Containment.boundary);
      }
    }
  });

  test('starts and ends straight up when asked', () {
    final two = [barrel[0], barrel[1]];
    double area(double t, double s) => math.pow(2 + s, 2).toDouble();
    final both = loft(two, smooth: true, upright: (true, true));
    expectSolid(
      both,
      4 * pi * integral((t) => area(t, 3 * t * t - 2 * t * t * t)),
    );
    // From one end only it is free at the other: no curvature there.
    double curve(double t) => 1.5 * t * t - 0.5 * t * t * t;
    expectSolid(
      loft(two, smooth: true, upright: (true, false)),
      4 * pi * integral((t) => area(t, curve(t))),
    );
    expectSolid(
      loft(two, smooth: true, upright: (false, true)),
      4 * pi * integral((t) => area(t, 1 - curve(1 - t))),
    );
    // Between two outlines, smooth alone is straight, and without smooth
    // there is nothing to be upright.
    for (final s in [
      loft(two, smooth: true),
      loft(two, upright: (true, true)),
    ]) {
      expect(s.faces.map((f) => f.surface), contains(isA<ConeSurface>()));
      expectSolid(s, 4 * pi / 3 * (4 + 9 + 6));
    }
  });

  test('has flat sides where it can', () {
    final s = loft([
      at(0, square(3)),
      at(5, square(3)),
      at(9, square(3)),
    ], smooth: true);
    expect(s.faces, hasLength(6));
    expect(s.faces.map((f) => f.surface), everyElement(isA<PlaneSurface>()));
    expect(volume(s), closeTo(36 * 9, 1e-9));
    final waist = loft([
      at(0, square(3)),
      at(5, square(2)),
      at(10, square(3)),
    ], smooth: true);
    expect(
      waist.faces.map((f) => f.surface).whereType<SplineSurface>(),
      hasLength(4),
    );
    expectSolid(
      waist,
      10 *
          integral((t) => 4 * math.pow(3 - 1.5 * t + 0.5 * t * t * t, 2) + 0.0),
    );
  });

  test('straight between outlines with free curves', () {
    // Every level of a loft between two of a shape is that shape.
    final area = loopArea(blob()).abs();
    final s = loft([at(0, blob()), at(6, blob(0.5))], frame: frame);
    expectSolid(s, area * 6 / 3 * (1 + 0.5 + 0.25));
    expectSolid(
      loft([at(0, ellipse(6, 3)), at(5, ellipse(6, 3))]),
      18 * pi * 5,
    );
    // Through three, with an edge at the one in the middle.
    final t = loft([at(0, blob()), at(4, blob(0.5)), at(8, blob())]);
    expectSolid(t, 2 * area * 4 / 3 * 1.75);
    expect(t.faces.length - 2, 2 * (s.faces.length - 2));
  });

  test('from one kind of outline to another', () {
    for (final smooth in [false, true]) {
      for (final (a, b, c) in [
        (rounded, ellipse(7, 4), circleLoop(1, 0, 5)),
        (square(4), blob(), rounded),
        (blob(), circleLoop(0, 0, 5), square(5)),
      ]) {
        final s = loft(
          [at(0, a), at(7, b), at(12, c)],
          smooth: smooth,
          upright: (true, false),
        );
        expect(s.problems(), isEmpty);
        expect(s.lumps, hasLength(1));
        final mesh = meshSolid(s);
        expect(mesh.isClosed, isTrue);
        // Its level at each outline is that outline.
        for (final (z, l) in [(0.0, a), (7.0, b), (12.0, c)]) {
          for (final p in flattenLoop(l)) {
            expect(s.locate(CadVec3(p.x, p.y, z)), Containment.boundary);
          }
        }
      }
    }
  });

  test('has no edges hidden inside its faces', () {
    // A curve whose two halves meet in direction only, not in pace.
    final uneven = [
      SplineVertex(
        BSpline(
          2,
          const [0, 0, 0, 0.3, 0.3, 1, 1, 1],
          const [
            CadVec3(-6, -4),
            CadVec3(-3, -6),
            CadVec3(0, -6),
            CadVec3(5, -6),
            CadVec3(6, -4),
          ],
          const [1, 0.8, 1, 0.6, 1],
        ),
      ),
      const CadPolylineVertex(6, -4),
      const CadPolylineVertex(5, 5),
      const CadPolylineVertex(-6, 4),
    ];
    final shapes = [
      rounded,
      ellipse(7, 4),
      circleLoop(1, 0, 5),
      blob(),
      uneven,
      const [
        CadPolylineVertex(-5, -5),
        CadPolylineVertex(5, -5, bulge: 0.5),
        CadPolylineVertex(5, 5),
        CadPolylineVertex(-5, 5, bulge: -0.2),
      ],
    ];
    for (final a in shapes) {
      for (final b in shapes) {
        for (final smooth in [false, true]) {
          final s = loft(
            [at(0, a), at(9, b)],
            smooth: smooth,
            upright: (true, true),
          );
          expect(crease(s), lessThan(1e-5));
        }
      }
    }
    final many = loft([
      for (final (i, l) in shapes.take(4).indexed) at(9.0 * i, l),
    ], smooth: true);
    expect(crease(many), lessThan(1e-5));
  });

  test('can be cut, joined, seen and written', () {
    final s = loft([
      at(0, rounded),
      at(7, ellipse(7, 4)),
      at(12, circleLoop(1, 0, 5)),
    ], smooth: true);
    final whole = volume(s);
    final half = boxSolid(
      40,
      40,
      40,
      frame: const Frame3(
        CadVec3(-20, -20, 5),
        CadVec3(1, 0),
        CadVec3(0, 1),
        CadVec3.unitZ,
      ),
    );
    final low = subtractSolids(s, half), high = intersectSolids(s, half);
    expect(volume(low) + volume(high), closeTo(whole, 1e-3 * whole));
    expectSolid(uniteSolids(low, high), whole);
    final pin = cylinderSolid(
      1.5,
      40,
      frame: frameAt(const CadVec3(-20, 0.3, 6), const CadVec3(1, 0.1)),
    );
    final drilled = subtractSolids(s, pin), plug = intersectSolids(s, pin);
    expect(drilled.problems(), isEmpty);
    expect(volume(drilled) + volume(plug), closeTo(whole, 1e-3 * whole));
    expect(faceOutlines(s, const CadVec3(1, 0.2, 0.1)), isNotEmpty);
    expect(
      encodeStep([(name: 'loft', solid: s)]),
      contains('B_SPLINE_SURFACE'),
    );
    final side = s.edges.firstWhere((e) => e.curve is SplineCurve);
    expect(() => filletEdges(s, {side}, 0.5), throwsA(isA<SolidException>()));
  });

  test('says what it can\'t do', () {
    final tip = [const CadPolylineVertex(0, 0)];
    expect(
      () => loft([barrel[0], barrel[1], at(9, tip)], smooth: true),
      refuses('can\'t come to a tip'),
    );
    expect(
      () => loft([at(0, blob()), at(9, tip)]),
      refuses('only come to a tip from straight sides'),
    );
    // An L into its mirror image, with a curve for one side of the L.
    final ell = outlinesOf([
      const CadPolyline(
        props,
        vertices: [
          CadPolylineVertex(-2, 2),
          CadPolylineVertex(-2, -2),
          CadPolylineVertex(2, -2),
          CadPolylineVertex(2, -1.8),
          CadPolylineVertex(-1.8, -1.8),
          CadPolylineVertex(-1.8, 2),
        ],
      ),
      const CadSpline(
        props,
        degree: 3,
        fitPoints: [CadVec3(-1.8, 2), CadVec3(-1.9, 2.1), CadVec3(-2, 2)],
      ),
    ]).loops.single;
    final other = mapLoop(ell, (p) => CadVec3(-p.x, -p.y));
    for (final smooth in [false, true]) {
      expect(
        () => loft(
          [at(0, ell), at(2, other)],
          smooth: smooth,
          upright: (true, true),
        ),
        refuses('would run into each other'),
      );
    }
  });

  test('a feature keeps it', () {
    final f = SolidFeature(
      kind: SolidKind.loft,
      sizes: const {},
      sections: [at(0, rounded), at(7, blob()), at(12, circleLoop(1, 0, 5))],
      smooth: true,
      upright: (true, false),
      position: const CadVec3(1, 2, 3),
      rotation: const CadVec3(0.2, 0.3, 0.4),
    );
    final s = f.build(), whole = volume(s);
    final straight = SolidFeature(
      kind: SolidKind.loft,
      sizes: const {},
      sections: f.sections,
    );
    expect(whole, isNot(closeTo(volume(straight.build()), 1)));
    expect(straight.toJson(), isNot(contains('smooth')));
    expect(straight.toJson(), isNot(contains('upright')));
    final again = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
    expect(jsonEncode(again.toJson()), jsonEncode(f.toJson()));
    expect(again.smooth, isTrue);
    expect(again.upright, (true, false));
    expectSolid(f.scaled(2).build(), 8 * whole);
    final plane = MirrorPlane(const CadVec3(1, 0, 2), const CadVec3(1, 2, 3));
    final m = f.mirrored(plane).build();
    expectSolid(m, whole);
    for (final v in s.vertices) {
      expect(m.locate(plane.point(v.point)), Containment.boundary);
    }
    for (final g in [
      f.copyWith(position: CadVec3.zero),
      f.moved(frame),
      f.withProblem('Too long'),
    ]) {
      expect((g.smooth, g.upright), (true, (true, false)));
    }
  });

  test('a feature can be given other sizes', () {
    const f = SolidFeature(kind: SolidKind.loft, sizes: {});
    final rail = BSpline(
      1,
      const [0, 0, 1, 1],
      const [CadVec3.zero, CadVec3(1, 2, 3)],
    );
    const coil = Coil(radius: 5, height: 20, turns: 3);
    final g = f.copyWith(
      smooth: true,
      upright: (false, true),
      lean: const CadVec3(0.5, 0),
      rail: rail,
      coil: coil,
    );
    expect((g.smooth, g.upright), (true, (false, true)));
    expect((g.lean.x, g.rail, g.coil), (0.5, rail, coil));
    final h = g.copyWith(smooth: false);
    expect((h.smooth, h.upright, h.coil), (false, (false, true), coil));
  });
}
