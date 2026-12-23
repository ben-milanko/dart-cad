import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

const _p = CadEntityProps();

CadInsert _of(String block, [double x = 0]) =>
    CadInsert(_p, block: block, position: CadVec3(x, 0));

/// Door is used in every way a block can be.
CadDrawing _drawing() {
  final door = <CadEntity>[
    const CadCircle(_p, center: CadVec3.zero, radius: 1),
  ];
  final note = _of('DOOR', 5);
  const style = CadDimStyle('Site', {CadDimVar.block: 'Door'});
  return CadDrawing(
    dimStyles: {'Site': style, 'Plain': const CadDimStyle('Plain', {})},
    blocks: {
      for (final b in [
        CadBlock('Wall', entities: [_of('door'), _of('Door')]),
        CadBlock(
          'Door',
          entities: door,
          basePoint: const CadVec3(1, 2),
          source: 'made of wood',
        ),
        CadBlock('House', entities: [_of('Wall')]),
        CadBlock(
          '*V1',
          entities: [...door],
          viewOf: 'DOOR',
          hiddenLayers: const {'X'},
        ),
        CadBlock('Fits', source: 'Door in Wall'),
        CadBlock('Loose'),
      ])
        b.name: b,
    },
    modelSpace: [
      _of('Loose'),
      note,
      _of('House', 9),
      CadLeader(
        _p,
        vertices: const [CadVec3.zero, CadVec3(5, 0)],
        arrowBlock: 'Door',
        note: note,
      ),
      CadDimension(
        _p,
        kind: CadDimensionKind.linear,
        points: const [CadVec3.zero, CadVec3(5, 0), CadVec3(5, 5)],
        style: style,
        picture: [_of('Door'), _of('Loose')],
      ),
    ],
  );
}

void main() {
  test('counts references, those of a view only once', () {
    final d = _drawing();
    expect(blockReferences(d), {'DOOR': 3, 'LOOSE': 1, 'HOUSE': 1, 'WALL': 1});
    expect(blocksShowing(d, 'door'), {'DOOR', 'WALL', 'HOUSE'});
    expect(blocksShowing(d, 'House'), {'HOUSE'});
  });

  test('a renamed block has its new name wherever it was used', () {
    final d = _drawing(), s = CadEditSession(d);
    final before = [...d.modelSpace], blocks = {...d.blocks};
    final list = d.block('Door')!.entities;
    s.renameBlock(
      'door',
      'Gate',
      also: [CadBlock('Fits', source: 'Gate in Wall')],
    );
    expect(d.blocks.keys, ['Wall', 'Gate', 'House', '*V1', 'Fits', 'Loose']);
    final gate = d.block('Gate')!;
    expect(gate.name, 'Gate');
    expect(gate.entities, same(list));
    expect(gate.basePoint, const CadVec3(1, 2));
    expect(gate.source, 'made of wood');
    expect(d.block('Door'), isNull);
    expect(d.block('*V1')!.viewOf, 'Gate');
    expect(d.block('*V1')!.hiddenLayers, {'X'});
    expect(d.block('Fits')!.source, 'Gate in Wall');
    expect(d.block('House'), same(blocks['House']));
    expect(blockReferences(d), containsPair('GATE', 3));
    expect(blockReferences(d), isNot(contains('DOOR')));

    expect(d.modelSpace.first, same(before.first));
    final leader = d.modelSpace[3] as CadLeader;
    expect(leader.arrowBlock, 'Gate');
    expect(leader.note, same(d.modelSpace[1]));
    final dim = d.modelSpace.last as CadDimension;
    expect(dim.style.string(CadDimVar.block), 'Gate');
    expect((dim.picture.first as CadInsert).block, 'Gate');
    expect((dim.picture.last as CadInsert).block, 'Loose');
    expect(d.dimStyle('Site')!.string(CadDimVar.block), 'Gate');
    expect(s.lastLayerChange!.renamedBlock, ('Door', 'Gate'));
    expect(s.undoLabel, 'Rename block');

    s.undo();
    expect(d.modelSpace, before);
    expect(d.blocks, blocks);
    expect(d.dimStyle('Site')!.string(CadDimVar.block), 'Door');
    expect(s.lastLayerChange!.renamedBlock, ('Gate', 'Door'));
    s.redo();
    expect(d.block('Gate'), same(gate));
  });

  test('an edit from before the new name can still be undone', () {
    final d = _drawing(), s = CadEditSession(d);
    final list = d.block('Door')!.entities;
    s.change(list, add: [const CadPoint(_p, position: CadVec3.zero)]);
    s.renameBlock('Door', 'Gate');
    expect(d.block('Gate')!.entities, hasLength(2));
    s
      ..undo()
      ..undo();
    expect(d.block('Door')!.entities, hasLength(1));
  });

  test('a change of case only, and a block that is not there', () {
    final d = _drawing(), s = CadEditSession(d);
    s.renameBlock('Door', 'DOOR');
    expect(d.blocks.keys, contains('DOOR'));
    expect(d.blocks.keys, isNot(contains('Door')));
    expect(s.undo(), isTrue);
    expect(s.canUndo, isFalse);
  });

  test('a dimension that has nothing of the block stays as it is', () {
    final d = _drawing();
    expect(
      withBlockRenamed(d.modelSpace.last, 'Other', 'X'),
      same(d.modelSpace.last),
    );
  });
}
