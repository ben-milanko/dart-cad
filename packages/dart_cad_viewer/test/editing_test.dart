import 'dart:math' as math;

import 'package:cad_edit/cad_edit.dart';
import 'package:cad_graphics/cad_graphics.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadLine _line(double x0, double y0, double x1, double y1, [String l = '0']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'0': const CadLayer('0'), 'A': const CadLayer('A')},
  modelSpace: [
    _line(0, 0, 100, 0, 'A'),
    _line(100, 0, 100, 50, 'A'),
    const CadCircle(
      CadEntityProps(layer: 'A'),
      center: CadVec3(50, 25),
      radius: 10,
    ),
  ],
);

Future<CadViewController> _pump(
  WidgetTester tester,
  CadDrawing d, {
  List<String>? typed,
  List<CadEntity>? doubleTapped,
}) async {
  final c = CadViewController(d);
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 300,
          child: CadView(
            controller: c,
            onType: typed?.add,
            onEntityDoubleTap: doubleTapped?.add,
          ),
        ),
      ),
    ),
  );
  c.zoomExtents();
  await tester.pump();
  return c;
}

Offset _g(WidgetTester t, CadViewController c, Offset world) =>
    t.getTopLeft(find.byType(CadView)) + c.toScreen(world);

/// A mouse click (not a touch tap).
Future<void> _click(
  WidgetTester t,
  Offset at, {
  int buttons = kPrimaryButton,
}) async {
  final g = await t.startGesture(
    at,
    kind: PointerDeviceKind.mouse,
    buttons: buttons,
  );
  await g.up();
  await t.pump(const Duration(milliseconds: 500));
}

Future<void> _mouseDrag(WidgetTester t, Offset from, Offset to) async {
  final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
  for (var i = 1; i <= 10; i++) {
    await g.moveTo(Offset.lerp(from, to, i / 10)!);
    await t.pump();
  }
  await g.up();
  await t.pump();
}

