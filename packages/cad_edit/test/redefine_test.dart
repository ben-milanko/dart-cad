import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:test/test.dart';

void main() {
  const props = CadEntityProps();
  const a = CadPoint(props, position: CadVec3.zero);
  const b = CadPoint(props, position: CadVec3(1, 0));

  test('blocks and what follows them change in one step', () {
    final d = CadDrawing(
      blocks: {'OLD': CadBlock('OLD', source: 'x')},
      modelSpace: [a],
    );
    final s = CadEditSession(d);
    s.redefine([]);
    expect(s.canUndo, isFalse);
    s.redefine(
      [CadBlock('OLD', source: 'y'), CadBlock('NEW')],
      label: 'Part',
      replace: {
        d.modelSpace: {a: b},
      },
    );
    expect(s.undoLabel, 'Part');
    expect(d.block('old')!.source, 'y');
    expect(d.block('new'), isNotNull);
    expect(d.modelSpace, [b]);
    expect(originalEntity(b), same(a));
    s.undo();
    expect(d.block('old')!.source, 'x');
    expect(d.block('new'), isNull);
    expect(d.modelSpace, [a]);
    s.redo();
    expect(d.block('old')!.source, 'y');
  });

  test('a block that only keeps a source needs no new picture', () {
    final d = CadDrawing(modelSpace: [a]);
    final s = CadEditSession(d);
    void put(CadBlock block, CadEntity from, CadEntity to) =>
        s.change(d.modelSpace, replace: {from: to}, blocks: [block]);
    put(CadBlock('KEPT', source: 'x'), a, b);
    expect(s.lastChange, isNotNull);
    expect(d.block('kept')!.source, 'x');
    expect(unusedDefinitions(d).blocks, isEmpty);
    put(CadBlock('KEPT', entities: const [a]), b, a);
    expect(s.lastChange, isNull);
    put(CadBlock('KEPT', source: 'x'), a, b);
    expect(s.lastChange, isNull);
  });

  test('a copied block keeps its design', () {
    final from = CadDrawing(
      blocks: {
        'P': CadBlock(
          'P',
          source: 'x',
          readHistory: () => const [
            CadFeature(name: 'Bend', kind: CadFeatureKind.bend),
          ],
        ),
      },
    );
    const insert = CadInsert(props, block: 'P', position: CadVec3.zero);
    final into = CadDrawing();
    final (_, define) = CadClipboard(from, [insert]).pasteInto(into);
    expect(define.blocks.single.source, 'x');
    expect(define.blocks.single.history, hasLength(1));
  });
}
