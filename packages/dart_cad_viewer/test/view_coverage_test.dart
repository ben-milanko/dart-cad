// CadView: overlay painting for each state, keys, taps and gestures.
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CadLine _line(double x0, double y0, double x1, double y1, [String l = 'A']) =>
    CadLine(
      CadEntityProps(layer: l),
      start: CadVec3(x0, y0),
      end: CadVec3(x1, y1),
    );

CadDrawing _drawing() => CadDrawing(
  units: CadUnits.millimeters,
  layers: {'A': const CadLayer('A')},
  modelSpace: [
    _line(0, 0, 100, 0),
    _line(100, 0, 100, 50),
    const CadCircle(
      CadEntityProps(layer: 'A'),
      center: CadVec3(50, 25),
      radius: 10,
    ),
    const CadText(
      CadEntityProps(layer: 'A'),
      text: 'Label',
      position: CadVec3(10, 40),
      height: 4,
    ),
    const CadHatch(
      CadEntityProps(layer: 'A'),
      solid: true,
      loops: [
        [
          CadPolylineVertex(70, 30),
          CadPolylineVertex(80, 30),
          CadPolylineVertex(80, 40),
        ],
      ],
    ),
    const CadHatch(
      CadEntityProps(layer: 'A'),
      pattern: 'ANSI31',
      patternLines: [
        CadHatchLine(angle: 0.7, base: CadVec3.zero, offset: CadVec3(0, 2)),
      ],
      loops: [
        [
          CadPolylineVertex(20, 5),
          CadPolylineVertex(40, 5),
          CadPolylineVertex(40, 15),
          CadPolylineVertex(20, 15),
        ],
      ],
    ),
    const CadPoint(CadEntityProps(layer: 'A'), position: CadVec3(60, 45)),
  ],
);

bool _paintsWith(List<dynamic> args, Color color) =>
    args.any((a) => a is Paint && a.color.toARGB32() == color.toARGB32());

class _Host {
  _Host(this.c);
  final CadViewController c;
  final typed = <String>[];
  final menus = <Offset>[];
  final doubleTapped = <CadEntity>[];
  bool intercept = false;
  final intercepted = <KeyEvent>[];
}

Future<_Host> _pump(
  WidgetTester t, {
  CadDrawing? drawing,
  bool editable = true,
  bool dark = true,
  bool onType = true,
  bool contextMenu = true,
}) async {
  final h = _Host(
    CadViewController(
      drawing ?? _drawing(),
      editable: editable,
      darkBackground: dark,
    ),
  );
  await t.pumpWidget(
    MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 300,
          child: CadView(
            controller: h.c,
            onType: onType ? h.typed.add : null,
            onContextMenu: contextMenu ? h.menus.add : null,
            onEntityDoubleTap: h.doubleTapped.add,
            keyInterceptor: (e) {
              if (h.intercept) h.intercepted.add(e);
              return h.intercept;
            },
          ),
        ),
      ),
    ),
  );
  h.c.zoomExtents();
  await t.pump();
  return h;
}

Offset _g(WidgetTester t, CadViewController c, Offset world) =>
    t.getTopLeft(find.byType(CadView)) + c.toScreen(world);

Future<void> _click(
  WidgetTester t,
  Offset at, {
  int buttons = kPrimaryButton,
  PointerDeviceKind kind = PointerDeviceKind.mouse,
}) async {
  final g = await t.startGesture(at, kind: kind, buttons: buttons);
  await g.up();
  await t.pump(const Duration(milliseconds: 50));
}

