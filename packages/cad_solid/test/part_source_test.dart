import 'dart:math' as math;
import 'dart:convert';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:test/test.dart';

final plate = SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  flanges: [const SheetFlange(edge: 1, length: 30)],
);

SolidFeature box(double length) => SolidFeature(
  kind: SolidKind.box,
  sizes: {SolidSize.length: length, SolidSize.width: 20, SolidSize.height: 10},
);

PartSource made(String id, List<String> uses, [String kind = 'view']) =>
    PartSource(id: id, kind: kind, data: const {}, uses: uses);

void main() {
  test('keeps a part and what a parts list needs', () {
    final s = PartSource.sheetMetal(plate, units: CadUnits.inches).copyWith(
      name: 'Bräcket',
      material: 'Zinc anneal',
      density: 7.85,
      uses: ['x'],
    );
    final back = PartSource.decode(s.encode())!;
    expect(back.encode(), s.encode());
    expect(back.id, hasLength(32));
    expect(back.name, 'Bräcket');
    expect(back.material, 'Zinc anneal');
    expect(back.density, 7.85);
    expect(back.uses, ['x']);
    expect(back.units, CadUnits.inches);
    expect(back.sheetMetal!.flanges.single.length, 30);
    expect(back.solids, isNull);
    expect(back.copyWith().encode(), s.encode());
    expect(PartSource.newId(), isNot(PartSource.newId()));

    final solids = PartSource.solids([box(30), box(50)], id: 'a');
    final two = PartSource.decode(solids.encode())!;
    expect(two.id, 'a');
    expect(two.sheetMetal, isNull);
    expect(two.solids, hasLength(2));
    expect(two.mesh()!.volume, closeTo(16000, 1e-6));
  });

  test('can lie anywhere in its block', () {
    final s = PartSource.solids([box(30)]).copyWith(
      frame: frameAt(
        const CadVec3(5, 0, 0),
        const CadVec3(1, 0, 0),
        const CadVec3(0, 1, 0),
      ),
    );
    final back = PartSource.decode(s.encode())!;
    expect(back.encode(), s.encode());
    final (lo, hi) = back.mesh()!.bounds;
    expect((lo - const CadVec3(5, 0, 0)).length, lessThan(1e-9));
    expect((hi - const CadVec3(15, 30, 20)).length, lessThan(1e-9));
    final m = jsonDecode(s.encode()) as Map..['frame'] = [1, 2];
    expect(PartSource.decode(jsonEncode(m)), isNull);
  });

  test('leaves alone what it does not know', () {
    expect(PartSource.decode(null), isNull);
    expect(PartSource.decode('hello'), isNull);
    expect(PartSource.decode('[]'), isNull);
    expect(PartSource.decode('{"dartcad":2}'), isNull);
    expect(PartSource.decode('{"dartcad":1}'), isNull);
    final m = jsonDecode(made('a', []).encode()) as Map;
    m['units'] = 'cubits';
    expect(PartSource.decode(jsonEncode(m)), isNull);
    expect(made('a', []).mesh(), isNull);
    expect(made('a', []).block('A'), isNull);
  });

  test('becomes a block that shows only real edges', () {
    final s = PartSource.solids([box(30)]);
    final b = s.block('PART1', props: const CadEntityProps(layer: 'X'))!;
    expect(b.source, s.encode());
    expect(b.entities, hasLength(12));
    final edges = <String>{};
    for (final f in b.entities.cast<CadFace>()) {
      expect(f.props.layer, 'X');
      expect(f.hiddenEdges & 4, 4);
      for (var i = 0; i < 4; i++) {
        if (f.hiddenEdges & (1 << i) != 0) continue;
        edges.add(
          (['${f.corners[i]}', '${f.corners[(i + 1) % 4]}']..sort()).join(),
        );
      }
    }
    expect(edges, hasLength(12));
    expect(PartSource.sheetMetal(plate).block('P')!.entities, isNotEmpty);
  });

  test('shows an edge that hardly turns, but no smooth joint', () {
    // A chamfer of 2 x 10, and on the other side a round of 5 that runs into
    // the sides around it.
    final m = meshSolid(
      extrude([
        ...[
          (5.0, 0.0),
          (40.0, 0.0),
          (40.0, 18.0),
          (30.0, 20.0),
          (0.0, 20.0),
        ].map((p) => CadPolylineVertex(p.$1, p.$2)),
        CadPolylineVertex(0, 5, bulge: math.tan(math.pi / 8)),
      ], 10),
      tolerance: 0.02,
    );
    Set<(double, double)> upright(TriMesh m) => {
      for (final (a, b) in m.creases())
        if (m.points[a].z != m.points[b].z) (m.points[a].x, m.points[a].y),
    };
    final all = {(40.0, 0.0), (40.0, 18.0), (30.0, 20.0), (0.0, 20.0)};
    expect(upright(m), all);
    expect(upright(TriMesh.joined([m, m])), all);
    expect(upright(m.moved(Frame3.world)), all);
  });

  test('units in a millimetre', () {
    expect(
      [for (final u in CadUnits.values) unitsPerMm(u)],
      [1, 1 / 25.4, 1 / 304.8, 1 / 1609344, 1, 0.1, 0.001, 1e-6],
    );
  });

  group('changing a part', () {
    CadBlock block(PartSource s) =>
        CadBlock(s.id, entities: [], source: s.encode());
    CadDrawing drawing(List<CadBlock> blocks) =>
        CadDrawing(blocks: {for (final b in blocks) b.name: b});

    test('builds what is made from it, each after what it uses', () {
      const dimension = CadPoint(CadEntityProps(), position: CadVec3.zero);
      const moved = CadPoint(CadEntityProps(), position: CadVec3(1, 0));
      final part = PartSource.solids([box(30)], id: 'part');
      final d = drawing([
        block(made('viewOfRack', ['rack'])),
        block(made('rack', ['part', 'other'])),
        block(made('unrelated', ['other'])),
        block(made('unknownKind', ['part'], 'later')),
        block(made('loop', ['loop', 'part'])),
        block(PartSource.solids([box(10)], id: 'other')),
        part.block('PART1', props: const CadEntityProps(layer: 'X'))!,
        CadBlock('PLAIN'),
      ])..modelSpace.add(dimension);
      final order = <String>[];
      final longer = PartSource.solids([box(50)], id: 'part');
      final change = changePart(
        d,
        longer,
        builders: {
          'view': (old, s, sourceOf, blockOf) {
            order.add(s.id);
            expect(sourceOf('part')!.encode(), longer.encode());
            expect(blockOf('part')!.source, longer.encode());
            expect(sourceOf('nothing') ?? blockOf('nothing'), isNull);
            return PartRebuild(
              CadBlock(old.name, source: s.encode()),
              replace: {
                d.modelSpace: {dimension: moved},
              },
            );
          },
        },
      );
      expect(order, ['rack', 'viewOfRack']);
      expect(
        [for (final b in change.blocks) b.name],
        ['PART1', 'rack', 'viewOfRack'],
      );
      expect(change.blocks.first.entities.first.props.layer, 'X');
      expect(change.replace[d.modelSpace], {dimension: moved});
    });

    test('works for something that is not a part itself', () {
      final rack = made('rack', []);
      final d = drawing([
        block(rack),
        block(made('v', ['rack'])),
      ]);
      final change = changePart(
        d,
        rack.copyWith(data: {'a': 1}),
        builders: {
          'view': (old, s, _, _) =>
              PartRebuild(CadBlock(old.name, source: s.encode())),
        },
      );
      expect(change.blocks, hasLength(2));
      expect(PartSource.decode(change.blocks.first.source)!.data, {'a': 1});
      expect(changePart(d, rack).blocks, isEmpty);
    });
  });
}
