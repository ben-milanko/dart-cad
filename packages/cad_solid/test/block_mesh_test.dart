import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const props = CadEntityProps();

void main() {
  final box = meshSolid(boxSolid(10, 20, 30));
  List<List<int>> triangles(int face) => [
    for (var i = 0; i < box.triangleCount; i++)
      if (box.faces[i] == face) box.triangles.sublist(i * 3, i * 3 + 3),
  ];

  /// As another program's part comes: every face with its own points.
  final surfaces = CadBlock(
    'S',
    readSurfaces: () => [
      for (var f = 0; f < box.faceCount; f++)
        CadSurface(props, points: box.points, faces: triangles(f)),
    ],
  );
  final faces = CadBlock(
    'F',
    basePoint: const CadVec3(1, 2, 3),
    entities: [
      for (var f = 0; f < box.faceCount; f++)
        for (final [a, b, c] in triangles(f))
          CadFace(
            props,
            corners: [
              box.points[a],
              box.points[b],
              box.points[c],
              box.points[c],
            ],
          ),
    ],
  );

  test('a part is read from its surfaces or its faces', () {
    for (final b in [surfaces, faces]) {
      final m = meshOfBlock(b, (_) => null);
      expect(m.isClosed, isTrue);
      expect(m.volume, closeTo(6000, 1e-6));
      expect(PartFeatures.of(m).faces, hasLength(6));
    }
    expect(meshOfBlock(surfaces, (_) => null).faceCount, 6);
  });

  test('with the parts in it, wherever those are put', () {
    final blocks = {'S': surfaces, 'F': faces};
    final outer = CadBlock(
      'A',
      entities: const [
        CadInsert(props, block: 'S', position: CadVec3(100, 0, 0)),
        CadInsert(
          props,
          block: 'F',
          position: CadVec3(0, 0, 0),
          rotation: math.pi / 2,
          scale: CadVec3(2, 1, 1),
        ),
        CadInsert(props, block: 'missing', position: CadVec3.zero),
        CadInsert(props, block: 'A', position: CadVec3(0, 500, 0)),
      ],
    );
    blocks['A'] = outer;
    final once = CadBlock('B', entities: outer.entities.take(3).toList());
    final m = meshOfBlock(once, (n) => blocks[n]);
    expect(m.isClosed, isTrue);
    expect(m.volume, closeTo(6000 * 3, 1e-6));
    final (lo, hi) = m.bounds;
    expect(hi.x, 110);
    expect(lo.x, closeTo(-18, 1e-9));
    expect(hi.y, closeTo(20, 1e-9));
    // One that holds itself ends.
    expect(meshOfBlock(outer, (n) => blocks[n]).triangles, isNotEmpty);
  });
}