void main() {
  spliceTests();
  joinTests();
  touchTests();
  moreCommandTests();
  dimensionTests();
  dimensionKindTests();
  draftingAidTests();
  layerTests();
  modifyCommandTests();
  testWidgets('click selects, Shift+click and Escape deselect', (t) async {
    final c = await _pump(t, _drawing());
    expect(c.tool, CadTool.select);
    await _click(t, _g(t, c, const Offset(30, 0.2)));
    expect(c.selection.single, isA<CadLine>());
    await _click(t, _g(t, c, const Offset(100, 30)));
    expect(c.selection, hasLength(2));
    expect(c.grips, hasLength(6));

    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await _click(t, _g(t, c, const Offset(100, 30)));
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(c.selection, hasLength(1));

    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.selection, isEmpty);

    // Tapping empty space clears too, where there is no Escape key.
    await _click(t, _g(t, c, const Offset(30, 0.2)));
    await t.tapAt(_g(t, c, const Offset(20, 40)));
    await t.pump(const Duration(milliseconds: 500));
    expect(c.selection, isEmpty);
    expect(c.placingSelection, isFalse);
  });

  testWidgets('window and crossing selection by mouse drag', (t) async {
    final c = await _pump(t, _drawing());
    // Left to right: only what's wholly inside (the circle).
    await _mouseDrag(
      t,
      _g(t, c, const Offset(35, 45)),
      _g(t, c, const Offset(65, 5)),
    );
    expect(c.selection.single, isA<CadCircle>());
    c.clearSelection();
    // Right to left: anything touched (the circle and the bottom line).
    await _mouseDrag(
      t,
      _g(t, c, const Offset(65, 45)),
      _g(t, c, const Offset(45, -5)),
    );
    expect(c.selection, hasLength(2));
  });

  testWidgets('Delete erases the selection; undo and redo', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    await _click(t, _g(t, c, const Offset(30, 0.2)));
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(d.modelSpace, hasLength(2));
    expect(c.session.dirty, isTrue);
    expect(c.undo(), isTrue);
    expect(d.modelSpace, hasLength(3));
    expect(c.redo(), isTrue);
    expect(d.modelSpace, hasLength(2));
  });

  testWidgets('LINE from the command line with snaps and typed points', (
    t,
  ) async {
    final d = _drawing();
    final typed = <String>[];
    final c = await _pump(t, d, typed: typed);
    // Typing goes to the host's command line.
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    expect(typed, ['l']);

    expect(c.commandInput('L'), isTrue);
    expect(c.command!.name, 'LINE');
    // Click near the end of the first line: endpoint snap.
    await _click(t, _g(t, c, const Offset(1, 1)));
    expect(c.command!.base, Offset.zero);
    // Hover shows a preview and readout.
    c.hover(c.toScreen(const Offset(0, 40)));
    expect(c.command!.preview(c.cursorWorld!), hasLength(1));
    expect(c.command!.readout(c.cursorWorld!), contains('<'));
    // Typed relative and polar points.
    c.commandInput('@0,40');
    c.commandInput('@10<0');
    expect(d.modelSpace, hasLength(5));
    final last = d.modelSpace.last as CadLine;
    expect(last.end.x, closeTo(10, 1e-9));
    expect(last.end.y, closeTo(40, 1e-9));
    // Close back to the start, which ends the command.
    c.commandInput('c');
    expect(c.command, isNull);
    expect(d.modelSpace, hasLength(6));
    // Enter repeats the last command; Escape cancels it.
    c.enter();
    expect(c.command!.name, 'LINE');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.command, isNull);
    expect(c.history, contains('*Cancel*'));
  });

  testWidgets('direct distance entry and ortho', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.orthoOn = true;
    c.runCommand('LINE');
    c.commandInput('200,200');
    // Cursor up and slightly right: ortho makes it vertical.
    c.hover(c.toScreen(const Offset(203, 260)));
    expect(c.pointer.value!.ortho, const Offset(200, 260));
    c.commandInput('25');
    final l = d.modelSpace.last as CadLine;
    expect(l.end.x, closeTo(200, 1e-9));
    expect(l.end.y, closeTo(225, 1e-9));
    await t.sendKeyEvent(LogicalKeyboardKey.f8);
    expect(c.orthoOn, isFalse);
    await t.sendKeyEvent(LogicalKeyboardKey.f3);
    expect(c.osnapOn, isTrue);
  });

  testWidgets('MOVE, COPY, ROTATE, SCALE and MIRROR the selection', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.select([d.modelSpace[2]]); // the circle
    c.runCommand('M');
    c.commandInput('50,25');
    c.hover(c.toScreen(const Offset(60, 25)));
    expect(c.command!.previewMatrix(c.cursorWorld!), isNotNull);
    await t.pump();
    c.commandInput('60,25');
    expect((d.modelSpace[2] as CadCircle).center, const CadVec3(60, 25));
    expect(c.selection.single, same(d.modelSpace[2]));

    c.runCommand('CO');
    c.commandInput('0,0');
    c.commandInput('0,10');
    c.commandInput('0,20');
    c.enter();
    expect(d.modelSpace, hasLength(5));

    c.select([d.modelSpace[0]]);
    c.runCommand('RO');
    c.commandInput('0,0');
    c.commandInput('90');
    final r = d.modelSpace[0] as CadLine;
    expect(r.end.x, closeTo(0, 1e-9));
    expect(r.end.y, closeTo(100, 1e-9));

    c.runCommand('SC');
    c.commandInput('0,0');
    c.commandInput('0.5');
    expect((d.modelSpace[0] as CadLine).end.y, closeTo(50, 1e-9));

    c.runCommand('MI');
    c.commandInput('-10,0');
    c.commandInput('-10,10');
    expect(c.command!.keywords, ['Yes', 'No']);
    c.commandInput('Y');
    expect(c.command, isNull);
    expect((d.modelSpace[0] as CadLine).end.x, closeTo(-20, 1e-9));
    expect(d.modelSpace, hasLength(5));
  });

  testWidgets('commands ask for objects when nothing is selected', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    c.runCommand('E');
    expect(c.command!.selecting, isTrue);
    expect(c.command!.prompt, 'Select objects');
    await _click(t, _g(t, c, const Offset(30, 0.2)));
    expect(c.selection, hasLength(1));
    c.enter();
    expect(d.modelSpace, hasLength(2));
    expect(c.command, isNull);
    // Enter with nothing selected just ends it.
    c.runCommand('M');
    c.enter();
    expect(c.command, isNull);
  });

  testWidgets('drawing commands: circle, arc, rectangle, pline, text, point', (
    t,
  ) async {
    final d = CadDrawing(layers: {'0': const CadLayer('0')});
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.runCommand('C');
    c.commandInput('0,0');
    c.commandInput('5');
    expect((d.modelSpace.last as CadCircle).radius, 5);

    c.runCommand('A');
    c.commandInput('10,0');
    c.commandInput('0,10');
    c.hover(c.toScreen(const Offset(-10, 0)));
    expect(c.command!.preview(const Offset(-10, 0)), hasLength(1));
    c.commandInput('-10,0');
    final a = d.modelSpace.last as CadArc;
    expect(a.radius, closeTo(10, 1e-9));
    expect(a.startAngle, closeTo(0, 1e-9));
    expect(a.endAngle, closeTo(math.pi, 1e-9));

    c.runCommand('REC');
    c.commandInput('0,0');
    c.commandInput('@20,10');
    final r = d.modelSpace.last as CadPolyline;
    expect(r.closed, isTrue);
    expect(r.vertices[2].x, 20);

    c.runCommand('PL');
    c.commandInput('0,0');
    c.commandInput('10,0');
    c.commandInput('10,10');
    c.commandInput('u');
    c.commandInput('5,5');
    c.enter();
    final pl = d.modelSpace.last as CadPolyline;
    expect(pl.vertices, hasLength(3));
    expect(pl.vertices.last.x, 5);

    c.runCommand('T');
    c.commandInput('0,-20');
    c.commandInput('2.5');
    c.enter(); // rotation 0
    expect(c.command!.acceptsText, isTrue);
    c.commandInput('Hello');
    c.commandInput('World');
    c.commandInput('');
    final texts = d.modelSpace.whereType<CadText>().toList();
    expect(texts.map((x) => x.text), ['Hello', 'World']);
    expect(texts[1].position.y, lessThan(texts[0].position.y));

    c.runCommand('PO');
    c.commandInput('1,1');
    c.enter();
    expect(d.modelSpace.last, isA<CadPoint>());

    expect(c.commandInput('NOPE'), isFalse);
    expect(c.history.last, contains('Unknown command'));
  });

  testWidgets('OFFSET a line and a rectangle', (t) async {
    final d = CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [
        _line(0, 0, 100, 0),
        const CadPolyline(
          CadEntityProps(),
          vertices: [
            CadPolylineVertex(200, 0),
            CadPolylineVertex(300, 0),
            CadPolylineVertex(300, 100),
            CadPolylineVertex(200, 100),
          ],
          closed: true,
        ),
      ],
    );
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.runCommand('O');
    c.commandInput('10');
    await _click(t, _g(t, c, const Offset(50, 0)));
    await _click(t, _g(t, c, const Offset(50, 30)));
    final l = d.modelSpace.last as CadLine;
    expect(l.start.y, closeTo(10, 1e-9));
    // Inside the rectangle: it shrinks.
    await _click(t, _g(t, c, const Offset(300, 50)));
    await _click(t, _g(t, c, const Offset(250, 50)));
    final r = d.modelSpace.last as CadPolyline;
    expect(r.vertices.first.x, closeTo(210, 1e-9));
    expect(r.vertices.first.y, closeTo(10, 1e-9));
    c.enter();
    expect(c.command, isNull);
    expect(c.offsetDistance, 10);
  });

  testWidgets('dragging a grip stretches a line end', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.select([d.modelSpace[0]]);
    await t.pump();
    await _mouseDrag(
      t,
      _g(t, c, const Offset(100, 0)),
      _g(t, c, const Offset(80, 20)),
    );
    final l = d.modelSpace[0] as CadLine;
    expect(l.end.x, closeTo(80, 1));
    expect(l.end.y, closeTo(20, 1));
    expect(c.selection.single, same(l));
    expect(c.session.undoLabel, 'Grip edit');
  });

  testWidgets('right-click is Enter in a command; double-click edits', (
    t,
  ) async {
    final d = _drawing();
    final edits = <CadEntity>[];
    final c = await _pump(t, d, doubleTapped: edits);
    c.runCommand('PL');
    c.commandInput('0,100');
    c.commandInput('10,100');
    await _click(t, _g(t, c, const Offset(20, 40)), buttons: kSecondaryButton);
    expect(c.command, isNull);
    expect(d.modelSpace.last, isA<CadPolyline>());

    final at = _g(t, c, const Offset(30, 0.2));
    final g1 = await t.startGesture(at, kind: PointerDeviceKind.mouse);
    await g1.up();
    await t.pump(const Duration(milliseconds: 50));
    final g2 = await t.startGesture(at, kind: PointerDeviceKind.mouse);
    await g2.up();
    await t.pump(const Duration(milliseconds: 500));
    expect(edits.single, same(d.modelSpace[0]));
  });

  testWidgets('double-click in a reference edits its own space', (t) async {
    final model = <CadEntity>[
      _line(10, 10, 90, 10),
      _line(0, 0, 100, 0, 'FRAME'),
    ];
    final ref = CadInsert(
      const CadEntityProps(),
      block: 'view',
      position: const CadVec3(200, 100),
      scale: const CadVec3(0.5, 0.5, 0.5),
      rotation: math.pi / 2,
      clip: const [
        CadVec3(150, 100),
        CadVec3(200, 100),
        CadVec3(200, 150),
        CadVec3(150, 150),
      ],
    );
    final plain = CadInsert(
      const CadEntityProps(),
      block: 'B',
      position: const CadVec3(150, 180),
    );
    final d = CadDrawing(
      modelSpace: model,
      initialLayout: 'Sheet',
      layouts: [const CadLayout('Sheet', block: 'sheet')],
      blocks: {
        'model': CadBlock('model', entities: model),
        'view': CadBlock(
          'view',
          entities: [model.first],
          viewOf: 'model',
          hiddenLayers: {'FRAME'},
        ),
        'B': CadBlock('B', entities: [_line(0, 0, 10, 0)]),
        'sheet': CadBlock(
          'sheet',
          entities: [ref, plain, _line(150, 90, 200, 90)],
        ),
      },
    );
    final edits = <CadEntity>[];
    final c = await _pump(t, d, doubleTapped: edits);
    final sheet = c.space;
    Future<void> doubleClick(Offset at) async {
      for (var i = 0; i < 2; i++) {
        final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
        await g.up();
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pump(const Duration(milliseconds: 500));
    }

    // (40, 10) in the model, turned and halved.
    const shown = Offset(195, 120);
    final screen = c.toScreen(shown), scale = c.scale;
    c.hover(screen);
    await t.pump();
    expect(c.pointer.value!.hover, same(ref));
    await _click(t, _g(t, c, shown));
    expect(c.selection.single, same(ref));

    await doubleClick(_g(t, c, shown));
    expect(c.space, const CadModelSpace());
    expect(edits, isEmpty);
    expect(c.selection.single, same(model.first));
    expect(c.scale, closeTo(scale / 2, 1e-9));
    expect(
      (c.toScreen(const Offset(40, 10)) - screen).distance,
      lessThan(1e-6),
    );

    // The sheet follows an edit made there.
    c.transformSelection(CadTransforms.move(0, 10));
    c.space = sheet;
    c.zoomExtents();
    await t.pump();
    expect(c.entityAt(shown), isNull);
    expect(c.entityAt(const Offset(190, 120)), same(ref));

    // Any other block goes to the host.
    await doubleClick(_g(t, c, const Offset(155, 180)));
    expect(edits.single, same(plain));
    expect(c.space, sheet);
    expect(
      CadViewController(d, editable: false).openReference(ref, screen),
      isFalse,
    );
  });

  testWidgets('double-click in a viewport works on the model in it', (t) async {
    final hit = _line(10, 10, 90, 10);
    CadViewport view(double x, {bool on = true}) => CadViewport(
      const CadEntityProps(),
      center: CadVec3(x, 0),
      width: 50,
      height: 50,
      viewCenter: const CadVec3(-10, 30),
      viewTarget: const CadVec3(0, 10),
      viewHeight: 100,
      twist: math.pi / 2,
      on: on,
    );
    final d = CadDrawing(
      modelSpace: [hit],
      initialLayout: 'S',
      layouts: [const CadLayout('S', block: 'S')],
      blocks: {
        'S': CadBlock(
          'S',
          entities: [
            view(300),
            view(0),
            view(100, on: false),
            _line(-30, -40, 330, -40),
          ],
        ),
      },
    );
    final c = await _pump(t, d);
    // (40, 10) in the model: (0, 40) from there turned a quarter, halved.
    const shown = Offset(5, 5);
    final screen = c.toScreen(shown), scale = c.scale;
    for (final x in [300.0, 100.0, 200.0]) {
      expect(c.openViewport(c.toScreen(Offset(x, 0))), isFalse);
    }
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(
        _g(t, c, shown),
        kind: PointerDeviceKind.mouse,
      );
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(c.layout!.name, 'S');
    expect(c.entities, same(d.modelSpace));
    expect(c.sheetScale, scale);
    expect(c.scale, closeTo(scale / 2, 1e-9));
    expect(c.rotation, closeTo(math.pi / 2, 1e-12));
    expect(c.entityAt(c.toWorld(screen)), same(hit));
    expect(
      (c.toScreen(const Offset(40, 10)) - screen).distance,
      lessThan(1e-6),
    );
    expect(c.openViewport(screen), isFalse, reason: 'already in it');

    // Again beside it goes back to the sheet.
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(
        t.getTopLeft(find.byType(CadView)) +
            c.activeViewportRect!.topLeft -
            const Offset(20, 20),
        kind: PointerDeviceKind.mouse,
      );
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(c.activeViewport, isNull);
    expect(c.toScreen(shown), screen);
  });

  testWidgets('hover shows rollover and snap markers', (t) async {
    final c = await _pump(t, _drawing());
    c.hover(c.toScreen(const Offset(30, 0.1)));
    expect(c.pointer.value!.hover, isA<CadLine>());
    await t.pump();
    c.runCommand('L');
    c.hover(c.toScreen(const Offset(50.3, 25.2)));
    expect(c.pointer.value!.snapMode, CadOsnapMode.center);
    await t.pump();
    c.hover(c.toScreen(const Offset(49, 0.3)));
    expect(c.pointer.value!.snapMode, CadOsnapMode.midpoint);
    await t.pump();
    c.hover(null);
    expect(c.pointer.value, isNull);
  });

  testWidgets('select all, layer properties and current layer', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    c.selectAll();
    expect(c.selection, hasLength(3));
    c.setSelectionProps((p) => p.copyWith(layer: 'NEW'));
    expect(d.modelSpace.every((e) => e.props.layer == 'NEW'), isTrue);
    expect(d.layer('NEW'), isNotNull, reason: 'created on demand');
    expect(c.selection, hasLength(3));
    c.currentLayer = 'A';
    expect(c.newProps.layer, 'A');
    c.currentLayer = 'MISSING';
    expect(c.currentLayer, '0');
  });

  testWidgets('selecting keeps order and drops repeats', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    final [a, b, e, ...] = d.modelSpace;
    c.select([b, a, b]);
    expect(c.selection, [same(b), same(a)]);
    c.select([a, e, e], add: true);
    expect(c.selection, [same(b), same(a), same(e)]);
  });

  testWidgets('read-only controllers keep the pan tool', (t) async {
    final c = CadViewController(_drawing(), editable: false);
    expect(c.tool, CadTool.pan);
    expect(c.runCommand('L'), isFalse);
    expect(c.grips, isEmpty);
    c.dispose();
  });

  test('parsePoint forms', () {
    expect(parsePoint('3,4', null), const Offset(3, 4));
    expect(parsePoint('@1,1', const Offset(2, 2)), const Offset(3, 3));
    final p = parsePoint('@10<90', Offset.zero)!;
    expect(p.dx, closeTo(0, 1e-9));
    expect(p.dy, closeTo(10, 1e-9));
    expect(parsePoint('10<0', null), const Offset(10, 0));
    expect(parsePoint('abc', null), isNull);
    expect(parsePoint('1,x', null), isNull);
  });

  test('arc and circle through points', () {
    expect(
      circleThrough(Offset.zero, const Offset(1, 1), const Offset(2, 2)),
      isNull,
    );
    final cw = arcThrough(
      const CadEntityProps(),
      const Offset(-10, 0),
      const Offset(0, 10),
      const Offset(10, 0),
    )!;
    // Clockwise input becomes a counter-clockwise arc from the end.
    expect(cw.startAngle, closeTo(0, 1e-9));
    expect(cw.endAngle, closeTo(math.pi, 1e-9));
  });
}

