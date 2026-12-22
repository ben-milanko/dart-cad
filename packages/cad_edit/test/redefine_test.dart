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
