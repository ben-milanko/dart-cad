import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const pi = math.pi;

double volumeOf(Solid s) {
  expect(s.problems(), isEmpty);
  final mesh = meshSolid(s, tolerance: 5e-5 * s.bounds.diagonal, angle: 0.05);
  expect(mesh.isClosed, isTrue);
  return mesh.volume;
}

Matcher near(double v) => closeTo(v, 1e-3 * v);

Matcher refuses(String words) => throwsA(
  isA<SolidException>().having((e) => e.message, 'message', contains(words)),
);

Frame3 at(double x, double y, double z) =>
    frameAt(CadVec3(x, y, z), CadVec3.unitZ);

bool level(SolidEdge e, double z) =>
    [0.0, 0.3, 1.0].every((k) => (e.at(k).z - z).abs() < 1e-9);

/// The flat face that looks along [way], furthest that way.
SolidFace facing(Solid s, CadVec3 way) => s.faces
    .where((f) => f.surface is PlaneSurface)
    .where((f) => f.normal(CadVec3.zero).dot(way) > 0.999)
    .reduce(
      (a, b) =>
          a.uses.first.at(0).dot(way) >= b.uses.first.at(0).dot(way) ? a : b,
    );

const up = CadVec3.unitZ, right = CadVec3(1, 0, 0), front = CadVec3(0, -1, 0);

