import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/part_editing.dart';
import 'package:dartcad/src/part_editing_bar.dart';
import 'package:dartcad/src/part_sketch.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/sheet_metal_panel.dart';
import 'package:dartcad/src/sheet_toolbar.dart';
import 'package:dartcad/src/sketch_model.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:dartcad/src/sketch_widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

final _view = find.byType(CadSceneView);
final _sketch = find.byType(SketchView);

CadSceneController _scene(WidgetTester t) =>
    t.widget<CadSceneView>(_view).controller;

PartEditing _editing(WidgetTester t) =>
    t.widget<PartEditingBar>(find.byType(PartEditingBar)).editing;

Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

SheetMetalPart _inDrawing(CadViewController c) =>
    partIn(c.drawing, [c.entities.first])!.sheetMetal!;

/// A drawing with a plate of 100 by 60 that has a flange along its far side,
/// put there at [position], and the sketch of its plate or of
/// the [flange] open.
Future<CadViewController> _open(
  WidgetTester t, {
  CadVec3? position,
  CadVec3 scale = const CadVec3(1, 1, 1),
  double rotation = 0,
  bool flange = false,
  SheetMetalPart? part,
  bool open = true,
}) async {
  final c = await newDrawing(t);
  part ??= SheetMetalPart(
    outline: rectangleLoop(0, 0, 100, 60),
    thickness: 2,
    flanges: const [SheetFlange(edge: 2, length: 20, angle: math.pi / 2)],
  );
  keepPart(c, PartSource.sheetMetal(part), label: 'Part');
  final from = c.entities.first as CadInsert;
  c.session.change(
    c.entities,
    label: 'Place',
    replace: {
      from: CadInsert(
        from.props,
        block: from.block,
        position: position ?? from.position,
        scale: scale,
        rotation: rotation,
      ),
    },
  );
  await settle(t);
  c.select([c.entities.first]);
  c.runCommand('SM');
  await settle(t);
  await _draw(t);
  final m = _editing(t).model!;
  if (flange) m.step = m.history.steps.last;
  if (!open) return c;
  c.runCommand(SheetTool.sketch.command);
  await settle(t);
  await _draw(t);
  return c;
}

/// Checks that the sketch lies on what the 3D view shows behind it.
void _expectOver(WidgetTester t, CadVec3 Function(double, double) inDrawing) {
  final view = t.state<SketchViewState>(_sketch);
  for (final (x, y) in [(0.0, 0.0), (30.0, 0.0), (0.0, 15.0)]) {
    final seen = _scene(t).project(inDrawing(x, y));
    expect((seen - view.toScreen(x, y)).distance, lessThan(0.01));
  }
}

PartSketch _sketched(WidgetTester t) => _editing(t).sketching.sketch!;
SketchModel _model(WidgetTester t) => _sketched(t).model;

/// Adds a hole to the sketch by clicking.
Future<void> _hole(WidgetTester t, double x, double y, double r) async {
  _model(t).tool = SketchTool.circle;
  await t.pump();
  final view = t.state<SketchViewState>(_sketch);
  final at = t.getTopLeft(_sketch);
  await click(t, at + view.toScreen(x, y));
  await click(t, at + view.toScreen(x + r, y));
  await settle(t);
}