/// What a display list draws, comparable across rebuilds.
List<String> _signature(List<CadPrimitive> ps) => [
  for (final p in ps)
    '${p.runtimeType} ${p.layer} ${p.color} ${p.bounds}'
        '${p is CadClipGroup ? _signature(p.children) : ''}',
];

void spliceTests() {
  testWidgets('incremental redraw matches a full rebuild', (t) async {
    final d = CadDrawing(
      layers: {'0': const CadLayer('0'), 'H': const CadLayer('H')},
      blocks: {
        'B': CadBlock('B', entities: [_line(0, 0, 5, 5)]),
      },
      modelSpace: [
        _line(0, 0, 10, 0),
        const CadHatch(
          CadEntityProps(layer: 'H'),
          solid: true,
          loops: [
            [
              CadPolylineVertex(0, 0),
              CadPolylineVertex(10, 0),
              CadPolylineVertex(10, 10),
            ],
          ],
        ),
        const CadInsert(CadEntityProps(), block: 'B', position: CadVec3(20, 0)),
        _line(0, 5, 10, 5),
      ],
    );
    final c = CadViewController(d);
    void check(String what) {
      final full = CadDisplayListBuilder(d).buildModel();
      expect(
        _signature(c.displayList.primitives),
        _signature(full.primitives),
        reason: what,
      );
    }

    c.select([d.modelSpace[1]]);
    c.transformSelection(CadTransforms.move(3, 3));
    check('move hatch');
    c.select([d.modelSpace[2], d.modelSpace[0]]);
    c.transformSelection(CadTransforms.rotate(0, 0, 1), copy: true);
    check('copy');
    c.eraseSelection();
    check('erase');
    c.addEntities([_line(1, 1, 2, 2, 'NEWLAYER')]);
    check('add on a new layer');
    expect(c.displayList.layers, contains('NEWLAYER'));
    while (c.undo()) {
      check('undo');
    }
    while (c.redo()) {
      check('redo');
    }
    c.dispose();
  });
}

