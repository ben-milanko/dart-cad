import 'dart:ui';

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();
const _line = CadLine(_p, start: CadVec3.zero, end: CadVec3(10, 5));

CadInsert _of(String block, double x) =>
    CadInsert(_p, block: block, position: CadVec3(x, 0));

CadViewController _open({bool editable = true}) => CadViewController(
  CadDrawing(
    blocks: {
      for (final b in [
        CadBlock('Door', entities: [_line]),
        CadBlock('House', entities: [_of('Door', 0), _line]),
        CadBlock('Spare', entities: [_of('Unused', 0)]),
        CadBlock('Unused', entities: [_line]),
      ])
        b.name: b,
    },
    modelSpace: [_line, _of('Door', 100), _of('House', 500)],
  ),
  editable: editable,
)..attachViewport(const Size(800, 600));

void main() {
  test('renames a block, but not to a name it can\'t have', () {
    final c = _open();
    for (final bad in ['', 'a/b', 'House']) {
      expect(c.renameBlock('Door', bad), isFalse);
    }
    expect(c.renameBlock('Nothing', 'X'), isFalse);
    expect(c.renameBlock('Door', ' Door '), isTrue);
    expect(c.session.canUndo, isFalse);
    c.select([c.entities[1]]);
    expect(c.renameBlock('door', 'Gate'), isTrue);
    expect((c.selection.single as CadInsert).block, 'Gate');
    expect(c.drawing.block('Door'), isNull);
    expect(_open(editable: false).renameBlock('Door', 'Gate'), isFalse);
  });

  test('a block that is open stays open, also the one before it', () {
    final c = _open()..lastInserted = 'DOOR';
    c
      ..editBlock('House')
      ..editBlock('Door')
      ..renameBlock('Door', 'Gate')
      ..renameBlock('House', 'Home');
    expect(c.editedBlock!.name, 'Gate');
    expect(c.lastInserted, 'Gate');
    c.closeBlock();
    expect(c.editedBlock!.name, 'Home');
    c.undo();
    expect(c.editedBlock!.name, 'House');
  });

  test('deletes only a block that nothing refers to', () {
    final c = _open();
    expect(c.canDeleteBlock('Door'), isFalse);
    // Only by a block that is itself unused.
    expect(c.deleteBlock('Unused'), isFalse);
    expect(c.deleteBlock('Spare'), isTrue);
    expect(c.deleteBlock('Unused'), isTrue);
    expect(c.drawing.blocks.keys, ['Door', 'House']);
    c.undo();
    expect(c.drawing.block('Unused'), isNotNull);
  });

  test('selects and zooms to its copies, or what has one inside', () {
    final c = _open();
    c.selectBlock('Door');
    expect(c.selection, [c.entities[1]]);
    c.zoomToBlock('House');
    expect(c.center.dx, closeTo(505, 1));
    c.eraseSelection();
    c.selectBlock('door');
    expect(c.selection, [c.entities[1]]);
    c.selectBlock('Spare');
    expect(c.selection, isEmpty);
    expect(c.history.last, contains('Spare'));
    final at = c.center;
    c.zoomToBlock('Unused');
    expect(c.center, at);
    expect(c.history.last, contains('Unused'));
  });

  test('lights up every copy, also inside other blocks', () {
    final c = _open();
    final all = c.displayList.primitives;
    expect(
      primitivesMatching(all, matchBlock(c.drawing, 'Door')),
      hasLength(3),
    );
    expect(
      primitivesMatching(all, matchBlock(c.drawing, 'House')),
      hasLength(2),
    );
    expect(primitivesMatching(all, matchBlock(c.drawing, 'Spare')), isEmpty);
  });

  test('a view of the model knows a part by its new name', () {
    final part = _of('Door', 5);
    final source = ModelView(
      look: ViewDirection.front.frame,
      shows: [ViewedPart.of(part)],
    ).source(CadUnits.millimeters, uses: const []).encode();
    final d = CadDrawing(
      blocks: {
        'Door': CadBlock('Door', entities: [_line]),
        'V': CadBlock('V', entities: [_line], source: source),
      },
      modelSpace: [part],
    );
    CadViewController(d).renameBlock('Door', 'Gate');
    expect(ModelView.decode(d.block('V')!.source)!.shows.single.block, 'Gate');
  });
}