/// Two quick clicks at [at] (a double-click).
Future<void> _double(
  WidgetTester t,
  Offset at, {
  PointerDeviceKind kind = PointerDeviceKind.mouse,
}) async {
  for (var i = 0; i < 2; i++) {
    final g = await t.startGesture(at, kind: kind);
    await g.up();
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('every snap marker, polar ray and tooltip paints', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.runCommand('LINE');
    c.commandInput('0,0');
    for (final m in [null, ...CadOsnapMode.values]) {
      c.pointer.value = CadPointer(
        const Offset(50, 25),
        snap: const Offset(50, 25),
        snapMode: m,
      );
      await t.pump();
    }
    c.pointer.value = const CadPointer(
      Offset(30, 30),
      ortho: Offset(30, 30),
      polarAngle: 0.785,
    );
    await t.pump();
    // A tooltip by each edge is kept on screen.
    for (final w in [
      c.toWorld(const Offset(395, 295)),
      c.toWorld(const Offset(-30, -40)),
    ]) {
      c.pointer.value = CadPointer(w);
      await t.pump();
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('hover highlights every primitive kind', (t) async {
    final h = await _pump(t);
    final c = h.c;
    for (final e in c.entities) {
      c.pointer.value = CadPointer(Offset.zero, hover: e);
      await t.pump();
    }
    // While a command wants points, hover isn't drawn.
    c.runCommand('LINE');
    c.pointer.value = CadPointer(Offset.zero, hover: c.entities.first);
    await t.pump();
    c.cancel();
    expect(t.takeException(), isNull);
  });

  testWidgets('grips: normal, hover and hot; grip drag preview', (t) async {
    final h = await _pump(t, dark: false);
    final c = h.c;
    final circle = c.entities.whereType<CadCircle>().single;
    c.select([circle, c.entities.first]);
    await t.pump();
    final grips = c.grips;
    final radius = grips.firstWhere((g) => g.$2.kind == CadGripKind.radius);
    c.pointer.value = CadPointer(Offset.zero, grip: radius);
    await t.pump();
    // Drag the radius grip by gesture: hot grip, preview, then drop.
    final from = _g(t, c, Offset(radius.$2.x, radius.$2.y));
    final to = _g(t, c, Offset(radius.$2.x + 5, radius.$2.y + 5));
    final g = await t.startGesture(from, kind: PointerDeviceKind.mouse);
    for (var i = 1; i <= 5; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 5)!);
      await t.pump();
    }
    expect(c.gripDrag, isNotNull);
    await g.up();
    await t.pump();
    expect(c.gripDrag, isNull);
    expect(c.entities.whereType<CadCircle>().single.radius, isNot(10));
  });

  testWidgets('command preview with a selection transform', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.select([c.entities.first]);
    await t.pump();
    c.runCommand('MOVE');
    c.commandInput('0,0');
    c.pointer.value = const CadPointer(Offset(10, 10));
    await t.pump();
    // Selecting: no preview or readout.
    c.cancel();
    c.clearSelection();
    c.runCommand('MOVE');
    c.pointer.value = const CadPointer(Offset(10, 10));
    await t.pump();
    c.cancel();
    expect(t.takeException(), isNull);
  });

  testWidgets('measure states paint', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.tool = CadTool.measure;
    await t.pump();
    await _click(t, _g(t, c, Offset.zero));
    c.pointer.value = null;
    await t.pump(); // first point, no pointer: a dot
    c.pointer.value = const CadPointer(Offset(10, 10));
    await t.pump(); // rubber band
    await _click(t, _g(t, c, const Offset(100, 0)));
    c.pointer.value = null;
    await t.pump(); // finished, no pointer
    expect(c.measurement, isNotNull);
  });

  testWidgets('window, crossing and zoom boxes; crosshair', (t) async {
    final h = await _pump(t);
    final c = h.c;
    // Mouse hover so the crosshair draws.
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: _g(t, c, const Offset(50, 25)));
    await mouse.moveTo(_g(t, c, const Offset(51, 25)));
    await t.pump();
    // While a command wants a point the pick box goes.
    c.runCommand('LINE');
    await mouse.moveTo(_g(t, c, const Offset(52, 25)));
    await t.pump();
    c.cancel();
    await mouse.moveTo(const Offset(2000, 2000)); // leaves
    await t.pump();
    await mouse.removePointer();

    Future<void> drag(Offset a, Offset b) async {
      final g = await t.startGesture(
        _g(t, c, a),
        kind: PointerDeviceKind.mouse,
      );
      for (var i = 1; i <= 6; i++) {
        await g.moveTo(Offset.lerp(_g(t, c, a), _g(t, c, b), i / 6)!);
        await t.pump();
      }
      await g.up();
      await t.pump();
    }

    await drag(const Offset(104, 52), const Offset(-2, -2)); // crossing
    expect(c.selection, isNotEmpty);
    c.clearSelection();
    c.tool = CadTool.zoomWindow;
    await t.pump();
    await drag(const Offset(0, 50), const Offset(50, 0));
    expect(c.tool, CadTool.select);
  });

  testWidgets('keys: zoom, pan, toggles, Enter, Delete, typing', (t) async {
    final h = await _pump(t);
    final c = h.c;
    final s = c.scale;
    await t.sendKeyEvent(LogicalKeyboardKey.numpadAdd);
    await t.sendKeyEvent(LogicalKeyboardKey.minus);
    await t.sendKeyEvent(LogicalKeyboardKey.numpadSubtract);
    await t.sendKeyEvent(LogicalKeyboardKey.home);
    expect(c.scale, closeTo(s, 1e-9));
    final c0 = c.center;
    for (final k in [
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
    ]) {
      await t.sendKeyEvent(k);
    }
    expect(c.center.dx, closeTo(c0.dx, 1e-9));
    await t.sendKeyEvent(LogicalKeyboardKey.f3);
    expect(c.osnapOn, isFalse);
    await t.sendKeyEvent(LogicalKeyboardKey.f8);
    expect(c.orthoOn, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.f10);
    expect(c.polarOn, isTrue);
    expect(c.gridOn, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.f7);
    expect(c.gridOn, isFalse);
    await t.sendKeyEvent(LogicalKeyboardKey.f9);
    expect(c.gridSnapOn, isTrue);

    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    expect(h.typed, ['l']);
    // Key up and repeats of non-handled keys are ignored.
    await t.sendKeyEvent(LogicalKeyboardKey.f1);

    c.select([c.entities.first]);
    await t.sendKeyEvent(LogicalKeyboardKey.backspace);
    expect(c.entities, hasLength(6));
    c.runCommand('POINT');
    await t.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    expect(c.command, isNull);
    await t.sendKeyEvent(LogicalKeyboardKey.space); // repeats POINT
    expect(c.command, isA<PointCommand>());
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(c.command, isNull);

    // Modifier chords are left for the host.
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(h.typed, ['l']);

    // The interceptor sees keys first.
    h.intercept = true;
    await t.sendKeyEvent(LogicalKeyboardKey.keyQ);
    expect(h.typed, ['l']);
    expect(h.intercepted, isNotEmpty);
  });

  testWidgets('shortcut keys without a command line', (t) async {
    final h = await _pump(t, onType: false);
    final c = h.c;
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    expect(c.tool, CadTool.zoomWindow);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    expect(c.tool, CadTool.select);
    await t.sendKeyEvent(LogicalKeyboardKey.keyM);
    await t.sendKeyEvent(LogicalKeyboardKey.keyM);
    expect(c.tool, CadTool.select);
    c.zoomBy(3);
    await t.sendKeyEvent(LogicalKeyboardKey.keyF);
    await t.pump();
  });

  testWidgets('touch double-tap on empty space zooms to extents', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.zoomBy(4);
    await t.pump();
    final s = c.scale;
    final corner = t.getTopLeft(find.byType(CadView)) + const Offset(5, 5);
    await _double(t, corner, kind: PointerDeviceKind.touch);
    expect(c.scale, lessThan(s));
  });

  testWidgets('double-click on an entity reports it', (t) async {
    final h = await _pump(t);
    await _double(t, _g(t, h.c, const Offset(30, 0)));
    expect(h.doubleTapped.single, isA<CadLine>());
  });

  testWidgets('mouse double-click on nothing keeps the view', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.zoomBy(4);
    await t.pump();
    final s = c.scale;
    await _double(t, t.getTopLeft(find.byType(CadView)) + const Offset(5, 5));
    expect(c.scale, s);
  });

  testWidgets('pan tool double-tap zooms to extents', (t) async {
    final h = await _pump(t, editable: false);
    final c = h.c;
    c.zoomBy(4);
    await t.pump();
    final s = c.scale;
    await _double(t, t.getTopLeft(find.byType(CadView)) + const Offset(5, 5));
    expect(c.scale, lessThan(s));
  });

  testWidgets('right-click: menu, Enter in a command, Enter otherwise', (
    t,
  ) async {
    final h = await _pump(t);
    final c = h.c;
    final at = t.getTopLeft(find.byType(CadView)) + const Offset(20, 20);
    await _click(t, at, buttons: kSecondaryButton);
    expect(h.menus, hasLength(1));
    c.runCommand('POINT');
    await _click(t, at, buttons: kSecondaryButton);
    expect(c.command, isNull);

    final n = await _pump(t, contextMenu: false);
    n.c.lastCommand = 'POINT';
    await _click(t, at, buttons: kSecondaryButton);
    expect(n.c.command, isA<PointCommand>());

    final ro = await _pump(t, editable: false);
    await _click(t, at, buttons: kSecondaryButton);
    expect(ro.c.command, isNull);
  });

  testWidgets('middle drag pans; middle double-click fits; wheel zooms', (
    t,
  ) async {
    final h = await _pump(t);
    final c = h.c;
    final mid = t.getCenter(find.byType(CadView));
    final c0 = c.center;
    final g = await t.startGesture(
      mid,
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    await g.moveBy(const Offset(30, 0));
    await g.moveBy(const Offset(30, 0));
    await g.up();
    await t.pump();
    expect(c.center.dx, lessThan(c0.dx));

    c.zoomBy(3);
    final s = c.scale;
    for (var i = 0; i < 2; i++) {
      final m = await t.startGesture(
        mid,
        kind: PointerDeviceKind.mouse,
        buttons: kMiddleMouseButton,
      );
      await m.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(c.scale, lessThan(s));

    final wheel = TestPointer(1, PointerDeviceKind.mouse);
    await t.sendEventToBinding(wheel.hover(mid));
    await t.sendEventToBinding(wheel.scroll(const Offset(0, -100)));
    await t.pump();
    expect(c.scale, greaterThan(s / 3));
  });

  testWidgets('touch drag pans; a second finger cancels a box', (t) async {
    final h = await _pump(t);
    final c = h.c;
    final mid = t.getCenter(find.byType(CadView));
    final c0 = c.center;
    final g = await t.startGesture(mid, kind: PointerDeviceKind.touch);
    for (var i = 0; i < 5; i++) {
      await g.moveBy(const Offset(10, 0));
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(c.center.dx, lessThan(c0.dx));

    // A mouse window box, then a touch second pointer turns it to pan.
    final a = await t.startGesture(mid, kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 3; i++) {
      await a.moveBy(const Offset(15, 15));
      await t.pump();
    }
    final b = await t.startGesture(
      mid + const Offset(-50, 0),
      kind: PointerDeviceKind.touch,
    );
    for (var i = 0; i < 3; i++) {
      await b.moveBy(const Offset(-10, 0));
      await a.moveBy(const Offset(5, 0));
      await t.pump();
    }
    await a.up();
    await b.up();
    await t.pump();
    expect(c.selection, isEmpty);
  });

  testWidgets('dragging to a point gives the command that point', (t) async {
    final h = await _pump(t);
    final c = h.c;
    final n = c.entities.length;
    c.runCommand('POINT');
    final from = _g(t, c, const Offset(20, 20));
    final g = await t.startGesture(from, kind: PointerDeviceKind.touch);
    for (var i = 1; i <= 5; i++) {
      await g.moveTo(from + Offset(i * 6.0, 0));
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(c.entities, hasLength(n + 1));
  });

  testWidgets('swapping the controller re-records', (t) async {
    final a = CadViewController(_drawing());
    final b = CadViewController(CadDrawing(modelSpace: [_line(0, 0, 5, 5)]));
    Widget host(CadViewController c) => MaterialApp(
      home: SizedBox(width: 300, height: 200, child: CadView(controller: c)),
    );
    await t.pumpWidget(host(a));
    await t.pumpWidget(host(b));
    b.zoomBy(2);
    await t.pump();
    a.zoomBy(2); // no longer listened to
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('pan tool reads as a plain cursor; measure as precise', (
    t,
  ) async {
    final h = await _pump(t, editable: false);
    expect(h.c.tool, CadTool.pan);
    h.c.tool = CadTool.measure;
    await t.pump();
    h.c.tool = CadTool.zoomWindow;
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('a measure drag does nothing; timestamps on pointers', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.tool = CadTool.measure;
    await t.pump();
    final mid = t.getCenter(find.byType(CadView));
    final g = await t.startGesture(mid, kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 4; i++) {
      await g.moveBy(const Offset(10, 0));
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(c.measurement, isNull);

    // Real pointer events carry a timestamp.
    final p = TestPointer(7, PointerDeviceKind.mouse);
    await t.sendEventToBinding(
      p.down(mid, timeStamp: const Duration(seconds: 5)),
    );
    await t.sendEventToBinding(p.up(timeStamp: const Duration(seconds: 5)));
    await t.pump();
  });

  testWidgets('a second finger turns a point drag into pan', (t) async {
    final h = await _pump(t);
    final c = h.c;
    c.runCommand('POINT');
    final mid = t.getCenter(find.byType(CadView));
    final a = await t.startGesture(mid, kind: PointerDeviceKind.touch);
    for (var i = 0; i < 3; i++) {
      await a.moveBy(const Offset(12, 0));
      await t.pump();
    }
    final b = await t.startGesture(
      mid + const Offset(-60, 0),
      kind: PointerDeviceKind.touch,
    );
    for (var i = 0; i < 3; i++) {
      await b.moveBy(const Offset(-12, 0));
      await a.moveBy(const Offset(12, 0));
      await t.pump();
    }
    await a.up();
    await b.up();
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('what a list points at lights up over the drawing', (t) async {
    final c = (await _pump(t)).c;
    var told = 0;
    c.addListener(() => told++);
    final view = find.byType(CadView);
    const corners = [CadVec3(0, 0), CadVec3(100, 0), CadVec3(100, 50)];
    const lit = CadHighlight(
      triangles: corners,
      areas: [corners],
      lines: [corners],
    );
    const color = Color(0xFFFF9800);
    c.highlight.value = lit;
    await t.pump();
    expect(
      view,
      paints
        ..something((name, _) => name == #saveLayer)
        ..something((name, _) => name == #drawVertices)
        ..path(color: color, style: PaintingStyle.fill)
        ..path(color: color, style: PaintingStyle.stroke),
    );
    c.highlight.value = CadHighlight(objects: [c.entities.first]);
    await t.pump();
    expect(view, paints..something((_, args) => _paintsWith(args, color)));
    // The panels beside it needn't know.
    expect(told, 0);
    c.highlight.value = null;
    await t.pump();
    expect(view, isNot(paints..path(color: color)));
    expect(lit.isEmpty, isFalse);
    expect(const CadHighlight().isEmpty, isTrue);
  });

  testWidgets('hovering a clipped insert', (t) async {
    final d = CadDrawing(
      blocks: {
        'B': CadBlock('B', entities: [_line(0, 0, 10, 10)]),
      },
      modelSpace: [
        const CadInsert(
          CadEntityProps(layer: 'A'),
          block: 'B',
          position: CadVec3.zero,
          clip: [CadVec3(0, 0), CadVec3(5, 0), CadVec3(5, 5), CadVec3(0, 5)],
        ),
      ],
    );
    final h = await _pump(t, drawing: d);
    h.c.pointer.value = CadPointer(Offset.zero, hover: h.c.entities.single);
    await t.pump();
    expect(t.takeException(), isNull);
  });

  test('describeDrawing and dwgReleaseName', () {
    expect(
      describeDrawing(CadDrawing(format: CadFormat.dwg, version: 'AC1015')),
      'DWG 2000',
    );
    expect(describeDrawing(CadDrawing(format: CadFormat.dwg)), 'DWG');
    expect(
      describeDrawing(CadDrawing(format: CadFormat.dxf, version: 'AC1032')),
      'DXF 2018',
    );
    expect(
      describeDrawing(CadDrawing(format: CadFormat.dgnV7, version: 'V7')),
      'DGN V7',
    );
    expect(describeDrawing(CadDrawing(format: CadFormat.dgnV8)), 'DGN V8');
    expect(describeDrawing(CadDrawing()), 'Unknown');
    for (final (v, r) in [
      ('AC1009', 'R12'),
      ('AC1012', 'R13'),
      ('AC1014', 'R14'),
      ('AC1018', '2004'),
      ('AC1021', '2007'),
      ('AC1024', '2010'),
      ('AC1027', '2013'),
      ('AC9999', 'AC9999'),
    ]) {
      expect(dwgReleaseName(v), r);
    }
  });
}