void modifyCommandTests() {
  CadDrawing cross() => CadDrawing(
    layers: {'0': const CadLayer('0')},
    modelSpace: [
      _line(0, 0, 100, 0),
      _line(30, -20, 30, 20),
      _line(70, -20, 70, 20),
    ],
  );

  testWidgets('TRIM and EXTEND by picking', (t) async {
    final d = cross();
    final c = await _pump(t, d);
    c.runCommand('TR');
    expect(c.command!.picksObjects, isTrue);
    // Between the two edges: the middle goes.
    await _click(t, _g(t, c, const Offset(50, 0)));
    expect(
      d.modelSpace.whereType<CadLine>().where(
        (l) => l.start.y == 0 && l.end.y == 0,
      ),
      hasLength(2),
    );
    // A miss and an uncut object say so.
    c.tapAt(c.toScreen(const Offset(50, 50)));
    c.enter();
    expect(c.command, isNull);

    final d2 = CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [_line(0, 0, 50, 0), _line(80, -20, 80, 20)],
    );
    final c2 = await _pump(t, d2);
    c2.runCommand('EX');
    c2.tapAt(c2.toScreen(const Offset(45, 0)));
    expect((d2.modelSpace.first as CadLine).end.x, closeTo(80, 1e-9));
    c2.tapAt(c2.toScreen(const Offset(80, 10)));
    expect(c2.history.last, contains('No boundary'));
    c2.addEntities([_line(0, 30, 10, 30)]);
    c2.runCommand('TR');
    c2.tapAt(c2.toScreen(const Offset(5, 30)));
    expect(c2.history.last, contains('cutting edge'));
  });

  testWidgets('FILLET with a radius', (t) async {
    final d = CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [_line(0, 0, 40, 0), _line(50, 10, 50, 40)],
    );
    final c = await _pump(t, d);
    c.runCommand('F');
    expect(c.command!.keywords, ['Polyline', 'Radius', 'Multiple']);
    c.commandInput('R');
    c.commandInput('5');
    expect(c.filletRadius, 5);
    c.tapAt(c.toScreen(const Offset(20, 0)));
    c.tapAt(c.toScreen(const Offset(50, 30)));
    expect(c.command, isNull);
    expect(d.modelSpace, hasLength(3));
    final arc = d.modelSpace.last as CadArc;
    expect(arc.center.x, closeTo(45, 1e-9));
    expect(arc.center.y, closeTo(5, 1e-9));
    // Nothing to round: a note, still waiting.
    c.addEntities([const CadPoint(CadEntityProps(), position: CadVec3(0, 30))]);
    c.runCommand('F');
    c.tapAt(c.toScreen(const Offset(0, 30)));
    expect(c.history.last, contains('works on lines, arcs'));
    expect(c.command, isNotNull);
    c.cancel();
  });

  testWidgets('EXPLODE, ARRAY and ARRAYPOLAR', (t) async {
    final d = CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [
        const CadPolyline(
          CadEntityProps(),
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(10, 0),
            CadPolylineVertex(10, 10),
          ],
        ),
      ],
    );
    final c = await _pump(t, d);
    c.select([d.modelSpace.first]);
    c.runCommand('X');
    expect(d.modelSpace, hasLength(2));
    expect(c.selection, hasLength(2));
    c.select([d.modelSpace.first]);
    c.runCommand('AR');
    c.commandInput('2');
    c.commandInput('3');
    c.commandInput('20');
    c.commandInput('30');
    expect(d.modelSpace, hasLength(2 + 5));
    c.select([d.modelSpace.first]);
    c.runCommand('ARRAYPOLAR');
    c.commandInput('0,0');
    c.enter(); // 6 items
    c.enter(); // full circle
    expect(d.modelSpace, hasLength(7 + 5));
    c.select([d.modelSpace.first]);
    c.runCommand('AR');
    c.enter();
    c.enter();
    c.enter();
    c.enter();
    expect(d.modelSpace, hasLength(12 + 3));
    c.select([d.modelSpace.first]);
    c.runCommand('X');
    expect(c.history.last, contains('Nothing'));
  });
}

