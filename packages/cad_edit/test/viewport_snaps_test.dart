import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps(layer: 'Parts');

/// A box of 40 with one corner at the origin, as the block of a part.
CadBlock _box() {
  final c = [
    for (var i = 0; i < 8; i++)
      CadVec3(i & 1 == 0 ? 0 : 40, i & 2 == 0 ? 0 : 40, i & 4 == 0 ? 0 : 40),
  ];
  return CadBlock(
    'BOX',
    entities: [
      for (var i = 0; i < 8; i++)
        for (final bit in [1, 2, 4])
          if (i & bit == 0) CadLine(_p, start: c[i], end: c[i | bit]),
    ],
    readSurfaces: () => [
      CadSurface(
        _p,
        points: c,
        faces: const [
          [0, 1, 3, 2],
          [4, 5, 7, 6],
          [0, 1, 5, 4],
          [2, 3, 7, 6],
          [0, 2, 6, 4],
          [1, 3, 7, 5],
        ],
      ),
    ],
  );
}

CadViewport _view(
  double x,
  CadVec3 direction, {
  List<String> frozen = const [],
}) => CadViewport(
  const CadEntityProps(),
  center: CadVec3(x, 50),
  width: 100,
  height: 100,
  viewCenter: CadVec3.zero,
  viewHeight: 200,
  viewDirection: direction,
  style: CadViewStyle.shaded,
  frozenLayers: frozen,
);

void main() {
  final scene = CadScene.of(
    CadDrawing(
      blocks: {'BOX': _box()},
      modelSpace: const [
        CadInsert(_p, block: 'BOX', position: CadVec3(10, 0)),
        CadLine(_p, start: CadVec3.zero, end: CadVec3(-50, 0)),
      ],
    ),
  );

  test('corners and middles of edges of parts, from any side', () {
    final front = _view(50, const CadVec3(0, -1, 0));
    final corner = _view(200, const CadVec3(1, -1, 1));
    final snaps = CadViewportSnaps(scene, [front, corner]);
    void finds(CadViewport v, CadVec3 model, CadOsnapMode mode) {
      final at = v.toSheet(model);
      final hit = snaps.find(at.x + 0.4, at.y - 0.3, 1)!;
      expect(hit.x, closeTo(at.x, 1e-9));
      expect(hit.y, closeTo(at.y, 1e-9));
      expect(hit.mode, mode);
    }

    for (final v in [front, corner]) {
      finds(v, const CadVec3(50, 0, 40), CadOsnapMode.endpoint);
      finds(v, const CadVec3(30, 0, 40), CadOsnapMode.midpoint);
    }
    final at = front.toSheet(const CadVec3(30, 0, 40));
    expect(
      snaps.find(at.x, at.y, 1, modes: const {CadOsnapMode.endpoint}),
      isNull,
    );
    expect(snaps.find(at.x, at.y, 1, include: (l) => l != 'Parts'), isNull);
    // A line is not of a part.
    final end = front.toSheet(const CadVec3(-50, 0));
    expect(snaps.find(end.x, end.y, 1), isNull);
  });

  test('nothing of layers frozen there, past its edge or without parts', () {
    final frozen = _view(50, const CadVec3(0, -1, 0), frozen: ['PARTS']);
    final at = frozen.toSheet(const CadVec3(50, 0, 40));
    expect(CadViewportSnaps(scene, [frozen]).find(at.x, at.y, 1), isNull);
    final low = resizeViewport(
      _view(50, const CadVec3(0, -1, 0)),
      CadBounds()
        ..add(0, 0)
        ..add(100, 60),
    );
    expect(CadViewportSnaps(scene, [low]).find(at.x, at.y, 1), isNull);
    final empty = CadScene.of(CadDrawing());
    expect(CadViewportSnaps(empty, [low]).find(at.x, at.y, 1), isNull);
  });
}
