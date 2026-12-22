// REVCLOUD, OVERKILL and PURGE through the controller.
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

CadViewController _ctl() {
  CadLine line(double from, double to, [String layer = '0']) => CadLine(
    CadEntityProps(layer: layer),
    start: CadVec3(from, 0),
    end: CadVec3(to, 0),
  );
  final c = CadViewController(
    CadDrawing(
      layers: {
        for (final n in ['0', 'Locked', 'Spare', 'InBlock'])
          n: CadLayer(n, locked: n == 'Locked'),
      },
      blocks: {
        'Loose': CadBlock('Loose', entities: [line(0, 1, 'InBlock')]),
      },
      modelSpace: [
        line(0, 50),
        line(40, 100),
        line(0, 50),
        line(0, 50, 'Locked'),
        line(0, 50, 'Locked'),
        const CadCircle(CadEntityProps(), center: CadVec3(50, 50), radius: 20),
        const CadText(
          CadEntityProps(),
          text: 'A',
          position: CadVec3(0, 90),
          height: 10,
        ),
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

void main() {
  test('REVCLOUD round a rectangle, with the arc length remembered', () {
    final c = _ctl();
    _type(c, ['REVCLOUD']);
    final offered = RegExp('<(.*)>');
    _type(c, ['A']);
    final first = double.parse(
      offered.firstMatch(c.command!.prompt)![1]!.replaceAll(',', ''),
    );
    expect(first, inInclusiveRange(1, 5));
    c.enter();
    _type(c, ['A', '10', '0,0']);
    expect(c.command!.preview(const Offset(30, 20)), hasLength(1));
    expect(c.command!.preview(const Offset(30, 0)), isEmpty);
    _type(c, ['30,20']);
    expect(c.command, isNull);
    final cloud = c.entities.last as CadPolyline;
    expect(cloud.vertices, hasLength(10));
    _type(c, ['REVCLOUD', 'A']);
    expect(c.command!.prompt, contains('10'));
  });

  test('REVCLOUD round corners', () {
    final c = _ctl();
    _type(c, ['REVCLOUD', 'A', '10', 'P', '0,0', '40,0', '9,9', 'U']);
    expect(c.command!.preview(const Offset(40, 30)), hasLength(1));
    _type(c, ['40,30']);
    c.enter();
    expect(c.command, isNull);
    expect((c.entities.last as CadPolyline).vertices, hasLength(12));
    // Two corners make nothing.
    final n = c.entities.length;
    _type(c, ['REVCLOUD', 'P', '0,0']);
    expect(c.command!.preview(const Offset(40, 30)), hasLength(1));
    _type(c, ['40,0']);
    c.enter();
    expect(c.entities, hasLength(n));
  });

  test('REVCLOUD in the place of an object', () {
    final c = _ctl();
    _type(c, ['REVCLOUD', 'O']);
    _click(c, 2, 94);
    expect(c.history.last, "That object can't be turned into a cloud");
    expect(c.command!.preview(const Offset(50, 70)), hasLength(1));
    _click(c, 50, 70);
    expect(c.command, isNull);
    expect(c.entities[5], isA<CadPolyline>());
    expect(c.entities.whereType<CadCircle>(), isEmpty);
  });

  test('OVERKILL removes and joins, but not on locked layers', () {
    final c = _ctl();
    _type(c, ['OVERKILL', 'ALL']);
    c.enter();
    expect(c.command, isNull);
    expect(c.history.last, startsWith('Duplicates removed: 1, joined'));
    expect(c.entities, hasLength(5));
    expect((c.entities.first as CadLine).end.x, closeTo(100, 1e-9));
    _type(c, ['OV', 'ALL']);
    c.enter();
    expect(c.history.last, 'No duplicate or overlapping objects found');
    c.undo();
    expect(c.entities, hasLength(7));
  });

  test('PURGE says what is unused and removes the kind asked for', () {
    final c = _ctl();
    c.currentLayer = '0';
    _type(c, ['PU']);
    expect(c.history.last, 'Unused: Blocks 1, Layers 2');
    expect(c.command!.keywords, ['All', 'Blocks', 'LAyers']);
    expect(c.commandInput('D'), isFalse);
    _type(c, ['LA']);
    expect(c.history.last, 'Removed: Layers 1');
    expect(c.drawing.layers.keys, isNot(contains('Spare')));
    // This one is on an object of a block nothing uses.
    _type(c, ['LA']);
    expect(c.history.last, 'Nothing unused to remove');
    _type(c, ['A']);
    expect(c.history.last, 'Removed: Blocks 1, Layers 1');
    expect(c.command, isNull);
    expect(c.drawing.blocks, isEmpty);
    _type(c, ['PU']);
    expect(c.history.last, 'Nothing unused to remove');
    expect(c.command, isNull);
    c.undo();
    c.undo();
    expect(c.drawing.layers.keys, ['0', 'Locked', 'Spare', 'InBlock']);
    expect(c.drawing.blocks.keys, ['Loose']);
  });

  test('PURGE ends at Enter, keeping the current layer', () {
    final c = _ctl();
    c.currentLayer = 'Spare';
    _type(c, ['PU']);
    expect(c.history.last, 'Unused: Blocks 1, Layers 1');
    c.enter();
    expect(c.command, isNull);
    expect(c.drawing.layers, hasLength(4));
  });
}