void layerTests() {
  testWidgets('new layer, current, colour and lock', (t) async {
    final d = _drawing();
    final c = await _pump(t, d);
    expect(c.addLayer('Walls'), isTrue);
    expect(c.addLayer('walls'), isFalse);
    expect(c.addLayer('  '), isFalse);
    expect(c.currentLayer, 'Walls');
    expect(c.listedLayers, containsAll(['0', 'A', 'Walls']));
    c.setLayerColor('Walls', const CadIndexColor(1));
    expect(d.layer('Walls')!.color, const CadIndexColor(1));
    // Locked layers draw but can't be picked.
    c.setLayerLocked('A', true);
    expect(c.entityAt(const Offset(30, 0)), isNull);
    c.selectAll();
    expect(c.selection, isEmpty);
    c.undo();
    expect(c.entityAt(const Offset(30, 0)), isNotNull);
    c.undo();
    c.undo();
    expect(d.layer('Walls'), isNull);
    expect(c.currentLayer, '0');
  });

  testWidgets('layer panel menu and new-layer dialog', (t) async {
    final d = _drawing();
    final c = CadViewController(d);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 320, child: CadLayerList(controller: c)),
        ),
      ),
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget); // layer 0
    await t.tap(find.byTooltip('New layer'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'A');
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(find.text('A layer with that name exists'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'Doors');
    await t.tap(find.text('Create'));
    await t.pumpAndSettle();
    expect(c.currentLayer, 'Doors');
    await t.tap(find.byTooltip('Layer options').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Lock'));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    c.dispose();
  });
}

void draftingAidTests() {
  testWidgets('polar tracking, grid and grid snap', (t) async {
    final d = CadDrawing(layers: {'0': const CadLayer('0')});
    final c = await _pump(t, d);
    c.osnapOn = false;
    expect(c.polarOn, isTrue);
    c.runCommand('L');
    c.commandInput('0,0');
    // Just off the 45° ray: locks onto it.
    final near45 = Offset(100, 100 + 2 / c.scale);
    c.hover(c.toScreen(near45));
    final p = c.pointer.value!;
    expect(p.polarAngle, closeTo(math.pi / 4, 1e-9));
    expect(p.point.dx, closeTo(p.point.dy, 1e-9));
    await t.pump();
    // Far off any ray: free.
    c.hover(c.toScreen(const Offset(100, 60)));
    expect(c.pointer.value!.polarAngle, isNull);
    // Ortho turns polar off and back.
    await t.sendKeyEvent(LogicalKeyboardKey.f8);
    expect((c.orthoOn, c.polarOn), (true, false));
    await t.sendKeyEvent(LogicalKeyboardKey.f10);
    expect((c.orthoOn, c.polarOn), (false, true));
    c.cancel();

    await t.sendKeyEvent(LogicalKeyboardKey.f7);
    expect(c.gridOn, isFalse);
    await t.pump();
    final g = c.gridSpacing;
    expect(g * c.scale, greaterThanOrEqualTo(12));
    expect(g * c.scale, lessThan(12 * 2.5 + 1e-9));
    await t.sendKeyEvent(LogicalKeyboardKey.f9);
    c.polarOn = false;
    c.runCommand('L');
    c.hover(c.toScreen(Offset(g * 3.2, g * 1.9)));
    expect(c.pointer.value!.point.dx, closeTo(g * 3, 1e-9));
    expect(c.pointer.value!.point.dy, closeTo(g * 2, 1e-9));
  });
}

void dimensionTests() {
  testWidgets('DIMLINEAR picks horizontal or vertical; DIMALIGNED', (t) async {
    final d = CadDrawing(layers: {'0': const CadLayer('0')});
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.polarOn = false;
    c.runCommand('DLI');
    c.commandInput('0,0');
    c.commandInput('100,40');
    c.hover(c.toScreen(const Offset(50, 80)));
    expect(c.command!.preview(c.cursorWorld!), isNotEmpty);
    c.commandInput('50,80');
    String shown(CadEntity e) =>
        (e as CadDimension).picture.whereType<CadMText>().single.text;
    expect(shown(d.modelSpace.single), '100');
    // To the side: vertical.
    c.runCommand('DLI');
    c.commandInput('0,0');
    c.commandInput('100,40');
    c.commandInput('150,20');
    expect(shown(d.modelSpace.last), '40');
    c.runCommand('DAL');
    c.commandInput('0,0');
    c.commandInput('30,40');
    c.commandInput('0,40');
    expect(shown(d.modelSpace.last), '50');
    c.undo();
    expect(d.modelSpace, hasLength(2));
    expect(d.blocks, isEmpty);
  });

  testWidgets('a dimension follows SCALE, STRETCH and MIRROR', (t) async {
    final d = CadDrawing(layers: {'0': const CadLayer('0')});
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.polarOn = false;
    c.runCommand('DLI');
    for (final p in ['0,0', '100,0', '50,30']) {
      c.commandInput(p);
    }
    CadMText text() => (d.modelSpace.single as CadDimension).picture
        .whereType<CadMText>()
        .single;
    void run(String name, List<String> input) {
      c.select([d.modelSpace.single]);
      c.runCommand(name);
      for (final i in input) {
        c.commandInput(i);
      }
      expect(c.command, isNull, reason: name);
    }

    run('SC', ['0,0', '2']);
    expect(text().text, '200');
    c.undo();
    expect(text().text, '100');

    c.clearSelection();
    c.runCommand('S');
    for (final i in ['110,40', '90,-10', '0,0', '25,0']) {
      c.commandInput(i);
    }
    expect(text().text, '125');
    c.undo();

    run('MI', ['0,0', '0,10', 'Y']);
    expect(text().text, '100');
    expect(text().xAxis.x, closeTo(1, 1e-9));
    expect(text().position.x, closeTo(-50, 1e-6));
  });
}

