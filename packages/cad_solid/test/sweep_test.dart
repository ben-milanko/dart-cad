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

Matcher refuses(String words) =>
    throwsA(isA<SolidException>().having((e) => e.message, 'message', words));

void main() {
  final square = rectangleLoop(-1, -1, 2, 2);
  final pipe = circleLoop(0, 0, 1), bore = [circleLoop(0, 0, 0.6)];
  final angle = [
    v(-1, -1),
    v(1, -1),
    v(1, -0.5),
    v(-0.5, -0.5),
    v(-0.5, 1),
    v(-1, 1),
  ];

  test('straight on is an extrusion', () {
    final s = sweep(
      pipe,
      linePath(const [CadVec3(1, 1), CadVec3(1, 1), CadVec3(1, 1, 5)]),
      holes: bore,
    );
    expect(volumeOf(s), closeTo(pi * 0.64 * 5, 0.05));
    expect(s.faces, hasLength(6));
  });

  test('a pipe with bends', () {
    final path = outlinePath([
      v(0, 0),
      v(10, 0, quarter),
      v(14, 4),
      v(14, 10, -quarter),
      v(16, 12),
    ]);
    final s = sweep(pipe, path, holes: bore);
    // What goes along the middle has the length of the path.
    expect(volumeOf(s), closeTo(pi * 0.64 * (16 + 2 * pi + pi), 0.2));
    expect(s.faces.map((f) => f.surface).whereType<TorusSurface>().length, 8);
    expect(s.locate(const CadVec3(14, 7, 0.8)), Containment.inside);
    expect(s.locate(const CadVec3(14, 7)), Containment.outside);
  });

  test('straight pieces are mitred', () {
    const path = [
      CadVec3(0, 0),
      CadVec3(10, 0),
      CadVec3(10, 8),
      CadVec3(10, 8, 9),
    ];
    final s = sweep(square, linePath(path));
    expect(volumeOf(s), closeTo(4 * 27, 1e-9));
    expect(s.faces, hasLength(2 + 8));
    expect(s.locate(const CadVec3(10.9, -0.9, 0)), Containment.inside);
    final round = sweep(pipe, linePath(path), holes: bore);
    expect(volumeOf(round), closeTo(pi * 0.64 * 27, 0.2));
    expect(
      round.edges.where(
        (e) => switch (e.curve) {
          EllipseCurve(:final isCircle) => !isCircle,
          _ => false,
        },
      ),
      hasLength(8),
    );
  });

  test('the outline keeps to its side of the path', () {
    // Off the path by 2, on the outside of the bend and on the inside.
    double at(double off) => volumeOf(
      sweep(
        rectangleLoop(off - 0.5, -0.5, 1, 1),
        outlinePath([v(0, 0), v(10, 0, quarter), v(15, 5)]),
        side: const CadVec3(0, 1),
      ),
    );
    expect(at(-2), closeTo(10 + 7 * pi / 2, 0.02));
    expect(at(2), closeTo(10 + 3 * pi / 2, 0.02));
    // Without twisting when the path leaves its plane.
    final s = sweep(square, [
      ...linePath(const [CadVec3(0, 0), CadVec3(10, 0)]),
      ...outlinePath(
        [v(0, 0, quarter), v(4, 4)],
        frame: const Frame3(
          CadVec3(10, 0),
          CadVec3(1, 0, 0),
          CadVec3(0, 0, 1),
          CadVec3(0, -1, 0),
        ),
      ),
    ], side: const CadVec3(0, 1));
    expect(volumeOf(s), closeTo(4 * (10 + 2 * pi), 0.05));
    expect(s.locate(const CadVec3(14.9, 0.9, 4)), Containment.boundary);
  });

  group('closed paths', () {
    test('make a frame, a ring and a track', () {
      final frame = sweep(
        angle,
        outlinePath(rectangleLoop(0, 0, 10, 8), closed: true),
      );
      expect(frame.faces, hasLength(3 + 12));
      expect(frame.lumps, hasLength(1));
      final ring = sweep(
        pipe,
        outlinePath(circleLoop(0, 0, 5), closed: true),
        holes: bore,
      );
      expect(volumeOf(ring), closeTo(pi * 0.64 * 10 * pi, 0.2));
      expect(ring.lumps.single.voids, hasLength(1));
      final track = sweep(
        square,
        outlinePath([v(0, 0), v(10, 0, 1), v(10, 6), v(0, 6, 1)], closed: true),
      );
      expect(volumeOf(track), closeTo(4 * (20 + 6 * pi), 0.2));
    });

    test('have to come back without a twist', () {
      const path = [
        CadVec3(0, 0),
        CadVec3(10, 0),
        CadVec3(10, 10),
        CadVec3(12, 14, 10),
        CadVec3(-3, 2, 7),
      ];
      expect(
        () => sweep(square, linePath(path, closed: true)),
        refuses('The path comes back to its start with the outline turned.'),
      );
    });
  });

  test('a three-quarter turn and a full one from one arc', () {
    PathPiece arc(double turn) => (
      curve: const EllipseCurve.circle(
        CadVec3.zero,
        CadVec3(1, 0, 0),
        CadVec3(0, 1, 0),
        5,
      ),
      from: 0.5,
      to: 0.5 + turn,
    );
    expect(
      volumeOf(sweep(square, [arc(1.5 * pi)])),
      closeTo(4 * 7.5 * pi, 0.1),
    );
    expect(volumeOf(sweep(square, [arc(2 * pi)])), closeTo(40 * pi, 0.1));
    expect(
      () => sweep(square, [arc(7)]),
      refuses('An arc of the path goes round twice.'),
    );
    expect(
      () => sweep(square, [arc(0)]),
      refuses('A piece of the path has no length.'),
    );
  });

  test('can be combined and exported', () {
    final rail = sweep(
      pipe,
      linePath(const [CadVec3(0, 0), CadVec3(10, 0), CadVec3(10, 8)]),
    );
    final block = boxSolid(
      4,
      4,
      4,
      frame: frameAt(const CadVec3(-2, -2, -2), CadVec3.unitZ),
    );
    final both = uniteSolids(rail, block);
    expect(volumeOf(both), closeTo(64 + pi * 16, 0.2));
    expect(encodeStep([(name: 'rail', solid: rail)]), contains('ELLIPSE('));
  });

  test('its volume is known without making it', () {
    // The angle's middle is off the path, so bends and corners count.
    final hole = [circleLoop(-0.75, -0.75, 0.1)];
    final curve = BSpline(
      3,
      const [0, 0, 0, 0, 1, 1, 1, 1],
      const [CadVec3(0, 0), CadVec3(9, 0, 2), CadVec3(9, 9), CadVec3(0, 9, 5)],
    );
    const coil = Coil(radius: 8, topRadius: 5, height: 9, turns: 1.3);
    for (final (name, path) in [
      (
        'corners',
        linePath(const [CadVec3(0, 0), CadVec3(9, 0), CadVec3(9, 5, 4)]),
      ),
      (
        'a frame',
        linePath(const [
          CadVec3(0, 0),
          CadVec3(9, 0),
          CadVec3(9, 7),
          CadVec3(0, 7),
        ], closed: true),
      ),
      ('bends', outlinePath([v(0, 0), v(6, 0, quarter), v(10, 4), v(10, 9)])),
      ('a ring', outlinePath(circleLoop(0, 0, 5), closed: true)),
      ('a free curve', splinePath(curve)),
      ('a helix', helixPath(coil.curve(Frame3.world))),
    ]) {
      final s = sweep(angle, path, holes: hole);
      final want = volumeOf(s);
      expect(
        sweepVolume(angle, path, holes: hole),
        closeTo(want, 1e-3 * want),
        reason: name,
      );
    }
  });

  group('refuses', () {
    test('bends that are too tight', () {
      const wide = 'The outline is too wide for a bend in the path.';
      expect(
        () => sweep(
          square,
          outlinePath([v(0, 0), v(10, 0, quarter), v(10.5, 0.5)]),
        ),
        refuses(wide),
      );
      expect(
        () => sweep(
          pipe,
          linePath(const [
            CadVec3(0, 0),
            CadVec3(10, 0),
            CadVec3(10, 1.5),
            CadVec3(0, 1.5),
          ]),
        ),
        refuses(wide),
      );
    });

    test('running into itself', () {
      expect(
        () => sweep(
          square,
          linePath(const [
            CadVec3(0, 0),
            CadVec3(10, 0),
            CadVec3(10, 5),
            CadVec3(5, 5),
            CadVec3(5, -8),
          ]),
        ),
        refuses('The sweep would run into itself.'),
      );
    });

    test('paths it cannot follow', () {
      void bad(List<PathPiece> path, String words) =>
          expect(() => sweep(square, path), refuses(words));
      bad(const [], 'A sweep needs a path.');
      bad([
        ...linePath(const [CadVec3(0, 0), CadVec3(9, 0)]),
        ...linePath(const [CadVec3(9, 1), CadVec3(9, 9)]),
      ], 'The path has a gap.');
      bad(
        linePath(const [CadVec3(0, 0), CadVec3(9, 0), CadVec3(4, 0)]),
        'The path turns back on itself.',
      );
      bad(
        outlinePath([v(0, 0), v(9, 0, 1), v(9, 9)]) +
            linePath(const [CadVec3(9, 9), CadVec3(9, 20)]),
        'A curve in the path has to run on smoothly from what is next to it.',
      );
      bad(
        const [
          (
            curve: EllipseCurve(
              CadVec3.zero,
              CadVec3(1, 0, 0),
              CadVec3(0, 1, 0),
              9,
              5,
            ),
            from: 0,
            to: 1,
          ),
        ],
        'A path can only have straight lines, arcs of circles, free curves '
        'and helixes.',
      );
    });
  });
}