void main() {
  testWidgets('a sketch is drawn over the part', (t) async {
    final c = await _open(t);
    expect(find.byType(SketchPage), findsNothing);
    expect(_view, findsOne);
    expect(find.byType(SketchPanel), findsOne);
    final before = _scene(t).camera;
    _expectOver(t, (x, y) => CadVec3(x, y, 0));

    await _hole(t, 50, 30, 10);
    // Not in the part before it is finished.
    expect(_inDrawing(c).cutouts, isEmpty);
    await t.tap(find.text('Finish'));
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).cutouts, hasLength(1));
    expect(_sketch, findsNothing);
    expect(find.byType(SheetMetalPanel), findsOne);
    expect(_scene(t).camera, isNot(same(before)));

    // All of it is one step to undo.
    c.undo();
    await settle(t);
    expect(_inDrawing(c).cutouts, isEmpty);
    expect(_editing(t).isOpen, isTrue);
  });

  testWidgets('it lies on the piece wherever that is', (t) async {
    await _open(
      t,
      flange: true,
      position: const CadVec3(400, -30, 12),
      scale: const CadVec3(-2, 2, 2),
      rotation: 0.4,
    );
    expect(find.byType(SketchPage), findsNothing);
    final e = _editing(t);
    final frame = e.model!.part.frameAt(e.model!.selected);
    final m = _scene(t).scene.items.first.place!.matrix;
    _expectOver(t, (x, y) => m.map(frame.at(x, y)));

    // Zooming and turning don't take them apart.
    final view = t.state<SketchViewState>(_sketch);
    await t.sendEventToBinding(
      PointerScrollEvent(
        position: t.getCenter(_sketch) + const Offset(40, 20),
        scrollDelta: const Offset(0, -120),
      ),
    );
    await settle(t);
    _expectOver(t, (x, y) => m.map(frame.at(x, y)));
    _scene(t).camera = const OrbitCamera();
    await settle(t);
    _expectOver(t, (x, y) => m.map(frame.at(x, y)));
    expect(view.mounted, isTrue);
  });

  testWidgets('one that is stretched has a page', (t) async {
    await _open(t, scale: const CadVec3(3, 1, 1));
    expect(find.byType(SketchPage), findsOne);
  });

  testWidgets('undo and cancel are its own', (t) async {
    final c = await _open(t);
    final label = c.undoLabel;
    await _hole(t, 50, 30, 10);
    final m = _model(t);
    expect(m.canUndo, isTrue);
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    expect(m.canUndo, isFalse);
    expect(m.canRedo, isTrue);
    expect(c.undoLabel, label);
    c.runCommand('REDO');
    expect(m.canUndo, isTrue);

    // What was drawn isn't thrown away without asking.
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.text('Discard'), findsOne);
    await t.tap(find.text('Discard'));
    await settle(t);
    expect(_sketch, findsNothing);
    expect(_inDrawing(c).cutouts, isEmpty);
    expect(_editing(t).isOpen, isTrue);
  });

  testWidgets('drawing commands are its tools', (t) async {
    final c = await _open(t);
    final m = _model(t);
    for (final (name, tool) in [
      ('l', SketchTool.line),
      ('RECTANG', SketchTool.rectangle),
      ('CIRCLE', SketchTool.circle),
      ('ARC', SketchTool.arc),
      ('FILLET', SketchTool.fillet),
      ('TRIM', SketchTool.trim),
      ('DIMLINEAR', SketchTool.dimension),
    ]) {
      c.runCommand(name);
      expect(m.tool, tool);
    }
    expect(c.command, isNull);
    m.tool = SketchTool.select;
    m.select(m.sketch.curves.first.id);
    final n = m.sketch.curves.length;
    c.runCommand('ERASE');
    expect(m.sketch.curves, hasLength(n - 1));
    c.runCommand('U');
    expect(m.sketch.curves, hasLength(n));

    // The window's zoom buttons are for what is seen.
    final view = t.state<SketchViewState>(_sketch);
    final from = view.toScreen(100, 0) - view.toScreen(0, 0);
    view.zoom(2);
    await settle(t);
    final to = view.toScreen(100, 0) - view.toScreen(0, 0);
    expect(to.dx, closeTo(2 * from.dx, 1e-6));
    _expectOver(t, (x, y) => CadVec3(x, y, 0));
  });

  testWidgets('the line it is folded along, from the side', (t) async {
    var s = Sketch.empty;
    final points = <int>[];
    for (final (x, y) in [(0.0, 40.0), (0.0, 0.0), (100.0, 0.0)]) {
      final int p;
      (s, p) = s.addPoint(x, y);
      points.add(p);
    }
    final int up;
    (s, up) = s.addLine(points[0], points[1]);
    (s, _) = s.constrain(SketchRule.vertical, [up])!;
    final int along;
    (s, along) = s.addLine(points[1], points[2]);
    (s, _) = s.constrain(SketchRule.horizontal, [along])!;
    final part = foldSheet(s, width: 60, thickness: 2);
    final c = await _open(t, part: part, open: false);
    await t.tap(find.text('Edit profile'));
    await settle(t);
    await _draw(t);
    expect(find.byType(SketchPage), findsNothing);
    final frame = part.profileFrame;
    _expectOver(t, (x, y) => frame.at(x, y));
    expect((_scene(t).camera.backAxis - frame.z).length, lessThan(1e-9));

    final m = _model(t);
    c.runCommand('DIM');
    m
      ..tap(0, 20, 1)
      ..tap(-20, 20, 1);
    m.setValue(m.sketch.constraints.last.id, 55);
    await t.tap(find.text('Finish'));
    await settle(t);
    final (low, high) = _inDrawing(c).mesh().bounds;
    expect(high.z - low.z, closeTo(55, 0.01));
  });

  testWidgets('a new part is drawn among the others', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 200, 50)]);
    await settle(t);
    c.runCommand('SKETCH');
    await settle(t);
    await _draw(t);
    expect(find.byType(SketchPage), findsNothing);
    expect(find.text('New part'), findsWidgets);
    // Nothing is made of nothing.
    await t.tap(find.text('Finish'));
    await settle(t);
    expect(_sketched(t).problem, isNotNull);
    expect(c.entities, hasLength(1));
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(_sketch, findsNothing);
    expect(_view, findsNothing);

    c.runCommand('SKETCH');
    await settle(t);
    await _draw(t);
    final view = t.state<SketchViewState>(_sketch);
    final corner = t.getTopLeft(_sketch);
    final before = _scene(t).project(const CadVec3(310, 20, 0));
    expect((view.toScreen(10, 20) - before).distance, lessThan(0.01));
    await click(t, corner + view.toScreen(0, 0));
    await click(t, corner + view.toScreen(80, 50));
    await settle(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    await _draw(t);
    // It stays where it was drawn, and goes on as any other part.
    expect(_editing(t).isOpen, isTrue);
    expect(find.byType(SheetMetalPanel), findsOne);
    expect(_scene(t).isPlan, isFalse);
    final made = c.entities.last as CadInsert;
    expect((made.position - const CadVec3(300, 0)).length, lessThan(1e-9));

    // Another command keeps one that was begun.
    c.runCommand('SKETCH');
    await settle(t);
    await _draw(t);
    _model(t)
      ..tap(0, 0, 1)
      ..tap(30, 20, 1);
    c.runCommand('MOVE');
    await settle(t);
    expect(_sketch, findsNothing);
    expect(c.command, isNotNull);
    expect(partsOf(c.drawing), hasLength(2));
    expect(_editing(t).isOpen, isFalse);
  });

  testWidgets('a command finishes it first', (t) async {
    final c = await _open(t);
    await _hole(t, 50, 30, 10);
    c.runCommand('MOVE');
    await settle(t);
    expect(_inDrawing(c).cutouts, hasLength(1));
    expect(c.command, isNotNull);
    expect(_sketch, findsNothing);
  });

  testWidgets('one that the part can not have stays open', (t) async {
    final c = await _open(t);
    // An outline that is open.
    final m = _model(t);
    m.select(m.sketch.curves.first.id);
    m.deleteSelected();
    await settle(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    expect(_sketch, findsOne);
    expect(_sketched(t).problem, isNotNull);
    expect(find.textContaining(_sketched(t).problem!), findsOne);

    c.runCommand('MOVE');
    await settle(t);
    expect(c.command, isNull);
    expect(_sketch, findsOne);
    c.newLayout();
    await settle(t);
    expect(c.space, isA<CadModelSpace>());
    expect(_sketch, findsOne);

    // Selecting objects means nothing here.
    c.select([c.entities.first]);
    await settle(t);
    expect(c.selection, isEmpty);
    expect(_sketch, findsOne);
    m.undo();
    await settle(t);
    expect(_sketched(t).problem, isNull);
  });
}