void dimensionKindTests() {
  Future<CadViewController> start(
    WidgetTester t, [
    List<CadEntity> entities = const [],
  ]) async {
    final c = await _pump(
      t,
      CadDrawing(layers: {'0': const CadLayer('0')}, modelSpace: [...entities]),
    );
    c.osnapOn = false;
    c.polarOn = false;
    return c;
  }

  void type(CadViewController c, List<String> input) =>
      input.forEach(c.commandInput);
  String shown(CadViewController c) => (c.entities.last as CadDimension).picture
      .whereType<CadMText>()
      .single
      .text;

  testWidgets('new dimensions are as big as the last one', (t) async {
    final c = await start(t, [_line(0, 0, 100, 0)]);
    const site = CadDimStyle('Site', {CadDimVar.textHeight: 0.25});
    final big = site.withValues({CadDimVar.textHeight: 20.0});
    c.addEntities([
      newLinearDimension(
        const CadEntityProps(),
        p1: CadVec3.zero,
        p2: const CadVec3(100, 0),
        at: const CadVec3(50, -50),
        direction: 0,
        style: big,
      )!,
    ], define: const CadDefinitions(dimStyles: [site]));
    double height() => (c.entities.last as CadDimension).style.textHeight;
    expect(c.dimStyle!.textHeight, 0.25);
    type(c, ['DLI', '0,0', '100,0', '50,-90']);
    expect(height(), 20);
    // The style itself, once chosen.
    c.useDimStyle('Site');
    type(c, ['DLI', '0,0', '100,0', '50,-120']);
    expect(height(), 0.25);
  });

  testWidgets('dimensions on a sheet give the size of the model', (t) async {
    const site = CadDimStyle('Site', {
      CadDimVar.textHeight: 200.0,
      CadDimVar.lengthFactor: 2.0,
      CadDimVar.decimals: 0,
    });
    final d = CadDrawing(
      modelSpace: [_line(0, 0, 5000, 0)],
      layouts: [const CadLayout('S', block: 'S', unitsPerMm: 1)],
      dimStyles: {'Site': site},
      blocks: {
        'S': CadBlock(
          'S',
          entities: [
            ...const [
              CadViewport(
                CadEntityProps(),
                center: CadVec3(150, 100),
                width: 300,
                height: 200,
                viewCenter: CadVec3.zero,
                viewHeight: 200,
              ),
              CadViewport(
                CadEntityProps(),
                center: CadVec3(150, 100),
                width: 200,
                height: 100,
                viewCenter: CadVec3(2500, 0),
                viewHeight: 5000,
              ),
              CadLine(
                CadEntityProps(),
                start: CadVec3(80, 120),
                end: CadVec3(180, 120),
              ),
            ],
          ],
        ),
      },
    );
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.polarOn = false;
    c.textHeight = 300;
    c.space = CadLayoutSpace(d.layouts.single);
    await t.pump();
    expect(c.textHeight, 2.5, reason: 'sheets have a text height of their own');
    CadDimension last() => c.entities.last as CadDimension;

    // Seen through the viewport at 1:50, then the frame of that, then a line
    // of the sheet over it.
    type(c, ['DLI', '100,100', '200,100', '150,90']);
    expect(last().style.textHeight, 2.5);
    expect(shown(c), '5000');
    type(c, ['DLI', '50,50', '250,50', '150,40']);
    expect(shown(c), '200');
    type(c, ['DLI', '80,120', '180,120', '150,130']);
    expect(shown(c), '100');

    // In a style meant for the model, which then stays as readable.
    c.useDimStyle('Site');
    type(c, ['DLI', '100,100', '200,100', '150,80']);
    expect(last().style.textHeight * last().style.scale, 2.5);
    expect(shown(c), '10000');
    c.enterViewport(c.viewportAt(c.toScreen(const Offset(150, 100)))!);
    expect(c.textHeight, 300);
    type(c, ['DLI', '0,0', '5000,0', '2500,-500']);
    expect(last().style, site);
  });

  testWidgets('dimensions on a sheet follow the model', (t) async {
    const frozen = CadLine(
      CadEntityProps(layer: 'F'),
      start: CadVec3(1000, 0),
      end: CadVec3(1000, 900),
    );
    final d = CadDrawing(
      modelSpace: [_line(0, 0, 5000, 0), frozen],
      layers: {'F': const CadLayer('F')},
      layouts: [const CadLayout('S', block: 'S', unitsPerMm: 1)],
      blocks: {
        'S': CadBlock(
          'S',
          entities: [
            const CadViewport(
              CadEntityProps(),
              center: CadVec3(150, 100),
              width: 300,
              height: 200,
              viewCenter: CadVec3.zero,
              viewHeight: 200,
            ),
            const CadViewport(
              CadEntityProps(),
              center: CadVec3(150, 100),
              width: 200,
              height: 100,
              viewCenter: CadVec3(2500, 0),
              viewHeight: 5000,
              frozenLayers: ['f'],
            ),
          ],
        ),
      },
    );
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.polarOn = false;
    c.space = CadLayoutSpace(d.layouts.single);
    await t.pump();
    final sheet = d.block('S')!.entities;
    String number(int i) => sheet
        .whereType<CadDimension>()
        .elementAt(i)
        .picture
        .whereType<CadMText>()
        .single
        .text;
    int links(int i) =>
        sheet.whereType<CadDimension>().elementAt(i).links.nonNulls.length;

    type(c, ['DLI', '100,100', '200,100', '150,90']);
    expect(number(0), '5000');
    expect(links(0), 2);
    // Goes on from there to a point on nothing.
    type(c, ['DCO', '220,100', '']);
    expect(number(1), '1000');
    expect(links(1), 1);
    // Only on what is frozen in this view.
    type(c, ['DLI', '120,100', '120,118', '110,110']);
    expect(number(2), '900');
    expect(links(2), 0);

    // Edited inside the viewport, which it is zoomed in as well.
    c.enterViewport(c.viewportAt(c.toScreen(const Offset(150, 100)))!);
    await t.pump();
    c.addEntities([_line(0, 900, 4000, 900)]);
    c.zoomExtents();
    await t.pump();
    expect(number(0), '5000');
    expect(number(1), '1000');
    c.select([d.modelSpace.first]);
    type(c, ['SC', '0,0', '0.5']);
    await t.pump();
    expect(number(0), '2500');
    c.undo();
    expect(number(0), '5000');
    c.leaveViewport();
    await t.pump();

    // And from the model.
    c.space = const CadModelSpace();
    await t.pump();
    c.select([d.modelSpace.first]);
    type(c, ['SC', '0,0', '2']);
    expect(number(0), '10000');
  });

  testWidgets('Enter after the window of STRETCH goes on', (t) async {
    final c = await start(t, [_line(0, 0, 100, 0)]);
    type(c, ['S', '120,10', '80,-10', '']);
    expect(c.command, isNotNull);
    type(c, ['0,0', '20,0']);
    expect(c.command, isNull);
    expect((c.entities.single as CadLine).end, const CadVec3(120, 0));
    type(c, ['S', '']);
    expect(c.command, isNull);
  });

  testWidgets('new dimensions follow what they measure', (t) async {
    final c = await start(t, [
      _line(0, 0, 100, 0),
      const CadCircle(CadEntityProps(), center: CadVec3(50, 50), radius: 20),
    ]);
    type(c, ['DLI', '0,0', '100,0', '50,-20']);
    type(c, ['DBA', '50,50', '']);
    expect(shown(c), '50');
    c.runCommand('DRA');
    c.command!.point(const Offset(70, 50));
    c.command!.point(const Offset(90, 50));
    expect(shown(c), 'R20');

    final [line, circle, across, half, radius] = [...c.entities];
    c.select([across, circle]);
    c.replaceEntities({line: _line(0, 0, 120, 0)}, label: 'Stretch');
    String text(int i) => (c.entities[i] as CadDimension).picture
        .whereType<CadMText>()
        .single
        .text;
    expect([text(2), text(3), text(4)], ['120', '50', 'R20']);
    // The one that followed stays selected.
    expect(c.selection, [same(c.entities[2]), same(circle)]);
    c.replaceEntities({
      circle: const CadCircle(
        CadEntityProps(),
        center: CadVec3(60, 50),
        radius: 30,
      ),
    }, label: 'Scale');
    expect([text(2), text(3), text(4)], ['120', '60', 'R30']);
    c.undo();
    c.undo();
    expect(c.entities, [
      for (final e in [line, circle, across, half, radius]) same(e),
    ]);
    // Not to what is hidden.
    c.setLayerVisible('0', false);
    expect(c.objectsAt(const [CadVec3.zero]), isEmpty);
  });

  testWidgets('new dimensions follow the current style', (t) async {
    final c = await start(t);
    void across(double y) => type(c, ['DLI', '0,$y', '10.26,$y', '5,${y + 5}']);
    double height() => (c.entities.last as CadDimension).picture
        .whereType<CadMText>()
        .single
        .height;

    // Without one, sized to the text height, which becomes Standard.
    c.textHeight = 3;
    expect(c.dimStyle, isNull);
    across(0);
    expect(height(), 3);
    expect(c.drawing.dimStyle('Standard')!.textHeight, 3);
    expect(c.dimStyle!.name, 'Standard');
    c.undo();
    expect(c.drawing.dimStyles, isEmpty);
    c.redo();

    // A chosen one counts from the next command.
    c.setDimStyles([
      const CadDimStyle('Site', {
        CadDimVar.textHeight: 1.5,
        CadDimVar.decimals: 0,
      }),
    ]);
    expect(c.dimStyle!.name, 'Standard');
    c.useDimStyle('site');
    across(20);
    expect((shown(c), height()), ('10', 1.5));

    // Editing it redraws them, and a selected one stays selected.
    c.select([c.entities.last]);
    c.setDimStyles([
      c.dimStyle!.withValues({CadDimVar.decimals: 1}),
    ]);
    expect(shown(c), '10.3');
    expect(c.selection.single, same(c.entities.last));
    c.undo();
    expect(shown(c), '10');
  });

  testWidgets('a drawing\'s Standard is sized to the text', (t) async {
    final c = await start(t);
    c.drawing.dimStyles['Standard'] = const CadDimStyle('Standard');
    c.textHeight = 3;
    type(c, ['DLI', '0,0', '10,0', '5,5']);
    expect((c.entities.last as CadDimension).style.textHeight, 3);
    expect(c.dimStyle, isNull);
    expect(c.drawing.dimStyle('Standard')!.values, isEmpty);
    c.useDimStyle('Standard');
    type(c, ['DLI', '0,0', '10,0', '5,5']);
    expect((c.entities.last as CadDimension).style.textHeight, 0.18);
  });

  testWidgets('DIMLINEAR offers the styles where the app has them', (t) async {
    final c = await start(t);
    c.runCommand('DLI');
    expect(c.command!.keywords, isNot(contains('Style')));
    var opened = 0;
    c.hostCommands['DIMSTYLE'] = () => opened++;
    expect(c.command!.keywords, contains('Style'));
    c.commandInput('S');
    expect(opened, 1);
  });

  testWidgets('DIMRADIUS and DIMDIAMETER', (t) async {
    final c = await start(t, [
      const CadCircle(CadEntityProps(), center: CadVec3(50, 50), radius: 20),
      _line(0, 0, 100, 0),
    ]);
    c.runCommand('DRA');
    expect(c.command!.picksObjects, isTrue);
    expect(c.command!.preview(Offset.zero), isEmpty);
    type(c, ['300,300', '50,0']); // nothing there, then a line
    expect(c.history.last, 'Pick an arc or a circle.');
    type(c, ['70,50']);
    expect(c.command!.prompt, 'Specify dimension line location');
    expect(c.command!.preview(const Offset(60, 60)), hasLength(1));
    expect(c.command!.readout(Offset.zero), isNull);
    type(c, ['50,50']); // no direction from the centre
    expect(c.command, isNotNull);
    type(c, ['100,50']);
    expect((c.command, shown(c)), (null, 'R20'));
    c.runCommand('DDI');
    type(c, ['50,70', '50,55']);
    expect(shown(c), 'Ø40');
    c.undo();
    expect(shown(c), 'R20');
  });

  testWidgets('DIMANGULAR', (t) async {
    final c = await start(t, [
      _line(0, 0, 100, 0),
      _line(0, 0, 0, 100),
      _line(0, 150, 100, 150),
      const CadArc(
        CadEntityProps(),
        center: CadVec3(200, 0),
        radius: 50,
        startAngle: 0,
        endAngle: math.pi / 3,
      ),
      const CadCircle(CadEntityProps(), center: CadVec3(400, 0), radius: 50),
      const CadPoint(CadEntityProps(), position: CadVec3(300, 100)),
    ]);
    c.runCommand('DAN');
    type(c, ['300,100']);
    expect(c.history.last, 'Pick an arc, a circle or a line.');
    type(c, ['500,500', '50,0']);
    expect(c.command!.prompt, 'Select second line');
    type(c, ['250,0']);
    expect(c.history.last, 'Pick a line.');
    type(c, ['50,150']);
    expect(c.history.last, contains('parallel'));
    type(c, ['0,50']);
    expect(c.command!.prompt, 'Specify dimension arc location');
    expect(c.command!.preview(const Offset(20, 20)), hasLength(1));
    type(c, ['20,20']);
    expect((c.command, shown(c)), (null, '90°'));

    c.runCommand('DAN');
    type(c, ['250,0', '270,20']);
    expect(shown(c), '60°');

    c.runCommand('DAN');
    type(c, ['450,0']);
    expect(c.command!.prompt, 'Specify second angle endpoint');
    type(c, ['400,80', '440,40']);
    expect(shown(c), '90°');

    c.runCommand('DAN');
    c.enter();
    expect(c.command!.prompt, 'Specify angle vertex');
    expect(c.command!.preview(Offset.zero), isEmpty);
    type(c, ['0,0', '0,0', '10,0']);
    expect(c.command!.preview(const Offset(0, 10)), hasLength(2));
    type(c, ['10,10', '20,5']);
    expect(shown(c), '45°');

    c.runCommand('DAN');
    type(c, ['50,0']);
    c.enter();
    expect(c.command, isNull);
  });

  testWidgets('DIMORDINATE', (t) async {
    final c = await start(t);
    c.runCommand('DOR');
    expect(c.command!.keyword('X'), isFalse);
    type(c, ['12,34']);
    expect(c.command!.preview(const Offset(12, 34)), isEmpty);
    type(c, ['@0,40']);
    expect(shown(c), '12');
    c.runCommand('DOR');
    type(c, ['12,34', 'Y', '12,80']);
    expect(shown(c), '34');
  });

  testWidgets('DIMCONTINUE and DIMBASELINE', (t) async {
    final c = await start(t);
    c.runCommand('DCO');
    expect(c.command, isNull);
    expect(c.history.last, 'There is no dimension to go on from yet.');

    c.runCommand('DLI');
    type(c, ['0,0', '100,0', '50,30']);
    c.runCommand('DCO');
    expect(c.command!.keywords, ['Select']);
    expect(c.command!.preview(const Offset(130, 0)), hasLength(1));
    expect(c.command!.readout(Offset.zero), isNull);
    type(c, ['130,0']);
    expect(shown(c), '30');
    type(c, ['170,0']);
    expect(shown(c), '40');
    type(c, ['U']);
    expect((c.entities.length, shown(c)), (2, '30'));
    type(c, ['190,0']);
    expect(shown(c), '60');
    c.enter();
    expect((c.command, c.entities.length), (null, 3));

    // From the left end of the first one.
    c.runCommand('DBA');
    type(c, ['S']);
    expect(c.command!.prompt, contains('dimension to go on from'));
    c.enter(); // back without picking
    type(c, ['S', '500,500', '20,30', '150,0']);
    expect(shown(c), '150');
    final at = (c.entities.last as CadDimension).points[2].y;
    expect(at, greaterThan(30));
    type(c, ['200,0']);
    expect(shown(c), '200');
    expect(
      (c.entities.last as CadDimension).points[2].y - at,
      closeTo(at - 30, 1e-9),
    );
    c.enter();

    // A selected dimension comes before the last one.
    c.select([c.entities.first]);
    c.runCommand('DCO');
    type(c, ['105,0']);
    expect(shown(c), '5');
    c.enter();
    c.addEntities([_line(0, -50, 10, -50)]);
    c.runCommand('DCO');
    type(c, ['S', '5,-50']);
    expect(c.history.last, contains("can't be continued"));
  });

  testWidgets('DIMLINEAR offers the other kinds', (t) async {
    final c = await start(t);
    for (final (typed, name) in [
      ('G', 'DIMALIGNED'),
      ('al', 'DIMALIGNED'),
      ('R', 'DIMRADIUS'),
      ('Diameter', 'DIMDIAMETER'),
      ('A', 'DIMANGULAR'),
      ('O', 'DIMORDINATE'),
    ]) {
      c.runCommand('DLI');
      expect(c.command!.keywords, hasLength(7));
      type(c, [typed]);
      expect(c.command!.name, name);
    }
    c.runCommand('DLI');
    type(c, ['0,0']);
    expect(c.command!.keywords, isEmpty);
    expect(c.command!.keyword('X'), isFalse);
  });
}

