import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

SolidFeature _box(
  double l,
  double w,
  double h, {
  CadVec3 at = CadVec3.zero,
  CadVec3 turned = CadVec3.zero,
}) => SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: l, SolidSize.width: w, SolidSize.height: h},
  position: at,
  rotation: turned,
);

CadBlock _part(
  String name,
  List<SolidFeature> solids, {
  CadVec3 basePoint = CadVec3.zero,
  Frame3 frame = Frame3.world,
}) => PartSource.solids(
  solids,
  id: name,
).copyWith(name: 'The $name', frame: frame).block(name, basePoint: basePoint)!;

CadDrawing _drawing(List<CadBlock> blocks, List<CadEntity> entities) =>
    CadDrawing(
      blocks: {for (final b in blocks) b.name: b},
      modelSpace: entities,
    );

/// The box round what [insert] shows, by the way everything draws it.
(CadVec3, CadVec3) _boxOf(CadDrawing d, CadInsert insert, [CadBlock? block]) =>
    meshOfBlock(
      CadBlock('ALL', entities: [insert]),
      (name) => block ?? d.block(name),
    ).bounds;

void _same(CadVec3 a, CadVec3 b) =>
    expect((a - b).length, lessThan(1e-6), reason: '$a is not $b');

void main() {
  test('solids are seen where their inserts put them', () {
    final turned = Frame3(
      const CadVec3(3, 4, 5),
      const CadVec3(0, 1),
      const CadVec3(0, 0, 1),
      const CadVec3(1, 0),
    );
    final d = _drawing(
      [
        _part(
          'A',
          [_box(10, 10, 10)],
          basePoint: const CadVec3(1, 2, 3),
          frame: turned,
        ),
        _part(
          'B',
          [
            _box(
              4,
              5,
              6,
              at: const CadVec3(1, 1, 1),
              turned: const CadVec3(0.3, 0.2, 0.1),
            ),
          ],
          basePoint: const CadVec3(-2, 0, 1),
          frame: turned,
        ),
      ],
      [
        const CadInsert(
          _p,
          block: 'A',
          position: CadVec3(5, 6, 7),
          scale: CadVec3(2, 2, 2),
          rotation: 0.4,
          normal: CadVec3(0, 0.6, 0.8),
        ),
        const CadInsert(
          _p,
          block: 'B',
          position: CadVec3(1, 2, -3),
          scale: CadVec3(3, 3, 3),
          rotation: -1.2,
          normal: CadVec3(1, 0),
        ),
      ],
    );
    final [a, b] = [
      for (final e in d.modelSpace) PlacedSolids.of(d, e as CadInsert)!,
    ];
    expect(a.seenFrom(a), same(a.solids));
    // B drawn in A's block, and placed by A's insert, is where it was.
    final source = PartSource.solids(b.seenFrom(a)).copyWith(frame: turned);
    final (lo, hi) = _boxOf(
      d,
      a.insert,
      source.block('A', basePoint: const CadVec3(1, 2, 3)),
    );
    final (wasLo, wasHi) = _boxOf(d, b.insert);
    _same(lo, wasLo);
    _same(hi, wasHi);
  });

  test('what is no part of solids, or is placed in another way', () {
    final sheet = PartSource.sheetMetal(
      SheetMetalPart(outline: rectangleLoop(0, 0, 40, 30), thickness: 1),
    ).block('S')!;
    final d = _drawing([
      _part('A', [_box(1, 1, 1)]),
      _part('NONE', []),
      sheet,
      CadBlock('PLAIN'),
      CadBlock(
        'BROKEN',
        source:
            '{"dartcad":1,"id":"x","kind":"solids","units":"millimeters",'
            '"data":{"solids":[1]}}',
      ),
    ], const []);
    PlacedSolids? of(
      String block, {
      CadVec3 scale = const CadVec3(1, 1, 1),
      int columns = 1,
      int rows = 1,
      List<CadVec3> clip = const [],
    }) => PlacedSolids.of(
      d,
      CadInsert(
        _p,
        block: block,
        position: CadVec3.zero,
        scale: scale,
        columns: columns,
        rows: rows,
        clip: clip,
      ),
    );
    expect(of('A'), isNotNull);
    for (final name in ['NONE', 'S', 'PLAIN', 'BROKEN', 'MISSING']) {
      expect(of(name), isNull, reason: name);
    }
    expect(of('A', scale: const CadVec3(-1, 1, 1)), isNull);
    expect(of('A', scale: const CadVec3(1, 2, 1)), isNull);
    expect(of('A', scale: const CadVec3(1, 1, 2)), isNull);
    expect(of('A', columns: 2), isNull);
    expect(of('A', rows: 2), isNull);
    expect(of('A', clip: const [CadVec3.zero, CadVec3(1, 1)]), isNull);
  });

  group('combining', () {
    final d = _drawing(
      [
        _part('A', [_box(10, 10, 10)]),
        _part('B', [_box(10, 10, 10), _box(2, 2, 2, at: const CadVec3(20, 0))]),
        _part('C', [_box(10, 10, 10)]),
      ],
      const [
        CadInsert(_p, block: 'A', position: CadVec3(100, 0)),
        CadInsert(_p, block: 'B', position: CadVec3(105, 0)),
        CadInsert(_p, block: 'C', position: CadVec3(102, 0)),
      ],
    );
    final [a, b, c] = [
      for (final e in d.modelSpace) PlacedSolids.of(d, e as CadInsert)!,
    ];
    double volume(PartSource s) => s.solids!.single.volume;

    test('a union keeps the first part', () {
      final s = combineParts(SolidKind.union, [a, b, c]);
      expect(s.id, 'A');
      expect(s.name, 'The A');
      expect(volume(s), closeTo(1508, 0.01));
      expect(s.solids!.single.parts, hasLength(4));
    });

    test('an intersection takes the solids of a part together', () {
      final s = combineParts(SolidKind.intersection, [a, b, c]);
      expect(volume(s), closeTo(500, 0.01));
      final apart = combineParts(SolidKind.intersection, [
        a,
        b,
      ], separate: true);
      expect(apart.id, isNot('A'));
      expect(apart.name, 'The A');
    });

    test('a subtraction cuts from all of the first', () {
      final s = combineParts(SolidKind.subtraction, [a, b], tools: [c]);
      expect(volume(s), closeTo(1508 - 1000, 0.01));
      expect(s.solids!.single.parts.first.kind, SolidKind.union);
      expect(
        combineParts(SolidKind.subtraction, [a], tools: [a]).mesh,
        throwsA(isA<SolidException>()),
      );
    });
  });

  test('a solid grows with everything it is made of', () {
    const deep = SolidFeature(
      kind: SolidKind.revolution,
      sizes: {SolidSize.angle: math.pi},
      outline: [
        CadPolylineVertex(5, 0),
        CadPolylineVertex(8, 0, bulge: 1),
        CadPolylineVertex(8, 4),
        CadPolylineVertex(5, 4),
      ],
      holes: [
        [
          CadPolylineVertex(6, 1),
          CadPolylineVertex(7, 1),
          CadPolylineVertex(7, 2),
        ],
      ],
      axis: (CadVec3(1, 0), CadVec3(1, 1)),
      position: CadVec3(1, 2, 3),
      rotation: CadVec3(0.1, 0.2, 0.3),
    );
    final loft = SolidFeature(
      kind: SolidKind.loft,
      sizes: const {},
      sections: [
        (outline: rectangleLoop(0, 0, 10, 10), height: 0),
        (outline: rectangleLoop(2, 2, 5, 5), height: 6),
      ],
    );
    final sweep = SolidFeature(
      kind: SolidKind.sweep,
      sizes: const {},
      outline: circleLoop(0, 0, 1),
      path: const [CadPolylineVertex(0, 0), CadPolylineVertex(20, 0)],
    );
    final box = _box(10, 10, 10);
    final solid = box.build();
    final blend = SolidFeature(
      kind: SolidKind.fillet,
      sizes: const {SolidSize.radius: 2},
      parts: [box],
      edges: [EdgeMark.of(solid, solid.edges.first)],
    );
    for (final f in [deep, loft, sweep, blend]) {
      expect(f.scaled(1), same(f));
      final big = f.scaled(3);
      expect(big.volume / f.volume, closeTo(27, 1e-3), reason: f.kind.name);
      final (a, b) = (f.build().bounds, big.build().bounds);
      _same(a.lo * 3, b.lo);
      _same(a.hi * 3, b.hi);
    }
    expect(blend.scaled(3).edges.single.middle, solid.edges.first.middle * 3);
  });

  test('how often a block is shown', () {
    final d = _drawing(
      [
        CadBlock('A'),
        CadBlock(
          'B',
          entities: [const CadInsert(_p, block: 'a', position: CadVec3.zero)],
        ),
      ],
      const [
        CadInsert(_p, block: 'A', position: CadVec3.zero, columns: 2, rows: 3),
        CadInsert(_p, block: 'B', position: CadVec3.zero),
      ],
    );
    expect(timesShown(d, 'A'), 7);
    expect(timesShown(d, 'C'), 0);
  });
}
