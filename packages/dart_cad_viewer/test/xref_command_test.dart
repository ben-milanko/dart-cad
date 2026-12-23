// Attaching other drawings, and -XREF, by typing.
import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = CadEntityProps();

CadLine _line(double length) => CadLine(
  const CadEntityProps(layer: 'Walls'),
  start: CadVec3.zero,
  end: CadVec3(length, 0),
);

class _Files extends CadXrefFiles {
  @override
  String? locate(String path, String? from) => path;

  @override
  CadDrawing? read(String file) => CadDrawing(
    units: file.startsWith('inch') ? CadUnits.inches : CadUnits.millimeters,
    layers: {'Walls': const CadLayer('Walls')},
    blocks: {
      'PIN': CadBlock('PIN', entities: [_line(1)]),
    },
    modelSpace: [
      _line(double.parse(RegExp(r'\d+').firstMatch(file)![0]!)),
      const CadInsert(_p, block: 'PIN', position: CadVec3.zero),
    ],
  );
}

void main() {
  late CadViewController c;

  (CadBlock, XrefContents) file(String name, String path) {
    final block = CadBlock(name, isXref: true, xrefPath: path);
    return (block, XrefHost(c.drawing).read(block, _Files())!);
  }

  void attach(List<(CadBlock, XrefContents)> files) =>
      c.startCommand(XrefAttachCommand(c, files));

  CadInsert placed(int i) => c.entities[i] as CadInsert;

  setUp(() {
    c = CadViewController(CadDrawing(units: CadUnits.millimeters));
    addTearDown(c.dispose);
  });

  test('places one file after another, in the units of the drawing', () {
    attach([file('A', 'mm10.dxf'), file('B', 'inch2.dxf')]);
    expect(c.commandPrompt, contains('A'));
    final ghost = c.command!.ghost!;
    expect(ghost.drawing.block('A')!.entities, hasLength(2));
    expect(c.command!.ghost, same(ghost));
    expect(ghost.drawing.block('A|PIN'), isNotNull);
    c.commandInput('5,6');
    expect(placed(0).position.x, 5);
    expect(placed(0).scale.x, 1);
    expect(c.drawing.block('A|PIN'), isNotNull);

    expect(c.commandPrompt, contains('B'));
    c
      ..commandInput('S')
      ..commandInput('-1')
      ..commandInput('2')
      ..commandInput('R')
      ..commandInput('90');
    expect(c.command!.ghost, isNot(same(ghost)));
    c.commandInput('O');
    expect(c.command, isNull);
    expect(placed(1).position.x, 0);
    expect(placed(1).scale.x, closeTo(50.8, 1e-9));
    expect(placed(1).rotation, closeTo(math.pi / 2, 1e-9));

    c.undo();
    expect(c.entities, hasLength(1));
    expect(c.drawing.block('B'), isNull);
  });

  test('Enter leaves an option, and then ends without placing', () {
    attach([file('A', 'mm10.dxf')]);
    c.commandInput('S');
    c.commandInput('');
    expect(c.command, isNotNull);
    c.commandInput('');
    expect(c.command, isNull);
    expect(c.entities, isEmpty);
  });

  test('-XREF reloads, binds and detaches by name', () {
    c.runCommand('-XREF');
    expect(c.commandPrompt, contains('no other files'));
    c.cancel();

    attach([file('A', 'mm10.dxf'), file('B', 'mm20.dxf')]);
    c
      ..commandInput('0,0')
      ..commandInput('100,0');
    c.clearSelection();
    final asked = <String>[];
    c.reloadXrefs = asked.addAll;
    c
      ..runCommand('-XREF')
      ..commandInput('a')
      ..commandInput('R');
    expect(asked, ['A']);

    c
      ..runCommand('-XREF')
      ..commandInput('A')
      ..commandInput('B');
    expect(c.drawing.block('A')!.isXref, isFalse);
    expect(c.drawing.block(r'A$0$PIN'), isNotNull);

    c
      ..select([placed(1)])
      ..runCommand('-XREF')
      ..commandInput('D');
    expect(c.drawing.block('B'), isNull);
    expect(c.entities, hasLength(1));
    c.undo();
    expect(c.entities, hasLength(2));
  });

  test('one whose file was not read can\'t be bound', () {
    c.drawing.blocks['GONE'] = CadBlock(
      'GONE',
      isXref: true,
      xrefPath: 'gone.dxf',
    );
    c
      ..runCommand('-XREF')
      ..commandInput('GONE')
      ..commandInput('B');
    expect(c.drawing.block('GONE')!.isXref, isTrue);
  });

  test('another file for the same reference', () {
    attach([file('A', 'mm10.dxf')]);
    c.commandInput('0,0');
    final (_, next) = file('A', 'mm30.dxf');
    c.linkXref('A', 'mm30.dxf', next);
    expect(c.drawing.block('A')!.xrefPath, 'mm30.dxf');
    expect(
      (c.drawing.block('A')!.entities.first as CadLine).end.x,
      closeTo(30, 1e-9),
    );
    c.showXrefs({'A': file('A', 'mm40.dxf').$2});
    expect((c.drawing.block('A')!.entities.first as CadLine).end.x, 40);
  });

  testWidgets('a click places it', (t) async {
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: CadView(controller: c),
        ),
      ),
    );
    await t.pump();
    attach([file('A', 'mm10.dxf')]);
    await t.pump();
    await t.tapAt(const Offset(400, 300));
    await t.pump(const Duration(milliseconds: 500));
    expect(c.entities, hasLength(1));
    expect(c.selection.single, same(c.entities.single));
  });
}