void moreCommandTests() {
  testWidgets('HATCH, STRETCH and MATCHPROP', (t) async {
    final d = CadDrawing(
      layers: {'0': const CadLayer('0'), 'R': const CadLayer('R')},
      modelSpace: [
        const CadPolyline(
          CadEntityProps(layer: 'R', color: CadIndexColor(1)),
          vertices: [
            CadPolylineVertex(0, 0),
            CadPolylineVertex(50, 0),
            CadPolylineVertex(50, 30),
            CadPolylineVertex(0, 30),
          ],
          closed: true,
        ),
        _line(0, 50, 100, 50),
      ],
    );
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.polarOn = false;
    c.select([d.modelSpace.first]);
    c.runCommand('H');
    expect(c.command!.selecting, isTrue);
    c.commandInput('L');
    expect(c.hatchPattern, CadHatchPattern.lines);
    c.enter();
    final h = d.modelSpace.first as CadHatch;
    expect(h.patternLines, hasLength(1));
    // Nothing closed selected: a note.
    c.select([d.modelSpace.last]);
    c.runCommand('H');
    c.enter();
    expect(c.history.last, contains('closed'));

    c.runCommand('S');
    c.commandInput('90,40');
    c.commandInput('110,60');
    expect(c.selection.single, same(d.modelSpace.last));
    c.commandInput('0,0');
    c.hover(c.toScreen(const Offset(10, 0)));
    expect(c.command!.preview(c.cursorWorld!), hasLength(1));
    c.commandInput('10,5');
    final l = d.modelSpace.last as CadLine;
    expect(l.start, const CadVec3(0, 50));
    expect(l.end, const CadVec3(110, 55));

    c.runCommand('MA');
    c.tapAt(c.toScreen(const Offset(25, 0)));
    c.tapAt(c.toScreen(const Offset(50, 52.5)));
    c.enter();
    expect(d.modelSpace.last.props.layer, 'R');
    expect(d.modelSpace.last.props.color, const CadIndexColor(1));
  });
}

