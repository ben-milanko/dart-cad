import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:cad_solid/src/surface_crossing.dart';
import 'package:test/test.dart';

const pi = math.pi;
const alongX = CadVec3(1, 0, 0), alongY = CadVec3(0, 1, 0);

Frame3 at(
  double x,
  double y,
  double z, {
  CadVec3 up = CadVec3.unitZ,
  CadVec3? side,
}) => frameAt(CadVec3(x, y, z), up, side);

final box = boxSolid(10, 10, 10);

double volumeOf(Solid s) {
  if (s.isEmpty) return 0;
  expect(s.problems(), isEmpty);
  final size = s.bounds.diagonal;
  final coarse = meshSolid(s, tolerance: 2e-4 * size, angle: 0.12);
  expect(coarse.isClosed, isTrue);
  return coarse.volume;
}

/// Combines [a] and [b] in every way and checks the volumes against that of
/// their [common] part.
({Solid union, Solid difference, Solid common}) check(
  Solid a,
  Solid b, {
  double? common,
}) {
  final r = (
    union: uniteSolids(a, b),
    difference: subtractSolids(a, b),
    common: intersectSolids(a, b),
  );
  final va = volumeOf(a), vb = volumeOf(b), v = volumeOf(r.common);
  final slack = 4e-3 * (va + vb);
  if (common != null) expect(v, closeTo(common, slack));
  expect(volumeOf(r.union), closeTo(va + vb - v, slack));
  expect(volumeOf(r.difference), closeTo(va - v, slack));
  return r;
}

/// A random solid, with sizes and places on whole numbers if [whole] so
/// that faces, edges and corners often coincide.
Solid randomSolid(math.Random r, {required bool whole}) {
  double n(double lo, double hi) {
    final v = lo + r.nextDouble() * (hi - lo);
    return whole ? v.roundToDouble() : v;
  }

  const axes = [
    alongX,
    alongY,
    CadVec3.unitZ,
    CadVec3(-1, 0, 0),
    CadVec3(1, 1, 0),
    CadVec3(0, 1, 1),
  ];
  final f = whole
      ? at(n(-3, 3), n(-3, 3), n(-3, 3), up: axes[r.nextInt(axes.length)])
      : at(
          n(-3, 3),
          n(-3, 3),
          n(-3, 3),
          up: CadVec3(r.nextDouble(), r.nextDouble() - 0.5, r.nextDouble()),
          side: CadVec3(r.nextDouble(), 1, r.nextDouble()),
        );
  return switch (r.nextInt(6)) {
    0 => boxSolid(n(1, 6), n(1, 6), n(1, 6), frame: f),
    1 => cylinderSolid(n(1, 3), n(2, 8), frame: f),
    2 => coneSolid(n(2, 4), n(2, 6), frame: f),
    3 => sphereSolid(n(1, 4), frame: f),
    4 => torusSolid(n(2, 4), whole ? 1 : n(0.5, 1.5), frame: f),
    _ => wedgeSolid(n(1, 6), n(1, 6), n(1, 6), frame: f),
  };
}

