import 'dart:math' as math;

import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

/// A fan of [n] triangles, with its rim for edges: round when [n] is large.
/// Only [part] of the way round.
List<CadEntity> _disc(CadVec3 c, double r, int n, {double part = 1}) => [
  for (var i = 0; i < n; i++)
    CadFace(
      _p,
      corners: [
        c,
        for (final k in [i, i + 1, i + 1])
          c +
              CadVec3(
                    math.cos(2 * math.pi * part * k / n),
                    math.sin(2 * math.pi * part * k / n),
                  ) *
                  r,
      ],
      // Just the rim.
      hiddenEdges: 13,
    ),
];

CadScene _scene(List<CadEntity> es) => CadScene.of(
  CadDrawing(
    blocks: {'D': CadBlock('D', basePoint: CadVec3.zero, entities: es)},
    modelSpace: const [
      CadInsert(_p, block: 'D', position: CadVec3(1000, 2000, 7)),
    ],
  ),
);

/// What each edge in the scene is a piece of.
List<CadSceneCircle?> _all(CadScene s) => [
  for (final i in s.items)
    if (i.ofPart)
      for (var k = i.lines.$1; k < i.lines.$2; k++)
        () {
          final m = i.moved ?? CadMatrix.identity;
          CadVec3 at(int q) =>
              m.map(
                CadVec3(s.lines[q * 3], s.lines[q * 3 + 1], s.lines[q * 3 + 2]),
              ) +
              s.origin;
          return sceneCircleOf(s, i, at(k * 2), at(k * 2 + 1));
        }(),
];

void main() {
  test('every piece of a circle knows its middle', () {
    final s = _scene(_disc(const CadVec3(5, 6, 1), 3, 24));
    final found = _all(s);
    expect(found, hasLength(24));
    for (final c in found) {
      expect((c!.center - const CadVec3(1005, 2006, 8)).length, lessThan(1e-6));
      expect(c.radius, closeTo(3, 1e-6));
      expect(c.normal.z.abs(), closeTo(1, 1e-9));
      expect(c.ends, isEmpty);
    }
    // Also where it is moved to.
    s.move(s.items, CadMatrix.translation(0, 0, 50));
    expect(_all(s).first!.center.z, closeTo(58, 1e-6));
  });

  test('an arc has ends', () {
    final s = _scene(_disc(CadVec3.zero, 10, 8, part: 0.25));
    for (final c in _all(s)) {
      expect(c!.center.x, closeTo(1000, 1e-6));
      expect(c.ends, hasLength(2));
      expect(
        [for (final e in c.ends) (e - const CadVec3(1000, 2000, 7))],
        containsAll([
          predicate<CadVec3>((p) => (p - const CadVec3(10, 0)).length < 1e-6),
          predicate<CadVec3>((p) => (p - const CadVec3(0, 10)).length < 1e-6),
        ]),
      );
    }
  });

  test('corners, and too little of a circle, are not round', () {
    expect(_all(_scene(_disc(CadVec3.zero, 10, 4))), everyElement(isNull));
    expect(_all(_scene(_disc(CadVec3.zero, 10, 6))), everyElement(isNull));
    expect(_all(_scene(_disc(CadVec3.zero, 10, 8))), everyElement(isNull));
    expect(
      _all(_scene(_disc(CadVec3.zero, 10, 4, part: 0.1))),
      everyElement(isNull),
    );
  });
}
