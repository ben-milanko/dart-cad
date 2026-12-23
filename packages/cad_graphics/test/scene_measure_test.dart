import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadFace _quad(CadVec3 a, CadVec3 b, CadVec3 c, CadVec3 d) =>
    CadFace(_p, corners: [a, b, c, d]);

/// A sheet along x, bent up by a quarter turn of [radius] in [n] pieces.
List<CadEntity> _bent(double radius, int n) {
  CadVec3 at(double s, double y) {
    final a = s * math.pi / 2;
    return CadVec3(50 + radius * math.sin(a), y, radius - radius * math.cos(a));
  }

  return [
    _quad(
      CadVec3.zero,
      const CadVec3(50, 0),
      const CadVec3(50, 30),
      const CadVec3(0, 30),
    ),
    for (var i = 0; i < n; i++)
      _quad(
        at(i / n, 0),
        at((i + 1) / n, 0),
        at((i + 1) / n, 30),
        at(i / n, 30),
      ),
    _quad(
      at(1, 0),
      at(1, 0) + const CadVec3(0, 0, 40),
      at(1, 30) + const CadVec3(0, 0, 40),
      at(1, 30),
    ),
  ];
}

CadScene _scene(CadBlock b) => CadScene.of(
  CadDrawing(
    blocks: {b.name: b},
    modelSpace: [
      CadInsert(_p, block: b.name, position: const CadVec3(1000, 2000, 7)),
    ],
  ),
);

/// The face each triangle belongs to.
List<CadSceneFace?> _all(CadScene s) => [
  for (final i in s.items)
    for (var f = i.faces.$1; f < i.faces.$2; f++) sceneFaceOf(s, i, f),
];

