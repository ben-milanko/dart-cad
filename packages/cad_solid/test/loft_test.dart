import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

/// The bulge of a quarter turn.
const quarter = 0.41421356237309503;

double volumeOf(Solid s) {
  expect(s.problems(), isEmpty);
  final mesh = meshSolid(s, tolerance: 1e-4 * s.bounds.diagonal, angle: 0.04);
  expect(mesh.isClosed, isTrue);
  return mesh.volume;
}

CadPolylineVertex v(double x, double y, [double bulge = 0]) =>
    CadPolylineVertex(x, y, bulge: bulge);

LoftSection at(double height, Loop outline) =>
    (outline: outline, height: height);

/// A polygon with corners at [r] from a point, the first at [start] radians.
Loop polygon(int n, double r, [double start = 0]) => [
  for (var i = 0; i < n; i++)
    v(
      r * math.cos(start + 2 * pi * i / n),
      r * math.sin(start + 2 * pi * i / n),
    ),
];

Matcher refuses(String words) =>
    throwsA(isA<SolidException>().having((e) => e.message, 'message', words));

void main() {
  final square = rectangleLoop(-2, -2, 4, 4);
  final circle = circleLoop(0, 0, 1.5);
  Iterable<LoftSurface> twisted(Solid s) =>
      s.faces.map((f) => f.surface).whereType<LoftSurface>();

  test('flat and round where the outlines allow it', () {
    final frustum = loft([at(0, square), at(3, rectangleLoop(-1, -1, 2, 2))]);
    expect(volumeOf(frustum), closeTo(16 + 4 + 8, 1e-9));
    expect(twisted(frustum), isEmpty);
    final cone = loft([at(0, circle), at(2, circleLoop(0, 0, 0.5))]);
    expect(cone.faces, hasLength(4));
    expect(volumeOf(cone), closeTo(pi * 2 / 3 * (2.25 + 0.25 + 0.75), 0.01));
    final post = loft([at(1, circle), at(3, circle)]);
    expect(
      post.faces.map((f) => f.surface).whereType<CylinderSurface>(),
      hasLength(2),
    );
    expect(volumeOf(post), closeTo(4.5 * pi, 0.01));
    expect(post.locate(const CadVec3(0, 0, 1)), Containment.boundary);
    // A slot in the side stays round.
    final notched = [
      v(-2, -2),
      v(2, -2),
      v(2, 2),
      v(1, 2, -1),
      v(-1, 2),
      v(-2, 2),
    ];
    final bar = loft([at(0, notched), at(5, notched)]);
    expect(volumeOf(bar), closeTo(5 * (16 - pi / 2), 0.01));
  });

  test('to a tip', () {
    final pyramid = loft([
      at(0, square),
      at(6, [v(1, 1)]),
    ]);
    expect(pyramid.vertices, hasLength(5));
    expect(volumeOf(pyramid), closeTo(32, 1e-9));
    final spindle = loft([
      at(0, [v(0, 0)]),
      at(3, circle),
      at(5, [v(0, 0)]),
    ]);
    expect(volumeOf(spindle), closeTo(pi * 2.25 * 5 / 3, 0.01));
    expect(
      () => loft([
        at(0, circle),
        at(3, [v(1, 0)]),
      ]),
      refuses(
        'A loft can only come to a tip from straight sides, or from arcs '
        'whose centre it is above.',
      ),
    );
  });

  test('from square to round', () {
    final s = loft([at(0, square), at(4, circle)]);
    expect(s.faces, hasLength(6));
    expect(twisted(s), hasLength(4));
    // Halfway, by hand: each side is the mean of a line and a quarter
    // circle, both walked at the pace of a rational curve.
    expect(volumeOf(s), closeTo(45.0960, 0.02));
    expect(s.locate(const CadVec3(1.7, 1.7, 0.1)), Containment.inside);
    expect(s.locate(const CadVec3(1.7, 1.7, 2)), Containment.outside);
    expect(s.locate(const CadVec3(1.75, 0, 2)), Containment.boundary);
    // Turned over and somewhere else.
    final m = frameAt(const CadVec3(5, 6, 7), const CadVec3(1, -2, -3));
    final t = loft([at(0, circle), at(4, square)], frame: m);
    expect(volumeOf(t), closeTo(45.0960, 0.02));
    expect(volumeOf(s.moved(m)), closeTo(45.0960, 0.02));
    expect(t.locate(m.at(1.75, 0, 2)), Containment.boundary);
  });

  test('a slanted pipe and a twisted square', () {
    // Slices of a slanted cylinder are all the same circle.
    final pipe = loft([at(0, circle), at(4, circleLoop(1, 2, 1.5))]);
    expect(volumeOf(pipe), closeTo(9 * pi, 0.02));
    expect(twisted(pipe), hasLength(4));
    // Slices of the other are squares whose half diagonal is a + bi turned
    // evenly from 1 to e^(i / 2).
    final twist = loft([at(0, polygon(4, 1)), at(3, polygon(4, 1, 0.5))]);
    expect(volumeOf(twist), closeTo(3 * 2 * (2 + math.cos(0.5)) / 3, 1e-3));
  });

  test('outlines with other numbers of corners', () {
    final s = loft([at(0, polygon(3, 2)), at(3, polygon(6, 2))]);
    expect(s.faces, hasLength(8));
    final t = loft([at(0, polygon(6, 2)), at(3, polygon(3, 2))]);
    // The three alternating radii grow linearly from 1 to 2, the
    // others stay at 2. Integrate that hexagon's area over height 3.
    // Different triangulations approximate the ruled surfaces differently.
    for (final solid in [s, t]) {
      expect(volumeOf(solid), closeTo(13.5 * math.sqrt(3), 0.001));
    }
    // Two half circles are divided to go with a square, and a letter D
    // before a circle.
    final slot = [v(-2, -1), v(2, -1, 1), v(2, 1), v(-2, 1, 1)];
    expect(volumeOf(loft([at(0, slot), at(2, square)])), greaterThan(20));
    final dee = [v(0, -2, 1), v(0, 2)];
    final d = loft([at(0, dee), at(2, circle)]);
    expect(d.faces, hasLength(5));
    expect(volumeOf(d), inInclusiveRange(2 * 2 * pi * 0.9, 2 * 2.25 * pi));
    final lens = [v(-2, 0, 0.4), v(2, 0, 0.4)];
    expect(loft([at(0, lens), at(2, circle)]).faces, hasLength(6));
  });

  test('through several outlines', () {
    final s = loft([at(0, circle), at(2, circleLoop(0, 0, 2)), at(3, circle)]);
    expect(volumeOf(s), closeTo(pi * (2.25 + 4 + 3), 0.02));
    final t = loft([
      at(0, circle),
      at(3, square),
      at(5, polygon(6, 2.2)),
      at(7, [v(0, 0)]),
    ]);
    expect(t.lumps, hasLength(1));
    expect(t.faces, hasLength(1 + 3 * 6));
    expect(volumeOf(t), greaterThan(45));
  });

  test('a duct, holes through it and STEP', () {
    final outside = loft([at(0, square), at(4, circle)]);
    final inside = loft([
      at(0, rectangleLoop(-1.8, -1.8, 3.6, 3.6)),
      at(4, circleLoop(0, 0, 1.3)),
    ]);
    final duct = subtractSolids(outside, inside);
    final v0 = volumeOf(outside), v1 = volumeOf(inside);
    expect(volumeOf(duct), closeTo(v0 - v1, 0.02));
    final drill = cylinderSolid(
      0.4,
      10,
      frame: frameAt(const CadVec3(-5, 0.1, 2), const CadVec3(1, 0)),
    );
    final drilled = subtractSolids(outside, drill);
    final plug = intersectSolids(outside, drill);
    expect(volumeOf(drilled) + volumeOf(plug), closeTo(v0, 0.02));
    // Cut in two and put back together, the sides are whole again.
    final half = boxSolid(
      9,
      9,
      9,
      frame: frameAt(const CadVec3(-4, -4, 1.7), CadVec3.unitZ),
    );
    final whole = uniteSolids(
      subtractSolids(outside, half),
      intersectSolids(outside, half),
    );
    expect(volumeOf(whole), closeTo(v0, 0.02));
    expect(whole.faces, hasLength(6));
    final step = encodeStep([(name: 'duct', solid: duct)]);
    expect('RATIONAL_B_SPLINE_SURFACE('.allMatches(step), hasLength(8));
  });

  test('edges that end at its twisted sides', () {
    final s = loft([
      at(0, square),
      at(4, [v(-2, -1), v(2, -1), v(1, 2), v(-1, 1)]),
    ]);
    SolidEdge edge(Solid s, CadVec3 p) =>
        s.edges.firstWhere((e) => e.distance(p) < 1e-9);
    // The outer ones can be rounded, as Open CASCADE does it.
    final round = filletEdges(s, [edge(s, const CadVec3(0, -2))], 0.2);
    expect(volumeOf(s) - volumeOf(round), closeTo(0.05966, 1e-3));
    // In a step cut across, the twisted sides are in the way.
    final step = subtractSolids(
      s,
      boxSolid(
        9,
        2,
        9,
        frame: frameAt(const CadVec3(-4, -3, 2), CadVec3.unitZ),
      ),
    );
    expect(
      () => filletEdges(step, [edge(step, const CadVec3(0, -1, 2))], 0.2),
      refuses(
        'An inner edge that ends at a twisted side of a loft cannot be blended.',
      ),
    );
    // Nor can the edges of the twisted sides themselves.
    expect(
      () => filletEdges(s, [edge(s, const CadVec3(-2, 0))], 0.2),
      throwsA(isA<SolidException>()),
    );
  });

  group('refuses', () {
    test('sections that make no sense', () {
      expect(
        () => loft([at(0, square)]),
        refuses('A loft needs two outlines or more.'),
      );
      expect(
        () => loft([at(0, square), at(0, circle)]),
        refuses('Each outline of a loft must be above the one before.'),
      );
      expect(
        () => loft([
          at(0, square),
          at(1, [v(0, 0)]),
          at(2, square),
        ]),
        refuses('An outline encloses no area.'),
      );
      expect(
        () => loft([
          at(0, [v(0, 0)]),
          at(1, [v(0, 0)]),
        ]),
        refuses('A loft needs an outline between its points.'),
      );
    });

    test('sides that would cross', () {
      // An L into its mirror image, whose slices fold over.
      final ell = [
        v(-2, -2),
        v(2, -2),
        v(2, -1.8),
        v(-1.8, -1.8),
        v(-1.8, 2),
        v(-2, 2),
      ];
      final other = [for (final p in ell) v(-p.x, -p.y)];
      expect(
        () => loft([at(0, ell), at(2, other)]),
        refuses(
          'The sides of the loft would run into each other. An outline in '
          'between may help.',
        ),
      );
    });
  });
}