void main() {
  final box = boxSolid(100, 60, 40);

  group('a box', () {
    test('without a lid', () {
      final s = shellSolid(box, 2, open: [facing(box, up)]);
      expect(volumeOf(s), near(100 * 60 * 40 - 96 * 56 * 38));
      expect(s.faces, hasLength(11));
      expect(s.locate(const CadVec3(50, 30, 39)), Containment.outside);
      expect(s.locate(const CadVec3(50, 30, 1)), Containment.inside);
    });

    test('closed all round', () {
      final s = shellSolid(box, 2);
      expect(volumeOf(s), near(100 * 60 * 40 - 96 * 56 * 36));
      expect(s.lumps.single.voids, hasLength(1));
    });

    test('with walls outside', () {
      final s = shellSolid(box, -2, open: [facing(box, up)]);
      expect(volumeOf(s), near(104 * 64 * 42 - 100 * 60 * 40));
      expect(s.bounds.hi.z, closeTo(40, 1e-9));
      expect(volumeOf(shellSolid(box, -2)), near(104 * 64 * 44 - 240000));
    });

    test('open at faces beside each other', () {
      final two = shellSolid(
        box,
        2,
        open: [facing(box, up), facing(box, right)],
      );
      expect(volumeOf(two), near(240000 - 98 * 56 * 38));
      final three = shellSolid(
        box,
        2,
        open: [facing(box, up), facing(box, right), facing(box, front)],
      );
      expect(volumeOf(three), near(240000 - 98 * 58 * 38));
      final through = shellSolid(
        box,
        2,
        open: [facing(box, right), facing(box, right * -1)],
      );
      expect(volumeOf(through), near(240000 - 100 * 56 * 36));
    });

    test('turned askew', () {
      final f = frameAt(
        const CadVec3(700, -300, 20),
        const CadVec3(1, 2, 3).normalized(),
      );
      final b = box.moved(f);
      final s = shellSolid(b, 3, open: [facing(b, f.z)]);
      expect(volumeOf(s), near(240000 - 94 * 54 * 37));
    });

    test('too small for its walls', () {
      expect(() => shellSolid(box, 20), refuses('too thick'));
      expect(() => shellSolid(box, 35), refuses('too thick'));
      expect(() => shellSolid(box, 0), refuses('other than zero'));
      expect(() => shellSolid(box, double.nan), refuses('other than zero'));
    });
  });

  test('with inner corners and holes', () {
    final body = subtractSolids(
      box,
      boxSolid(50, 30, 60, frame: at(50, 30, -10)),
    );
    final drilled = subtractSolids(
      body,
      cylinderSolid(5, 60, frame: at(25, 30, -10)),
    );
    final s = shellSolid(drilled, 2, open: [facing(drilled, up)]);
    const outside = 100 * 60 - 50 * 30 - 25 * pi;
    const inside = 96 * 56 - 50 * 30 - 49 * pi;
    expect(volumeOf(s), near(outside * 40 - inside * 38));
    // The hole is too close to the side for this wall.
    final tight = subtractSolids(
      box,
      cylinderSolid(5, 60, frame: at(9, 30, -10)),
    );
    expect(
      () => shellSolid(tight, 3, open: [facing(tight, up)]),
      refuses('too thick'),
    );
    expect(volumeOf(shellSolid(tight, 1.5)), greaterThan(0));
  });

  group('round solids', () {
    final c = cylinderSolid(20, 50);

    test('a cup', () {
      final s = shellSolid(c, 2, open: [facing(c, up)]);
      expect(volumeOf(s), near(pi * (400 * 50 - 324 * 48)));
      final pipe = shellSolid(c, 2, open: [facing(c, up), facing(c, up * -1)]);
      expect(volumeOf(pipe), near(pi * 50 * 76));
      expect(() => shellSolid(c, 20), refuses('too thick'));
    });

    test('open at the side, both halves with one', () {
      final side = c.faces.firstWhere((f) => f.surface is CylinderSurface);
      expect(wholeFaces(c, [side]), hasLength(2));
      final s = shellSolid(c, 2, open: [side]);
      expect(volumeOf(s), near(pi * 400 * 4));
      expect(s.lumps, hasLength(2));
    });

    test('a cone, with its tip and without', () {
      final k = coneSolid(30, 40);
      // At 3-4-5, the tip and the foot move by 5/3 and 5/4 a unit of wall.
      final h = 40 - 2 - 2 * 5 / 3, r = h * 30 / 40;
      expect(volumeOf(shellSolid(k, 2)), near(pi / 3 * (900 * 40 - r * r * h)));
      expect(
        volumeOf(shellSolid(k, 2, open: [facing(k, up * -1)])),
        near(
          pi /
              3 *
              (900 * 40 - math.pow((40 - 10 / 3) * 0.75, 2) * (40 - 10 / 3)),
        ),
      );
      final f = coneSolid(30, 20, topRadius: 15);
      double r2(double z) => math.pow(30 - 0.75 * z - 2.5, 2).toDouble();
      final a = r2(0), b = r2(18);
      expect(
        volumeOf(shellSolid(f, 2, open: [facing(f, up * -1)])),
        near(
          pi / 3 * 20 * (900 + 450 + 225) -
              pi / 3 * 18 * (a + math.sqrt(a * b) + b),
        ),
      );
      // Outwards, and where next to nothing is left inside.
      expect(volumeOf(shellSolid(k, -2)), greaterThan(0));
      final thick = shellSolid(coneSolid(5, 40, topRadius: 4.8), 3.9);
      expect(volumeOf(thick), lessThan(pi * 25 * 40));
    });

    test('a ball and a ring', () {
      final b = sphereSolid(20);
      expect(volumeOf(shellSolid(b, 3)), near(4 / 3 * pi * (8000 - 4913)));
      final t = torusSolid(30, 10);
      expect(volumeOf(shellSolid(t, 3)), near(2 * pi * pi * 30 * 51));
      expect(volumeOf(shellSolid(t, -3)), near(2 * pi * pi * 30 * 69));
    });
  });

  group('roundings', () {
    final upright = box.edges
        .where((e) => (e.end.point - e.start.point).cross(up).length < 1e-9)
        .toList();
    final rounded = filletEdges(box, upright, 8);

    test('have the same centre on both sides', () {
      final s = shellSolid(rounded, 3, open: [facing(rounded, up)]);
      const out = 6000 - (4 - pi) * 64, inner = 94 * 54 - (4 - pi) * 25;
      expect(volumeOf(s), near(out * 40 - inner * 37));
      expect(
        () => shellSolid(rounded, 8, open: [facing(rounded, up)]),
        refuses('before its edges'),
      );
    });

    test('all round, with parts of balls at the corners', () {
      final all = filletEdges(box, box.edges, 8);
      final s = shellSolid(all, 3);
      double round(double l, double w, double h, double r) {
        final a = l - 2 * r, b = w - 2 * r, c = h - 2 * r;
        return a * b * c +
            2 * r * (a * b + b * c + a * c) +
            pi * r * r * (a + b + c) +
            4 / 3 * pi * r * r * r;
      }

      expect(volumeOf(s), near(round(100, 60, 40, 8) - round(94, 54, 34, 5)));
      expect(
        () => shellSolid(all, 3, open: [facing(all, up)]),
        refuses('runs on smoothly'),
      );
    });

    test('round a rim', () {
      final c = cylinderSolid(20, 50);
      final foot = c.edges.where((e) => level(e, 0));
      final cup = filletEdges(c, foot, 6);
      final s = shellSolid(cup, 2, open: [facing(cup, up)]);
      final small = cylinderSolid(18, 48);
      final inner = filletEdges(
        small,
        small.edges.where((e) => level(e, 0)),
        4,
      );
      expect(volumeOf(s), near(volumeOf(cup) - volumeOf(inner)));
    });

    test('cut off flat', () {
      final cut = chamferEdges(box, upright, 10);
      final s = shellSolid(cut, 2, open: [facing(cut, up)]);
      final leg = 10 - 2 * (2 - math.sqrt2);
      expect(
        volumeOf(s),
        near((6000 - 200) * 40 - (96 * 56 - 2 * leg * leg) * 38),
      );
    });
  });

  test('pipes that meet', () {
    for (final r in [6.0, 10.0]) {
      final tee = uniteSolids(
        cylinderSolid(10, 60, frame: at(0, 0, -30)),
        cylinderSolid(r, 40, frame: frameAt(CadVec3.zero, right)),
      );
      final ends = [
        for (final w in [up, up * -1, right]) facing(tee, w),
      ];
      final s = shellSolid(tee, 2, open: ends);
      final inner = uniteSolids(
        cylinderSolid(8, 60, frame: at(0, 0, -30)),
        cylinderSolid(r - 2, 40, frame: frameAt(CadVec3.zero, right)),
      );
      expect(volumeOf(s), near(volumeOf(tee) - volumeOf(inner)));
    }
  });

  test('sides that lean', () {
    final s = extrude(
      const [
        CadPolylineVertex(0, 0),
        CadPolylineVertex(100, 0),
        CadPolylineVertex(100, 60),
        CadPolylineVertex(0, 60),
      ],
      30,
      taper: 0.2,
    );
    expect(volumeOf(shellSolid(s, 2)), lessThan(volumeOf(s) / 3));
    expect(
      volumeOf(shellSolid(s, 2, open: [facing(s, up * -1)])),
      lessThan(volumeOf(s) / 3),
    );
  });

  test('walls round a void of its own', () {
    final hollow = subtractSolids(
      box,
      boxSolid(20, 20, 20, frame: at(40, 20, 10)),
    );
    final s = shellSolid(hollow, 2);
    expect(volumeOf(s), near(240000 - 8000 - (96 * 56 * 36 - 24 * 24 * 24)));
  });

  test('refuses what it can\'t move', () {
    final free = sweep(
      const [
        CadPolylineVertex(-2, -2),
        CadPolylineVertex(2, -2),
        CadPolylineVertex(2, 2),
        CadPolylineVertex(-2, 2),
      ],
      helixPath(
        const Coil(radius: 20, height: 30, turns: 1).curve(Frame3.world),
      ),
    );
    expect(() => shellSolid(free, 0.5), refuses('free curves'));
    // Four sides of different slopes meet in one point.
    final p = loft([
      (
        outline: const [
          CadPolylineVertex(-10, -10),
          CadPolylineVertex(30, -10),
          CadPolylineVertex(30, 20),
          CadPolylineVertex(-10, 20),
        ],
        height: 0,
      ),
      (outline: const [CadPolylineVertex(0, 0)], height: 30),
    ]);
    expect(() => shellSolid(p, 1), refuses('More than three'));
  });

  group('as a step', () {
    const box = SolidFeature(
      kind: SolidKind.box,
      sizes: {SolidSize.length: 100, SolidSize.width: 60, SolidSize.height: 40},
    );
    int faceOf(SolidFeature f, CadVec3 way) =>
        f.build().faces.indexOf(facing(f.build(), way));
    final cup = box.hollowed([faceOf(box, up)], 2);

    double inside(double l, double w, double h) => l * w * h;

    test('goes along with the sizes before it', () {
      expect(volumeOf(cup.build()), near(240000 - inside(96, 56, 38)));
      expect(cup.volume, near(240000 - inside(96, 56, 38)));
      expect(cup.isVolumeExact, isFalse);
      final high = cup.copyWith(parts: [box.withNumber('height', 80)]).fitted();
      expect(volumeOf(high.build()), near(480000 - inside(96, 56, 78)));
      expect(high.edges.single.middle.z, closeTo(80, 1e-9));
      final thick = high.withNumber('thickness', 5).followFaces();
      expect(volumeOf(thick.build()), near(480000 - inside(90, 50, 75)));
      expect(thick.numbers['thickness'], 5);
    });

    test('is left out when it no longer fits, and put back', () {
      final flat = cup.withNumber('thickness', 35).fitted();
      expect(flat.problem, contains('too thick'));
      expect(flat.build().faces, hasLength(6));
      expect(
        () => cup.withNumber('thickness', 35).followFaces(),
        refuses('too thick'),
      );
      expect(flat.withNumber('thickness', 3).fitted().problem, isNull);
      expect(cup.copyWith(suppressed: true).build().faces, hasLength(6));
    });

    test('finds its faces after other steps come before it', () {
      final hole = SolidFeature(
        kind: SolidKind.cylinder,
        sizes: const {SolidSize.radius: 5, SolidSize.height: 60},
        position: const CadVec3(50, 30, -10),
      );
      SolidFeature less(SolidFeature a, SolidFeature b) => SolidFeature(
        kind: SolidKind.subtraction,
        sizes: const {},
        parts: [a, b],
      );
      final drilled = less(cup, hole);
      expect(
        [for (final s in drilled.history) (s.feature.kind, s.combined)],
        [
          (SolidKind.box, null),
          (SolidKind.shell, null),
          (SolidKind.cylinder, SolidKind.subtraction),
        ],
      );
      // The hole first gets a wall round it.
      final first = drilled.withStepMoved(2, 1).fitted();
      expect(first.kind, SolidKind.shell);
      expect(first.problem, isNull);
      expect(
        volumeOf(first.build()),
        near(240000 - 25 * pi * 40 - (96 * 56 - 49 * pi) * 38),
      );
      // Cut lower, the open face is not where it was.
      final low = first
          .copyWith(
            parts: [less(box, box.copyWith(position: const CadVec3(0, 0, 30)))],
            edges: [
              for (final e in first.edges)
                EdgeMark(e.middle, e.index, -1, e.side),
            ],
          )
          .fitted();
      expect(volumeOf(low.build()), near(180000 - inside(96, 56, 28)));
      final gone = first.copyWith(
        edges: [EdgeMark(CadVec3.zero, 0, -1, const CadVec3(0.6, 0.8))],
      );
      expect(gone.fitted().problem, contains('no longer there'));
    });

    test('can be kept, mirrored, stretched and turned', () {
      final open = box.hollowed([faceOf(box, up), faceOf(box, right)], 2);
      final again = SolidFeature.fromJson(open.toJson());
      expect(again.toJson(), open.toJson());
      expect(volumeOf(again.build()), near(240000 - inside(98, 56, 38)));
      final plane = MirrorPlane(CadVec3.zero, right);
      final other = open.mirrored(plane).fitted();
      expect(volumeOf(other.build()), near(240000 - inside(98, 56, 38)));
      expect(
        other.build().locate(const CadVec3(-99, 30, 20)),
        Containment.outside,
      );
      expect(
        open
            .copyWith(parts: [box.copyWith(suppressed: true)])
            .mirrored(plane)
            .edges,
        hasLength(2),
      );
      expect(
        volumeOf(open.scaled(2).build()),
        near(8 * (240000 - inside(98, 56, 38))),
      );
      final turned = SolidFeature(
        kind: SolidKind.union,
        sizes: const {},
        parts: [
          open.copyWith(
            position: const CadVec3(5, 6, 7),
            rotation: const CadVec3(0.3, 0.5, 0.7),
          ),
          box.copyWith(position: const CadVec3(500, 0, 0)),
        ],
      );
      final same = turned.withoutStep(2).fitted();
      expect(volumeOf(same.build()), near(240000 - inside(98, 56, 38)));
    });

    test('from a face picked on a part', () {
      const post = SolidFeature(
        kind: SolidKind.cylinder,
        sizes: {SolidSize.radius: 20, SolidSize.height: 50},
      );
      final source = PartSource.solids(const [post]);
      final block = source.block('PART1')!;
      final placed = PlacedDesign.of(
        CadDrawing(blocks: {'PART1': block}),
        const CadInsert(
          CadEntityProps(),
          block: 'PART1',
          position: CadVec3.zero,
        ),
      ) as PlacedSolids;
      final (top, _) = PartFace.near([placed], const CadVec3(1, 1, 50))!;
      expect(top.whole, {top.face});
      final (side, _) = PartFace.near([placed], const CadVec3(20, 1, 25))!;
      expect(side.whole, hasLength(2));
      final made = top.hollowed(top.whole, 2);
      expect(made.id, source.id);
      expect(
        volumeOf(made.solids!.single.build()),
        near(pi * (400 * 50 - 324 * 48)),
      );
      expect(top.hollowed(const [], 2, separate: true).id, isNot(source.id));
    });
  });
}