void main() {
  group('sceneFaceOf', () {
    test('finds the flats and the round of a bend', () {
      final s = _scene(
        CadBlock('B', basePoint: CadVec3.zero, entities: _bent(5, 8)),
      );
      final all = _all(s);
      final flats = all.whereType<CadSceneFlat>().toList();
      final rounds = all.whereType<CadSceneCylinder>().toList();
      expect(flats, hasLength(4));
      expect(rounds, hasLength(16));
      expect(flats.first.normal.z.abs(), closeTo(1, 1e-9));
      expect(flats.first.triangles, hasLength(2));
      expect(flats.last.normal.x.abs(), closeTo(1, 1e-9));
      for (final c in rounds) {
        expect(c.radius, closeTo(5, 1e-6));
        expect(c.triangles, hasLength(16));
        expect(c.axis.y.abs(), closeTo(1, 1e-9));
        expect(c.length, closeTo(30, 1e-9));
        expect(c.sweep, closeTo(math.pi / 2, 1e-6));
        expect(
          (c.center - const CadVec3(1050, 2015, 12)).length,
          lessThan(1e-6),
        );
      }
      // Also where it is moved to.
      s.move(s.items, CadMatrix.translation(0, 0, 50));
      final c = _all(s).whereType<CadSceneCylinder>().first;
      expect(c.center.z, closeTo(62, 1e-6));
    });

    test('takes a face that is by itself whole, however coarse', () {
      CadVec3 rim(int k, double z) => CadVec3(
        3 * math.cos(math.pi * k / 3),
        3 * math.sin(math.pi * k / 3),
        z,
      );
      CadSurface wall(double Function(int k) top) => CadSurface(
        _p,
        points: [
          for (var k = 0; k < 6; k++) ...[rim(k, 0), rim(k, top(k))],
        ],
        faces: [
          for (var k = 0; k < 6; k++)
            [k * 2, (k * 2 + 2) % 12, (k * 2 + 3) % 12, k * 2 + 1],
        ],
      );
      CadScene of(CadSurface s) => _scene(
        CadBlock('H', basePoint: CadVec3.zero, readSurfaces: () => [s]),
      );
      for (final f in _all(of(wall((_) => 4)))) {
        expect((f! as CadSceneCylinder).radius, closeTo(3, 1e-6));
        expect((f as CadSceneCylinder).sweep, closeTo(2 * math.pi, 1e-9));
      }
      // A cone isn't round in the way asked for.
      final cone = CadSurface(
        _p,
        points: [const CadVec3(0, 0, 9), for (var k = 0; k < 6; k++) rim(k, 0)],
        faces: [
          for (var k = 0; k < 6; k++) [0, k + 1, (k + 1) % 6 + 1],
        ],
      );
      expect(_all(of(cone)), everyElement(isNull));
    });

    test('a box has six flats', () {
      CadVec3 c(int i) =>
          CadVec3(i & 1 == 0 ? 0 : 9, i & 2 == 0 ? 0 : 9, i & 4 == 0 ? 0 : 9);
      final s = _scene(
        CadBlock(
          'Q',
          basePoint: CadVec3.zero,
          entities: [
            for (final [a, b, d, e] in [
              [0, 1, 3, 2],
              [4, 5, 7, 6],
              [0, 1, 5, 4],
              [2, 3, 7, 6],
              [0, 2, 6, 4],
              [1, 3, 7, 5],
            ])
              _quad(c(a), c(b), c(d), c(e)),
          ],
        ),
      );
      final all = _all(s);
      expect(all, hasLength(12));
      expect(all, everyElement(isA<CadSceneFlat>()));
      expect(all.map((f) => f!.triangles.length), everyElement(2));
    });
  });

  group('measureInSpace', () {
    const x = CadGaugeLine(CadVec3.zero, CadVec3(10, 0));
    const floor = CadGaugePlane(CadVec3.zero, CadVec3.unitZ);

    test('points', () {
      final m = measureInSpace(
        const CadGaugePoint(CadVec3(1, 1, 1)),
        const CadGaugePoint(CadVec3(3, 4, 7)),
      );
      expect(m.distance, 7);
      expect(m.delta, const CadVec3(2, 3, 6));
      expect(m.angle, isNull);
    });

    test('a point to an edge and a face, both ways about', () {
      const p = CadGaugePoint(CadVec3(4, 3, 4));
      expect(measureInSpace(p, x).distance, closeTo(5, 1e-9));
      expect(measureInSpace(p, floor).distance, closeTo(4, 1e-9));
      final m = measureInSpace(floor, p);
      expect(m.from, const CadVec3(4, 3));
      expect(m.delta, const CadVec3(0, 0, 4));
      expect(measureInSpace(x, p).from, const CadVec3(4, 0));
    });

    test('edges beside, across and at an angle', () {
      final beside = measureInSpace(
        x,
        const CadGaugeLine(CadVec3(20, 5), CadVec3(6, 5)),
      );
      expect(beside.distance, closeTo(5, 1e-9));
      expect(beside.from, const CadVec3(8, 0));
      expect(beside.angle, isNull);
      final across = measureInSpace(
        x,
        const CadGaugeLine(CadVec3(4, -1, 3), CadVec3(4, 9, 3)),
      );
      expect(across.distance, closeTo(3, 1e-9));
      expect((across.from! - const CadVec3(4, 0)).length, lessThan(1e-9));
      expect(across.angle, closeTo(math.pi / 2, 1e-9));
      final corner = measureInSpace(
        x,
        const CadGaugeLine(CadVec3.zero, CadVec3(-5, 5)),
      );
      expect(corner.distance, closeTo(0, 1e-9));
      expect(corner.angle, closeTo(math.pi / 4, 1e-9));
    });

    test('faces', () {
      final apart = measureInSpace(
        floor,
        const CadGaugePlane(CadVec3(5, 5, 2), CadVec3(0, 0, -1)),
      );
      expect(apart.distance, closeTo(2, 1e-9));
      expect(apart.angle, isNull);
      // A flange bent up by 45 degrees, seen from inside the bend.
      final open = measureInSpace(
        floor,
        CadGaugePlane(
          const CadVec3(5, 0, 5),
          const CadVec3(-1, 0, 1).normalized(),
        ),
      );
      expect(open.distance, isNull);
      expect(open.delta, isNull);
      expect(open.angle, closeTo(math.pi * 3 / 4, 1e-9));
    });

    test('an edge and a face', () {
      final above = measureInSpace(
        const CadGaugeLine(CadVec3(0, 0, 3), CadVec3(4, 0, 3)),
        floor,
      );
      expect(above.distance, closeTo(3, 1e-9));
      final up = measureInSpace(
        floor,
        const CadGaugeLine(CadVec3.zero, CadVec3(1, 0, 1)),
      );
      expect(up.angle, closeTo(math.pi / 4, 1e-9));
      expect(up.distance, isNull);
    });
  });
}