void main() {
  group('boxes', () {
    test('overlapping corners', () {
      final r = check(
        box,
        boxSolid(10, 10, 10, frame: at(5, 5, 5)),
        common: 125,
      );
      expect(r.union.faces, hasLength(12));
      expect(r.difference.faces, hasLength(9));
      expect(r.common.faces, hasLength(6));
    });

    test('at an angle', () {
      final tilted = boxSolid(
        8,
        8,
        20,
        frame: at(0.3, 0.2, 0.1, up: const CadVec3(1, 2, 5), side: alongX),
      );
      check(box, tilted);
    });

    test('exactly the same', () {
      final r = check(box, boxSolid(10, 10, 10), common: 1000);
      expect(r.difference.isEmpty, isTrue);
      expect(r.union.faces, hasLength(6));
    });

    test('touching faces join into one', () {
      final r = check(
        box,
        boxSolid(10, 10, 10, frame: at(10, 0, 0)),
        common: 0,
      );
      expect(r.union.faces, hasLength(6));
      expect(r.union.edges, hasLength(12));
      expect(r.common.isEmpty, isTrue);
      final shifted = boxSolid(10, 10, 10, frame: at(10, 3, 4));
      expect(check(box, shifted, common: 0).union.faces, hasLength(12));
      final onTop = boxSolid(4, 4, 4, frame: at(3, 3, 10));
      expect(check(box, onTop, common: 0).union.faces, hasLength(11));
    });

    test('flush with a corner', () {
      final r = check(box, boxSolid(4, 4, 4), common: 64);
      expect(r.union.faces, hasLength(6));
      expect(r.difference.faces, hasLength(9));
    });

    test('touching along an edge or at a corner stay two lumps', () {
      for (final z in [0.0, 10.0]) {
        final r = check(
          box,
          boxSolid(10, 10, 10, frame: at(10, 10, z)),
          common: 0,
        );
        expect(r.union.lumps, hasLength(2));
        expect(r.difference.faces, hasLength(6));
      }
    });

    test('an edge resting on a face', () {
      final roof = boxSolid(
        2,
        2,
        4,
        frame: at(5, 3, 10, up: alongY, side: const CadVec3(-1, 0, 1)),
      );
      final r = check(box, roof, common: 0);
      expect(r.union.lumps, hasLength(2));
    });

    test('apart', () {
      final far = boxSolid(1, 1, 1, frame: at(50, 0, 0));
      final r = check(box, far, common: 0);
      expect(r.union.lumps, hasLength(2));
      expect(r.difference, same(box));
    });

    test('one inside the other leaves a void', () {
      final r = check(box, boxSolid(4, 4, 4, frame: at(3, 3, 3)), common: 64);
      expect(r.union.faces, hasLength(6));
      final lump = r.difference.lumps.single;
      expect(lump.voids.single.faces, hasLength(6));
      // Filled up again, by a plug within the void.
      final again = uniteSolids(
        r.difference,
        boxSolid(4, 4, 4, frame: at(3, 3, 3)),
      );
      expect(again.lumps.single.voids, isEmpty);
      expect(volumeOf(again), closeTo(1000, 1e-6));
      final ball = uniteSolids(
        r.difference,
        sphereSolid(1, frame: at(5, 5, 5)),
      );
      expect(ball.lumps, hasLength(2));
    });

    test('a slot, a tunnel and a cut in two', () {
      final tunnel = boxSolid(4, 4, 20, frame: at(3, 3, -5));
      expect(check(box, tunnel, common: 160).difference.faces, hasLength(10));
      final slot = boxSolid(4, 20, 20, frame: at(3, -5, 5));
      expect(check(box, slot, common: 200).difference.faces, hasLength(10));
      final wall = boxSolid(4, 20, 20, frame: at(3, -5, -5));
      expect(check(box, wall, common: 400).difference.lumps, hasLength(2));
    });
  });

  group('nearly touching or parallel', () {
    test('a gap below the tolerance is closed, a wider one stays', () {
      Solid beside(double gap) =>
          boxSolid(10, 10, 10, frame: at(10 + gap, 0, 0));
      expect(uniteSolids(box, beside(1e-8)).lumps, hasLength(1));
      for (final gap in [3.2e-6, 8e-6, 1e-4]) {
        expect(uniteSolids(box, beside(gap)).lumps, hasLength(2));
      }
    });

    test('planes at a very small angle', () {
      for (final lean in [1e-7, 1e-6, 1e-5, 1e-4, 1e-3]) {
        final lid = boxSolid(
          20,
          20,
          10,
          frame: at(-5, -5, 9.99, up: CadVec3(lean, 0, 1), side: alongX),
        );
        check(box, lid);
      }
    });

    test('equal cylinders a hair apart are refused or right', () {
      final a = cylinderSolid(3, 10);
      for (final off in [1e-9, 1e-5, 1e-4, 1e-3, 1e-2]) {
        try {
          check(a, cylinderSolid(3, 10, frame: at(off, 0, 5)));
        } on SolidException catch (e) {
          expect(e.message, isNotEmpty);
        }
      }
    });

    test('a face too close to the tip of a cone is refused', () {
      final cone = coneSolid(0.5, 10);
      expect(
        () => subtractSolids(cone, boxSolid(9, 9, 9, frame: at(1.5e-6, -4, 5))),
        throwsA(isA<SolidException>()),
      );
    });
  });

  group('holes', () {
    test('through, blind, on an edge and on a corner', () {
      final r = check(
        box,
        cylinderSolid(3, 20, frame: at(5, 5, -5)),
        common: 90 * pi,
      );
      expect(r.difference.faces, hasLength(8));
      check(box, cylinderSolid(3, 5, frame: at(5, 5, 5)), common: 45 * pi);
      check(box, cylinderSolid(3, 20, frame: at(10, 5, -5)), common: 45 * pi);
      check(
        box,
        cylinderSolid(3, 20, frame: at(10, 10, -5)),
        common: 22.5 * pi,
      );
      check(
        box,
        cylinderSolid(2, 30, frame: at(2, 3, -8, up: const CadVec3(1, 1, 4))),
      );
      check(
        box,
        coneSolid(2, 3, topRadius: 5, frame: at(5, 5, 7)),
        common: pi * 39,
      );
    });

    test('a cylinder that just fits', () {
      final r = check(
        box,
        cylinderSolid(5, 20, frame: at(5, 5, -5)),
        common: 250 * pi,
      );
      // Touching two sides exactly at the halves' seams parts the corners.
      expect(r.difference.lumps, hasLength(2));
    });

    test('a rounded end is smooth', () {
      final r = check(
        box,
        cylinderSolid(5, 10, frame: at(10, 5, 0)),
        common: 125 * pi,
      );
      expect(r.union.faces, hasLength(6));
    });

    test('a cylinder lying against a face', () {
      final r = check(
        box,
        cylinderSolid(3, 6, frame: at(2, 5, 13, up: alongX)),
        common: 0,
      );
      expect(r.difference.faces, hasLength(6));
    });
  });

  group('round solids', () {
    test('spheres and boxes', () {
      const ball = 256 * pi / 3;
      check(box, sphereSolid(4, frame: at(10, 10, 10)), common: ball / 8);
      check(box, sphereSolid(4, frame: at(5, 5, 10)), common: ball / 2);
      check(box, sphereSolid(4, frame: at(5, 5, 5)), common: ball);
      // Touching all six sides from inside.
      check(box, sphereSolid(5, frame: at(5, 5, 5)), common: 500 * pi / 3);
      check(
        box,
        sphereSolid(5.3, frame: at(5, 5, 5, up: const CadVec3(1, 2, 3))),
      );
      check(box, sphereSolid(3, frame: at(5, 5, 13)), common: 0);
    });

    test('two spheres', () {
      final a = sphereSolid(5);
      final d = math.sqrt(21);
      check(
        a,
        sphereSolid(4, frame: at(4, 1, 2)),
        common: pi * math.pow(9 - d, 2) * (21 + 18 * d - 3) / (12 * d),
      );
      // The same ball with its seam elsewhere.
      final turned = sphereSolid(5, frame: at(0, 0, 0, up: alongX));
      final r = check(a, turned, common: 500 * pi / 3);
      expect(r.difference.isEmpty, isTrue);
      check(a, sphereSolid(3, frame: at(8, 0, 0)), common: 0);
    });

    test('equal pipes crossing', () {
      final a = cylinderSolid(3, 20, frame: at(0, 0, -10));
      final cross = cylinderSolid(3, 20, frame: at(-10, 0, 0, up: alongX));
      final r = check(a, cross, common: 144);
      expect(
        r.common.edges.map((e) => e.curve).whereType<EllipseCurve>(),
        hasLength(4),
      );
      check(a, cylinderSolid(3, 10, frame: at(0, 0, 0, up: alongX)));
      check(
        a,
        cylinderSolid(
          3,
          30,
          frame: at(-10, 0, -10, up: const CadVec3(1, 0, 1)),
        ),
      );
    });

    test('pipes of different sizes', () {
      final a = cylinderSolid(3, 20, frame: at(0, 0, -10));
      // Through the middle, off to the side, and touching inside, where the
      // curve crosses itself.
      for (final (r, y) in [(2.0, 0.0), (2.0, 2.0), (2.0, 1.0), (2.999, 0.0)]) {
        check(a, cylinderSolid(r, 20, frame: at(-10, y, 0, up: alongX)));
      }
      check(a, cylinderSolid(3, 10, frame: at(3, 1, 2)));
    });

    test('on one axis', () {
      final a = cylinderSolid(3, 10);
      final stacked = check(
        a,
        cylinderSolid(3, 10, frame: at(0, 0, 10)),
        common: 0,
      );
      expect(stacked.union.faces, hasLength(4));
      expect(stacked.union.edges, hasLength(6));
      check(
        a,
        cylinderSolid(3, 10, frame: at(0, 0, 5, side: const CadVec3(1, 0.7))),
        common: 45 * pi,
      );
      check(
        a,
        cylinderSolid(3, 10, frame: at(0, 0, 13, up: const CadVec3(0, 0, -1))),
        common: 63 * pi,
      );
      check(a, cylinderSolid(2, 10), common: 40 * pi);
      check(a, cylinderSolid(2, 10, frame: at(0, 0, 10)), common: 0);
      check(sphereSolid(5), cylinderSolid(2, 20, frame: at(0, 0, -10)));
      check(
        coneSolid(5, 10),
        coneSolid(5, 10, frame: at(0, 0, 14, up: const CadVec3(0, 0, -1))),
      );
    });

    test('cones cut every way', () {
      final cone = coneSolid(6, 10);
      final half = check(
        cone,
        boxSolid(20, 20, 20, frame: at(0, -10, -5)),
        common: 60 * pi,
      );
      expect(half.common.faces, hasLength(3));
      check(cone, boxSolid(20, 20, 4, frame: at(-10, -10, 8)));
      check(cone, boxSolid(20, 20, 20, frame: at(2, -10, -5)));
      check(
        cone,
        boxSolid(
          30,
          30,
          20,
          frame: at(-3, -15, 6, up: const CadVec3(-1, 0, 3), side: alongX),
        ),
      );
      check(cone, cylinderSolid(2, 30, frame: at(-15, 0, 3, up: alongX)));
      check(cone, coneSolid(6, 10, frame: at(3, 1, 1)));
      // The tip exactly on a cylinder and on a slanted face.
      check(cone, cylinderSolid(2, 20, frame: at(2, 0, 0)));
      check(
        cone,
        boxSolid(30, 30, 20, frame: at(0, 0, 10, up: const CadVec3(2, 0, 1))),
      );
    });

    test('rings', () {
      final ring = torusSolid(6, 2);
      const all = 48 * pi * pi;
      check(
        ring,
        boxSolid(20, 20, 20, frame: at(-10, -10, 0)),
        common: all / 2,
      );
      check(ring, boxSolid(20, 20, 20, frame: at(0, 0, 0)), common: all / 8);
      check(ring, cylinderSolid(6, 10, frame: at(0, 0, -5)));
      check(ring, sphereSolid(3, frame: at(6, 1, 1)));
      check(ring, torusSolid(6, 2, frame: at(3, 0, 0, up: alongY)));
      // Through the inside of the tube's narrowest ring, where the cut is a
      // figure of eight.
      check(ring, boxSolid(20, 20, 20, frame: at(4, -10, -10)));
      check(
        cylinderSolid(6, 10, frame: at(0, 0, -5)),
        torusSolid(6, 1),
        common: 6 * pi * pi - 4 * pi / 3,
      );
    });

    test('a cylinder through a sphere touching it inside', () {
      // Viviani's curve, for which the common volume is known.
      check(
        sphereSolid(4),
        cylinderSolid(2, 20, frame: at(2, 0, -10)),
        common: 2 * 64 * (3 * pi - 4) / 9,
      );
    });
  });

  test('empty solids', () {
    final none = Solid.empty;
    expect(uniteSolids(none, box), same(box));
    expect(uniteSolids(box, none), same(box));
    expect(subtractSolids(box, none), same(box));
    expect(subtractSolids(none, box).isEmpty, isTrue);
    expect(intersectSolids(box, none).isEmpty, isTrue);
  });

  test('a part made in many steps', () {
    // A flanged bearing housing.
    var part = uniteSolids(
      boxSolid(60, 40, 8),
      boxSolid(20, 40, 30, frame: at(20, 0, 0)),
    );
    part = uniteSolids(
      part,
      cylinderSolid(10, 40, frame: at(30, 0, 30, up: alongY)),
    );
    part = subtractSolids(
      part,
      cylinderSolid(6, 60, frame: at(30, -10, 30, up: alongY)),
    );
    for (final (x, y) in [
      (10.0, 10.0),
      (10.0, 30.0),
      (50.0, 10.0),
      (50.0, 30.0),
    ]) {
      part = subtractSolids(part, cylinderSolid(3, 20, frame: at(x, y, -5)));
      part = subtractSolids(
        part,
        coneSolid(3, 3, topRadius: 6, frame: at(x, y, 5)),
      );
    }
    const volume =
        60 * 40 * 8 +
        20 * 40 * 22 +
        50 * pi * 40 -
        36 * pi * 40 -
        4 * (9 * pi * 5 + pi * (9 + 18 + 36));
    expect(volumeOf(part), closeTo(volume, 1e-3 * volume));
    expect(part.lumps, hasLength(1));
    // Sides and top of the plate, the block and the bearing.
    expect(part.faces.length, lessThan(35));
    expect(
      encodeStep([(name: 'housing', solid: part)]),
      contains('CONICAL_SURFACE'),
    );
  });

  test('faces that just graze', () {
    // A dent far smaller than any face, somewhere in the middle of one.
    for (final depth in [1e-2, 1e-3, 1e-4]) {
      final ball = sphereSolid(3);
      final n = const CadVec3(0.3, 0.8, -0.4).normalized();
      final rod = cylinderSolid(
        2,
        6,
        frame: frameAt(
          n * (5 - depth) - n.cross(alongX).normalized() * 3,
          n.cross(alongX),
        ),
      );
      final common = intersectSolids(ball, rod);
      expect(
        common.locate(n * (3 - depth / 2), tolerance: depth / 100),
        Containment.inside,
      );
      final dented = subtractSolids(ball, rod);
      expect(
        dented.locate(n * (3 - depth / 2), tolerance: depth / 100),
        Containment.outside,
      );
    }
  });

  group('random pairs hold what they should', () {
    for (final whole in [true, false]) {
      test(whole ? 'on whole numbers' : 'anywhere', () {
        var refused = 0;
        const count = 60;
        for (var seed = 0; seed < count; seed++) {
          final r = math.Random(seed);
          final a = randomSolid(r, whole: whole);
          final b = randomSolid(r, whole: whole);
          final hull = Box3()
            ..addBox(a.bounds)
            ..addBox(b.bounds);
          final d = hull.hi - hull.lo;
          for (final op in SolidOperation.values) {
            final Solid c;
            try {
              c = combineSolids(a, b, op);
            } on SolidException {
              refused++;
              continue;
            }
            expect(c.problems(), isEmpty, reason: 'seed $seed $op');
            for (var i = 0; i < 25; i++) {
              final p =
                  hull.lo +
                  CadVec3(
                    d.x * r.nextDouble(),
                    d.y * r.nextDouble(),
                    d.z * r.nextDouble(),
                  );
              final u = a.locate(p), v = b.locate(p), w = c.locate(p);
              if ([u, v, w].contains(Containment.boundary)) continue;
              final x = u == Containment.inside, y = v == Containment.inside;
              expect(w == Containment.inside, switch (op) {
                SolidOperation.union => x || y,
                SolidOperation.subtract => x && !y,
                SolidOperation.intersect => x && y,
              }, reason: 'seed $seed $op at $p');
            }
          }
        }
        expect(refused, lessThanOrEqualTo(3));
      });
    }
  });

  test('crossings that only touch are left out', () {
    List<Curve3> curves(SolidFace f, SolidFace g) =>
        crossFaces(f, g, 1e-6).curves;
    final side = cylinderSolid(
      3,
      10,
    ).faces.firstWhere((f) => f.surface is CylinderSurface);
    final top = boxSolid(
      9,
      9,
      9,
      frame: at(3, -4, 0),
    ).faces.firstWhere((f) => (f.surface.frame.z.x + 1).abs() < 1e-9);
    expect(curves(side, top), isEmpty);
    expect(curves(top, side), isEmpty);
    // Going through by less than the tolerance is a touch as well.
    final n = const CadVec3(0.35, 0.7, -0.45).normalized();
    final along = n.cross(alongX).normalized();
    final rod = cylinderSolid(
      2,
      6,
      frame: frameAt(n * 4.99999 - along * 3, along),
    );
    for (final f in rod.faces) {
      for (final g in sphereSolid(3).faces) {
        expect(crossFaces(f, g, 1e-4).curves, isEmpty);
      }
    }
  });

  test('faces that do not close are refused', () {
    expect(
      () => assembleSolid(box.faces.skip(1).toList()),
      throwsA(isA<SolidException>()),
    );
    // A skin inside out has nothing around it.
    final inner = boxSolid(1, 1, 1, frame: at(20, 0, 0)).faces;
    expect(
      () => assembleSolid([...box.faces, for (final f in inner) f.flipped()]),
      throwsA(isA<SolidException>()),
    );
  });
}
