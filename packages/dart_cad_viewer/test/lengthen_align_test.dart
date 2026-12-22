// LENGTHEN, DIVIDE, MEASURE and ALIGN through the controller.
import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadViewController _ctl() {
  final c = CadViewController(
    CadDrawing(
      layers: const {'0': CadLayer('0')},
      modelSpace: [
        const CadLine(
          CadEntityProps(),
          start: CadVec3(0, 0),
          end: CadVec3(100, 0),
        ),
        const CadArc(
          CadEntityProps(),
          center: CadVec3(50, 50),
          radius: 20,
          startAngle: 0,
          endAngle: math.pi / 2,
        ),
        const CadCircle(CadEntityProps(), center: CadVec3(20, 60), radius: 10),
      ],
    ),
  );
  c.attachViewport(const Size(800, 800));
  c.osnapOn = false;
  c.polarOn = false;
  return c;
}

void _type(CadViewController c, List<String> inputs) {
  for (final i in inputs) {
    expect(c.commandInput(i), isTrue, reason: 'typing "$i" of $inputs');
  }
}

void _click(CadViewController c, double x, double y) =>
    c.tapAt(c.toScreen(Offset(x, y)));

CadLine _line(CadViewController c) => c.entities.first as CadLine;
CadArc _arc(CadViewController c) => c.entities[1] as CadArc;

