import 'dart:convert';
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _box = SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: 30, SolidSize.width: 20, SolidSize.height: 10},
);

const _up = CadVec3(0, 0, 1);

/// The number of the flat face of [f] that looks along [way], the furthest
/// one.
int _face(SolidFeature f, CadVec3 way) {
  int? best;
  var most = double.negativeInfinity;
  for (final (i, s) in f.build().faces.indexed) {
    if (s.surface is! PlaneSurface ||
        s.normal(CadVec3.zero).dot(way.normalized()) < 1 - 1e-9) {
      continue;
    }
    final at = s.uses.first.at(0).dot(way);
    if (at > most) (best, most) = (i, at);
  }
  return best!;
}

SolidFeature _pull(SolidFeature f, CadVec3 way, double by) =>
    f.withFacePulled(_face(f, way), by).fitted();

SolidFeature _less(SolidFeature a, SolidFeature b) =>
    SolidFeature(kind: SolidKind.subtraction, sizes: const {}, parts: [a, b]);

SolidFeature _cylinder(double r, double h, [CadVec3 at = CadVec3.zero]) =>
    SolidFeature(
      kind: SolidKind.cylinder,
      sizes: {SolidSize.radius: r, SolidSize.height: h},
      position: at,
    );

void main() {
  test('a face is pulled out and pushed in', () {
    final out = _pull(_box, _up, 5);
    expect(out.volume, closeTo(30 * 20 * 15, 1e-6));
    expect(out.build().faces, hasLength(6));
    expect(out.parts.last.numbers['height'], 5);
    final side = _pull(_box, const CadVec3(1, 0), -8);
    expect(side.kind, SolidKind.subtraction);
    expect(side.volume, closeTo(22 * 20 * 10, 1e-6));
    expect(side.build().faces, hasLength(6));
    final both = _pull(out, const CadVec3(0, -1), 3);
    expect(both.volume, closeTo(30 * 23 * 15, 1e-6));
    expect(both.history, hasLength(3));
  });

  test('pulled again it is the same step', () {
    var f = _pull(_box, _up, 5);
    f = _pull(f, _up, 2);
    expect(f.history, hasLength(2));
    expect(f.parts.last.numbers['height'], 7);
    f = _pull(f, _up, -3);
    expect(f.parts.last.numbers['height'], 4);
    expect(_pull(f, _up, -4).kind, SolidKind.box);
    // Past where it was is another step.
    final under = _pull(f, _up, -6);
    expect(under.volume, closeTo(30 * 20 * 8, 1e-6));
    var deep = _pull(_box, _up, -2);
    deep = _pull(deep, _up, -3);
    expect(deep.history, hasLength(2));
    expect(deep.volume, closeTo(30 * 20 * 5, 1e-6));
    // Of more steps only the last one goes.
    final two = _pull(_pull(_box, _up, 5), const CadVec3(1, 0), 5);
    expect(_pull(two, const CadVec3(1, 0), -5).history, hasLength(2));
  });

  test('another face as high as a pulled one is pulled by itself', () {
    SolidFeature box(double x, double height) => SolidFeature(
      kind: SolidKind.box,
      sizes: {
        SolidSize.length: 10,
        SolidSize.width: 10,
        SolidSize.height: height,
      },
      position: CadVec3(x, 0),
    );
    SolidFeature low(List<SolidFeature> parts) =>
        SolidFeature(kind: SolidKind.union, sizes: const {}, parts: parts);
    int at(SolidFeature f, CadVec3 p) => f.build().faces.indexWhere(
      (s) =>
          s.surface is PlaneSurface &&
          s.normal(CadVec3.zero).z > 0.5 &&
          s.locate(p, 1e-7) == Containment.inside,
    );

    // Two apart.
    var f = low([box(0, 5), box(20, 8)]);
    f = f.withFacePulled(at(f, const CadVec3(5, 5, 5)), 3).fitted();
    expect(f.volume, closeTo(1600, 1e-6));
    f = f.withFacePulled(at(f, const CadVec3(25, 5, 8)), 2).fitted();
    expect(f.volume, closeTo(1800, 1e-6));
    expect(f.history, hasLength(4));
    expect(f.build().bounds.hi.z, closeTo(10, 1e-9));

    // Side by side they have become one.
    f = low([box(0, 5), box(10, 8)]);
    f = f.withFacePulled(at(f, const CadVec3(5, 5, 5)), 3).fitted();
    f = f.withFacePulled(at(f, const CadVec3(5, 5, 8)), 2).fitted();
    expect(f.volume, closeTo(2000, 1e-6));
  });

  test('it keeps the holes, and follows the face', () {
    final plate = _less(_box, _cylinder(3, 40, const CadVec3(10, 10, -5)));
    final f = _pull(plate, _up, 5);
    final hole = math.pi * 9 * 15;
    expect(f.volume, closeTo(30 * 20 * 15 - hole, 0.1));
    expect(f.build().faces, hasLength(8));

    // A longer box, and a hole of another size.
    SolidFeature change(SolidFeature f, double long, double r) => f
        .copyWith(
          parts: [
            _less(
              _box.withNumber('length', long),
              _cylinder(r, 40, const CadVec3(10, 10, -5)),
            ),
            ...f.parts.skip(1),
          ],
        )
        .fitted();
    final longer = change(f, 40, 4);
    expect(longer.parts.last.problem, isNull);
    expect(longer.volume, closeTo((40 * 20 - math.pi * 16) * 15, 0.2));
    expect(identical(longer.fitted(), longer), isTrue);
  });

  test('round and slanted ends', () {
    final bar = _pull(_cylinder(4, 10), _up, 5);
    expect(bar.volume, closeTo(math.pi * 16 * 15, 0.3));
    expect(bar.build().faces, hasLength(4));
    final short = _pull(_cylinder(4, 10), _up, -5);
    expect(short.volume, closeTo(math.pi * 16 * 5, 0.3));

    // A bar cut at a slant ends in an ellipse.
    final cut = _less(
      _cylinder(4, 20),
      const SolidFeature(
        kind: SolidKind.box,
        sizes: {
          SolidSize.length: 60,
          SolidSize.width: 60,
          SolidSize.height: 40,
        },
        position: CadVec3(-30, -30, 4),
        rotation: CadVec3(0.3, 0),
      ),
    );
    final f = cut.withFacePulled(
      _face(cut, CadVec3(0, -math.sin(0.3), math.cos(0.3))),
      2,
    );
    final before = cut.volume;
    final area = math.pi * 16 / math.cos(0.3);
    expect(f.fitted().volume, closeTo(before + 2 * area, 0.5));
  });

  test('a face between curves', () {
    final bowl = SolidFeature(
      kind: SolidKind.extrusion,
      sizes: const {SolidSize.height: 10, SolidSize.taper: 0},
      outline: [
        const CadPolylineVertex(0, 0),
        const CadPolylineVertex(20, 0),
        SplineVertex(
          BSpline(
            3,
            const [0, 0, 0, 0, 1, 1, 1, 1],
            const [
              CadVec3(20, 0),
              CadVec3(24, 12),
              CadVec3(-4, 12),
              CadVec3(0, 0),
            ],
          ),
        ),
      ],
    );
    final up = _pull(bowl, _up, 5);
    expect(up.volume, closeTo(bowl.volume * 1.5, 0.5));
    final down = _pull(bowl, _up, -5);
    expect(down.volume, closeTo(bowl.volume / 2, 0.5));
  });

  test('one that is placed, saved, scaled and mirrored', () {
    final f = _pull(
      _box.copyWith(
        position: const CadVec3(5, 6, 7),
        rotation: const CadVec3(0.4, 0.2, 0.1),
      ),
      _box.copyWith(rotation: const CadVec3(0.4, 0.2, 0.1)).frame.z,
      5,
    );
    expect(f.volume, closeTo(9000, 1e-6));
    final back = SolidFeature.fromJson(jsonDecode(jsonEncode(f.toJson())));
    expect(back.parts.last.pulled, isTrue);
    expect(back.parts.last.face, isNotNull);
    expect(back.fitted().volume, closeTo(9000, 1e-6));
    expect(f.scaled(2).fitted().volume, closeTo(72000, 1e-5));
    final other = f
        .mirrored(MirrorPlane(CadVec3.zero, const CadVec3(1, 0)))
        .fitted();
    expect(other.volume, closeTo(9000, 1e-6));
    expect(other.parts.last.problem, isNull);
    expect(other.parts.last.pulled, isTrue);
    // Moved as a whole it goes along.
    final moved = f.moved(frameAt(const CadVec3(50, 0), const CadVec3(0, 1)));
    final up = moved.frame.moveVector(f.parts.last.frame.z);
    final more = _pull(moved, up, 1);
    expect(more.volume, closeTo(9600, 1e-6));
    expect(more.history, hasLength(2));
    final side = _pull(moved, moved.frame.moveVector(f.parts.first.frame.x), 1);
    expect(side.volume, closeTo(31 * 20 * 15, 1e-6));
    expect(_pull(more, up, -6).volume, closeTo(6000, 1e-6));
  });

  test('steps can be moved and taken away', () {
    var f = _pull(_box, _up, 5);
    f = _pull(f, const CadVec3(1, 0), 10);
    f = _pull(f, const CadVec3(0, 1), -4);
    expect(f.volume, closeTo(40 * 16 * 15, 1e-6));
    expect(f.history.map((s) => s.combined), [
      null,
      SolidKind.union,
      SolidKind.union,
      SolidKind.subtraction,
    ]);
    expect(f.rolledBack(2).fitted().volume, closeTo(9000, 1e-6));
    for (final (from, to) in [(1, 2), (1, 3), (3, 1), (2, 3)]) {
      final moved = f.withStepMoved(from, to).fitted();
      expect(moved.volume, closeTo(40 * 16 * 15, 1e-6), reason: '$from $to');
      expect(moved.history.every((s) => s.problem == null), isTrue);
    }
    final without = f.withoutStep(1).fitted();
    expect(without.volume, closeTo(40 * 16 * 10, 1e-6));
    expect(without.parts.last.face!.lost, isFalse);
  });

  test('drawn over, it no longer is the whole face', () {
    final f = _pull(_box, _up, 5);
    final own = f.parts.last;
    final drawn = own.withSketch(own.drawing);
    expect(drawn.pulled, isFalse);
    expect(drawn.sketch, isNotNull);
  });

  test('one that is left out, or has lost its face', () {
    final f = _pull(_box, _up, 5);
    final off = f.copyWith(
      parts: [f.parts.first, f.parts.last.copyWith(suppressed: true)],
    );
    expect(off.fitted().volume, closeTo(6000, 1e-6));
    // Pulled again, that one is let be.
    expect(_pull(off, _up, 1).volume, closeTo(6600, 1e-6));
    final ball = f.copyWith(
      parts: [
        const SolidFeature(
          kind: SolidKind.sphere,
          sizes: {SolidSize.radius: 30},
        ),
        f.parts.last,
      ],
    );
    expect(ball.fitted().parts.last.face!.lost, isTrue);
  });

  test('what can not be pulled', () {
    Matcher refuses(String words) => throwsA(
      isA<SolidException>().having((e) => e.message, 'message', words),
    );
    final bar = _cylinder(4, 10);
    final side = bar.build().faces.indexWhere(
      (f) => f.surface is! PlaneSurface,
    );
    expect(
      () => bar.withFacePulled(side, 2),
      refuses('Only a flat face can be pulled or pushed.'),
    );
    expect(
      () => _pull(_box, _up, 0),
      refuses('A face has to be pulled some way.'),
    );
    expect(
      () => _pull(_box, _up, -10),
      refuses('Nothing would be left of the solids'),
    );
  });

  group('a face of a part in a drawing', () {
    const props = CadEntityProps();
    PlacedSolids placed(
      List<SolidFeature> solids, {
      (int, int)? rolled,
      CadVec3 at = CadVec3.zero,
      double scale = 1,
      double turn = 0,
    }) {
      final block = PartSource.solids(solids, rolled: rolled).block('A')!;
      final insert = CadInsert(
        props,
        block: 'A',
        position: at,
        scale: CadVec3(scale, scale, scale),
        rotation: turn,
      );
      final d = CadDrawing(
        format: CadFormat.dwg,
        blocks: {'A': block},
        modelSpace: [insert],
      );
      return PlacedDesign.of(d, insert)! as PlacedSolids;
    }

    test('is found, near or from above', () {
      final parts = [
        placed([_box], at: const CadVec3(100, 0)),
        placed([_box], at: const CadVec3(0, 0, 50), scale: 2),
      ];
      final (top, at) = PartFace.near(parts, const CadVec3(110, 5, 11))!;
      expect(top.part, parts.first);
      expect(at, const CadVec3(110, 5, 10));
      expect(top.normal, const CadVec3(0, 0, 1));
      expect(top.lines.single, hasLength(5));
      expect(top.corners, hasLength(4));
      final (big, high) = PartFace.above(parts, 5, 5)!;
      expect(big.part, parts.last);
      expect(high.z, closeTo(70, 1e-9));
      expect(PartFace.above(parts, -5, 5), isNull);
      expect(PartFace.near(const [], CadVec3.zero), isNull);
      // Beyond its edge the edge is nearest.
      final (_, edge) = PartFace.near([parts.first], const CadVec3(90, 5, 5))!;
      expect(edge, const CadVec3(100, 5, 5));
    });

    test('round ones are no flat face, and have no corners', () {
      final bar = placed([_cylinder(4, 10)]);
      final (side, _) = PartFace.near([bar], const CadVec3(5, 0, 5))!;
      expect(side.normal, isNull);
      final (end, _) = PartFace.above([bar], 0, 1)!;
      expect(end.corners, isEmpty);
      expect(end.lines.single.length, greaterThan(10));
    });

    test('is pulled by a distance of the drawing', () {
      final p = placed([_box, _box], scale: 2, turn: math.pi / 2);
      final (face, _) = PartFace.near([p], const CadVec3(-5, 61, 5))!;
      final n = face.normal!;
      expect(n.y, closeTo(1, 1e-9));
      final source = face.pulled(6);
      expect(source.id, p.source.id);
      final volumes = [for (final s in source.solids!) s.volume];
      expect(volumes, hasLength(2));
      expect(volumes.reduce(math.max), closeTo(33 * 20 * 10, 1e-6));
      expect(volumes.reduce(math.min), closeTo(6000, 1e-6));
      expect(face.pulled(6, separate: true).id, isNot(p.source.id));
    });

    test('of a solid that is rolled back gets the step there', () {
      final f = _pull(_pull(_box, _up, 5), const CadVec3(1, 0), 10);
      final p = placed([f], rolled: (0, 1));
      expect(p.shown.single.volume, closeTo(6000, 1e-6));
      final (face, _) = PartFace.above([p], 5, 5)!;
      final source = face.pulled(2);
      expect(source.rolled, (0, 2));
      final now = source.solids!.single;
      expect(now.history, hasLength(4));
      expect(now.rolledBack(2).fitted().volume, closeTo(7200, 1e-6));
      expect(now.fitted().volume, closeTo(40 * 20 * 17, 1e-6));
    });
  });
}