void touchTests() {
  testWidgets('touch drags place points above the finger', (t) async {
    final d = CadDrawing(layers: {'0': const CadLayer('0')});
    final c = await _pump(t, d);
    c.osnapOn = false;
    c.polarOn = false;
    c.runCommand('PO');
    final start = t.getCenter(find.byType(CadView));
    final g = await t.startGesture(start, kind: PointerDeviceKind.touch);
    for (var i = 1; i <= 10; i++) {
      await g.moveBy(const Offset(6, 0));
      await t.pump();
    }
    // The cursor follows 64 px above the finger.
    final lifted = start + const Offset(60, -64);
    final local = lifted - t.getTopLeft(find.byType(CadView));
    expect(c.pointer.value!.world.dx, closeTo(c.toWorld(local).dx, 1e-6));
    await g.up();
    await t.pump();
    final p = (d.modelSpace.single as CadPoint).position;
    expect(p.y, closeTo(c.toWorld(local).dy, 1e-6));
  });
}

void joinTests() {
  testWidgets('JOIN makes one polyline in one undo step', (t) async {
    final d = CadDrawing(
      layers: {'0': const CadLayer('0')},
      modelSpace: [
        _line(0, 0, 10, 0),
        _line(10, 0, 10, 10),
        _line(50, 50, 60, 60),
      ],
    );
    final c = await _pump(t, d);
    c.selectAll();
    c.runCommand('J');
    expect(d.modelSpace, hasLength(2));
    expect(d.modelSpace.first, isA<CadPolyline>());
    expect(c.selection.single, same(d.modelSpace.first));
    expect(c.history.last, contains('2 objects joined'));
    c.undo();
    expect(d.modelSpace, hasLength(3));
    c.select([d.modelSpace.last]);
    c.runCommand('J');
    expect(c.history.last, contains('Nothing'));
  });

  testWidgets('a box drag previews what it will select', (t) async {
    final c = await _pump(t, _drawing());
    final g = await t.startGesture(
      _g(t, c, const Offset(35, 45)),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 1; i <= 8; i++) {
      await g.moveTo(
        Offset.lerp(
          _g(t, c, const Offset(35, 45)),
          _g(t, c, const Offset(65, 5)),
          i / 8,
        )!,
      );
      await t.pump();
    }
    expect(c.selection, isEmpty);
    await g.up();
    await t.pump();
    expect(c.selection.single, isA<CadCircle>());
  });
}