void main() {
  test('LENGTHEN tells the length until told what to do', () {
    final c = _ctl();
    _type(c, ['LEN']);
    _click(c, 90, 0);
    expect(c.history.last, 'Length 100.0');
    _click(c, 70, 50);
    expect(c.history.last, 'Length 31.42, included angle 90.0°');
    expect(c.commandInput('D'), isFalse); // Delta or Dynamic?
    expect(c.commandInput('5'), isFalse);
    expect(_line(c).end.x, 100);
    c.enter();
    expect(c.command, isNull);
  });

  test('LENGTHEN by delta, percent and total, over and over', () {
    final c = _ctl();
    _type(c, ['LEN', 'DE', '-10']);
    _click(c, 90, 0);
    _click(c, 10, 0);
    expect((_line(c).start.x, _line(c).end.x), (10, 90));
    _type(c, ['U']);
    expect(_line(c).start.x, 0);
    expect(c.command!.preview(const Offset(5, 0)).single, isA<CadLine>());
    _type(c, ['', 'LEN', 'P']);
    expect(c.commandInput('-5'), isFalse);
    _type(c, ['50']);
    _click(c, 80, 0);
    expect(_line(c).end.x, 45);
    _type(c, ['', 'LEN', 'T', '60']);
    _click(c, 40, 0);
    expect(_line(c).end.x, 60);
    expect(c.session.undoLabel, 'Lengthen');
  });

  test('LENGTHEN by angle takes arcs only', () {
    final c = _ctl();
    _type(c, ['LEN', 'T', 'A', '180']);
    _click(c, 50, 70);
    expect(_arc(c).endAngle, closeTo(math.pi, 1e-9));
    _click(c, 90, 0);
    expect(c.history.last, 'Only arcs can be lengthened by angle');
    expect(c.command!.preview(const Offset(90, 0)), isEmpty);
    _type(c, ['', 'LEN', 'DE', 'A', '200']);
    _click(c, 70, 50);
    expect(c.history.last, "The object can't be made that length");
    _click(c, 20, 70);
    expect(c.history.last, startsWith('Only arcs'));
    _type(c, ['', 'LEN', 'T', '5']);
    _click(c, 20, 70);
    expect(c.history.last, startsWith('Only lines, arcs'));
  });

  test('LENGTHEN dynamically', () {
    final c = _ctl();
    _type(c, ['LENGTHEN', 'DY']);
    _click(c, 90, 0);
    expect(c.command!.prompt, 'Specify new endpoint');
    final p = c.command!.preview(const Offset(70, 9)).single as CadLine;
    expect(p.end.x, closeTo(70, 1e-9));
    _type(c, ['130,20']);
    expect(_line(c).end.x, closeTo(130, 1e-9));
    expect(_line(c).end.y, 0);
    expect(c.command!.prompt, startsWith('Select object to change'));
  });

  test('DIVIDE and MEASURE leave the object and select the points', () {
    final c = _ctl();
    _type(c, ['DIV']);
    _click(c, 90, 0);
    expect(c.commandInput('1'), isFalse);
    _type(c, ['4']);
    expect(c.command, isNull);
    expect(c.selection, hasLength(3));
    expect(c.history.last, 'Points added: 3');
    expect(_line(c).end.x, 100);
    _type(c, ['ME']);
    _click(c, 90, 0);
    expect(c.commandInput('0'), isFalse);
    expect(c.commandInput('0.00001'), isFalse);
    _type(c, ['30']);
    expect(
      [for (final e in c.selection) (e as CadPoint).position.x.round()],
      [70, 40, 10],
    );
    // A point has no length.
    _type(c, ['DIV']);
    c.entities.removeWhere((e) => e is! CadPoint);
    _click(c, 70, 0);
    expect(c.command!.prompt, 'Select object to divide');
  });

  test('DIVIDE and MEASURE can put blocks, along the object or not', () {
    final c = _ctl();
    _type(c, ['DIV']);
    _click(c, 90, 0);
    _type(c, ['B']);
    expect(c.history.last, startsWith('This drawing has no blocks'));
    _type(c, ['']);
    expect(c.command, isNull);

    c.drawing.blocks['Tree'] = CadBlock('Tree');
    c.drawing.invalidateIndexes();
    _type(c, ['DIV']);
    _click(c, 20, 70); // the circle
    _type(c, ['B']);
    expect(c.command!.options, ['Tree']);
    _type(c, ['bush']);
    expect(c.history.last, 'There is no block "bush".');
    _type(c, ['tree']);
    expect(c.commandInput('4'), isFalse); // along it or not?
    _type(c, ['', '4']);
    expect(c.command, isNull);
    expect(c.history.last, 'Blocks added: 4');
    final round = c.selection.cast<CadInsert>().toList();
    expect(round.map((i) => i.block).toSet(), {'Tree'});
    expect(round.first.position.x, closeTo(30, 1e-9));
    expect(round.first.rotation, closeTo(math.pi / 2, 1e-6));
    expect(c.lastInserted, 'Tree');

    _type(c, ['ME']);
    _click(c, 70, 50); // the arc
    _type(c, ['B', '']); // back to points
    _type(c, ['B', 'Tree', 'N', '10']);
    expect(c.selection, hasLength(3));
    expect(c.selection.every((e) => (e as CadInsert).rotation == 0), isTrue);
  });

  test('a block being edited does not get itself', () {
    final c = _ctl();
    c.drawing.blocks.addAll({
      'Tree': CadBlock(
        'Tree',
        entities: [
          const CadLine(
            CadEntityProps(),
            start: CadVec3(0, 0),
            end: CadVec3(100, 0),
          ),
        ],
      ),
      'Leaf': CadBlock('Leaf'),
    });
    c.drawing.invalidateIndexes();
    c.space = const CadBlockSpace('Tree');
    _type(c, ['DIV']);
    _click(c, 40, 0);
    _type(c, ['B']);
    expect(c.command!.options, ['Leaf']);
    _type(c, ['Tree']);
    expect(c.history.last, 'There is no block "Tree".');
  });

  group('ALIGN', () {
    CadViewController start() {
      final c = _ctl();
      c.select([c.entities.first]);
      _type(c, ['AL', '0,0', '10,10']);
      return c;
    }

    test('one pair moves', () {
      final c = start();
      _type(c, ['']);
      expect(c.command, isNull);
      expect((_line(c).start.x, _line(c).start.y), (10, 10));
      expect(_line(c).end.x, 110);
    });

    test('two pairs turn, and scale when asked', () {
      for (final (answer, y) in [('', 110.0), ('N', 110.0), ('Y', 60.0)]) {
        final c = start();
        _type(c, ['100,0', '10,60', '']);
        expect(c.command!.keywords, ['Yes', 'No']);
        _type(c, [answer]);
        expect(_line(c).end.x, closeTo(10, 1e-9));
        expect(_line(c).end.y, closeTo(y, 1e-9));
      }
    });

    test('three pairs, and points given twice', () {
      final c = start();
      final cmd = c.command!;
      _type(c, ['0,0']);
      expect(cmd.prompt, startsWith('Specify second source point'));
      _type(c, ['50,0', '10,10']);
      expect(cmd.prompt, 'Specify second destination point');
      expect(cmd.previewMatrix(const Offset(10, 90)), isNotNull);
      expect(cmd.preview(const Offset(10, 90)), hasLength(2));
      _type(c, ['20,10', '0,5']);
      expect(cmd.prompt, 'Specify third destination point');
      _type(c, ['0,3']);
      expect(c.command, isNull);
      expect(_line(c).end.x, closeTo(110, 1e-9));
    });
  });
}
