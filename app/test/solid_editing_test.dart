import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/part_editing_bar.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/sketch_model.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:dartcad/src/sketch_widgets.dart';
import 'package:dartcad/src/solid_editing.dart';
import 'package:dartcad/src/solid_editing_bar.dart';
import 'package:dartcad/src/solid_model.dart';
import 'package:dartcad/src/solids_page.dart';
import 'package:dartcad/src/solids_panel.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _view = find.byType(CadSceneView);

CadSceneController _scene(WidgetTester t) =>
    t.widget<CadSceneView>(_view).controller;

SolidEditing _editing(WidgetTester t) =>
    t.widget<SolidEditingBar>(find.byType(SolidEditingBar)).editing;

/// Lets the engine finish the pictures of the 3D view.
Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

SolidFeature _box(double x) => SolidFeature(
  kind: SolidKind.box,
  sizes: const {
    SolidSize.length: 60,
    SolidSize.width: 40,
    SolidSize.height: 20,
  },
  position: CadVec3(x, 0),
);

/// A drawing with [solids] in one part, being edited.
Future<CadViewController> _open(
  WidgetTester t, [
  List<SolidFeature>? solids,
]) async {
  final c = await newDrawing(t);
  keepPart(c, PartSource.solids(solids ?? [_box(0)]), label: 'Part');
  await settle(t);
  c.runCommand('SOLIDS');
  await settle(t);
  await _draw(t);
  return c;
}

List<SolidFeature> _inDrawing(CadViewController c) =>
    partIn(c.drawing, [c.entities.first])!.solids!;

/// On the screen, a point of the part that is being edited.
Offset _at(WidgetTester t, CadVec3 p) =>
    t.getTopLeft(_view) + _scene(t).project(_editing(t).part!.position + p);

Future<void> _click(WidgetTester t, Offset at) async {
  await click(t, at);
  await _draw(t);
}

Future<void> _enter(WidgetTester t, String label, String value) async {
  final field = find.descendant(
    of: find.ancestor(of: find.text(label).first, matching: find.byType(Row)),
    matching: find.byType(TextField),
  );
  await t.enterText(field.first, value);
  await t.testTextInput.receiveAction(TextInputAction.done);
  await settle(t);
  await _draw(t);
}

/// Room for all of the panel.
Future<void> _makeTall(WidgetTester t) async {
  final size = t.view.physicalSize;
  t.view.physicalSize = Size(size.width, 2 * size.height);
  await settle(t);
  await _draw(t);
}

void main() {
  testWidgets('solids are changed where they stand', (t) async {
    final c = await _open(t);
    expect(find.byType(SolidsPage), findsNothing);
    expect(find.byType(SolidsPanel), findsOne);
    expect(find.text('Editing PART1'), findsOne);

    // Its top.
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    expect(_editing(t).model!.selected, [0]);
    expect(_editing(t).face, isNotNull);
    expect(_scene(t).marks, isNotEmpty);
    await _enter(t, 'Length', '80');
    expect(_inDrawing(c).single.sizes[SolidSize.length], 80);

    // The drawing's own undo takes it back, and the panel follows.
    expect(c.session.undoLabel, 'Solids');
    c.undo();
    await settle(t);
    expect(_inDrawing(c).single.sizes[SolidSize.length], 60);
    expect(_editing(t).model!.solids.single.sizes[SolidSize.length], 60);
    expect(_editing(t).model!.selected, [0]);
    c.redo();
    await settle(t);
    expect(_editing(t).model!.solids.single.sizes[SolidSize.length], 80);

    // What can't be made is refused, and the drawing keeps what it had.
    await _enter(t, 'Length', '0');
    expect(find.textContaining('must be above zero'), findsOne);
    expect(_inDrawing(c).single.sizes[SolidSize.length], 80);

    await t.tap(find.text('Finish'));
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
    expect(find.byType(SolidsPanel), findsNothing);
    expect(_scene(t).marks, isEmpty);
  });

  testWidgets('a face is pulled, picked or not', (t) async {
    final c = await _open(t);
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await _makeTall(t);
    await t.tap(find.text('Push and pull'));
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
    expect(c.command!.prompt, startsWith('Specify how far'));
    c.commandInput('5');
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).single.volume, closeTo(60 * 40 * 25, 1e-6));
    // It goes on, with the step there.
    expect(_editing(t).isOpen, isTrue);
    final step = _editing(t).model!.solids.single.history.last;
    expect(step.feature.pulled, isTrue);
    _editing(t).model!.selected = [0, 1];
    await settle(t);
    await _enter(t, 'Distance', '8');
    expect(_inDrawing(c).single.volume, closeTo(60 * 40 * 28, 1e-6));

    // With none picked the command asks for one.
    _editing(t).model!.selected = null;
    c.runCommand('PRESSPULL');
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
    expect(c.command!.prompt, startsWith('Select a flat face'));
    final at = (c.entities.first as CadInsert).position;
    c.commandInput('${at.x + 60},${at.y + 20},${at.z + 10}');
    c.commandInput('-10');
    await settle(t);
    expect(c.command, isNull);
    expect(_editing(t).isOpen, isFalse);
    expect(_inDrawing(c).single.volume, closeTo(50 * 40 * 28, 1e-6));
  });

  testWidgets('a solid is hollowed out, and gets thicker walls', (t) async {
    final c = await _open(t);
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await _makeTall(t);
    await t.tap(find.text('Hollow out'));
    await settle(t);
    expect(c.command!.prompt, startsWith('Click more faces'));
    c.commandInput('2');
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).single.volume, closeTo(48000 - 56 * 36 * 18, 2));
    // It goes on, with the step there.
    expect(_editing(t).isOpen, isTrue);
    _editing(t).model!.selected = [0];
    await settle(t);
    await _enter(t, 'Thickness', '4');
    expect(_inDrawing(c).single.volume, closeTo(48000 - 52 * 32 * 16, 2));
    await t.tap(find.text('Fill it again'));
    await settle(t);
    expect(_inDrawing(c).single.kind, SolidKind.box);
  });

  testWidgets('edges are picked and rounded', (t) async {
    final c = await _open(t);
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await _click(t, _at(t, const CadVec3(30, 0, 20)));
    expect(_editing(t).edges.picked(), hasLength(1));
    // Again lets go of it.
    await _click(t, _at(t, const CadVec3(30, 0, 20)));
    expect(_editing(t).edges.picked(), isEmpty);
    await _click(t, _at(t, const CadVec3(30, 0, 20)));
    // One behind the solid is not to be had: that is a click on the face.
    final behind = _at(t, const CadVec3(30, 40, 0));
    expect(_scene(t).pick(behind - t.getTopLeft(_view)), isNotNull);
    await _click(t, behind);
    expect(_editing(t).edges.picked(), hasLength(1));
    expect(_editing(t).face, isNotNull);
    c.runCommand('FILLETEDGE');
    await settle(t);
    await _draw(t);
    final round = _inDrawing(c).single;
    expect(round.kind, SolidKind.fillet);
    expect(round.edges, hasLength(1));
    expect(_editing(t).edges.picked(), isEmpty);
  });

  testWidgets('chamfers take two distances, or an angle', (t) async {
    final c = await _open(t);
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await _click(t, _at(t, const CadVec3(30, 0, 20)));
    c.runCommand('CHAMFEREDGE');
    await settle(t);
    await _draw(t);
    await _makeTall(t);
    SolidFeature chamfer() => _inDrawing(c).single;
    expect(chamfer().sizes, {SolidSize.distance: 2});
    expect(find.text('Second distance'), findsNothing);
    expect(find.byTooltip('Swap sides'), findsNothing);

    Future<void> choose(String now, String next) async {
      await t.tap(find.text(now));
      await settle(t);
      await t.tap(find.text(next).last);
      await settle(t);
      await _draw(t);
    }

    await choose('Equal distances', 'Two distances');
    await _enter(t, 'Second distance', '6');
    expect(chamfer().volume, closeTo(60 * 40 * 20 - 60 * 6, 1e-6));
    final side = chamfer().edges.single.side!;
    await t.tap(find.byTooltip('Swap sides'));
    await settle(t);
    final other = chamfer().edges.single.side!;
    expect(side.dot(other), closeTo(0, 1e-9));

    await choose('Two distances', 'Distance and angle');
    expect(find.text('Second distance'), findsNothing);
    await _enter(t, 'Angle', '45');
    expect(chamfer().volume, closeTo(60 * 40 * 20 - 60 * 2, 1e-6));
    expect(chamfer().edges.single.side, other);
    // A cut that can't be made is refused.
    await _enter(t, 'Angle', '100');
    expect(find.textContaining('does not reach the other face'), findsOne);
    expect(chamfer().numbers['angle'], closeTo(45, 1e-9));

    await choose('Distance and angle', 'Equal distances');
    expect(chamfer().sizes, {SolidSize.distance: 2});
  });

  testWidgets('a bar gets a thread of its size', (t) async {
    const bar = SolidFeature(
      kind: SolidKind.cylinder,
      sizes: {SolidSize.radius: 10, SolidSize.height: 30},
    );
    final c = await _open(t, [bar]);
    await _makeTall(t);
    SolidFeature first() => _inDrawing(c).single;

    final m = _editing(t).model!..selected = [0];
    final rim = m.edges.indexWhere(
      (e) => e.curve is EllipseCurve && e.middle.z > 29,
    );
    m.blend(SolidKind.thread, {rim});
    await settle(t);
    await _draw(t);
    expect(first().kind, SolidKind.thread);
    expect(first().numbers, containsPair('diameter', 20));
    expect(first().numbers, containsPair('pitch', 2.5));
    final block = c.drawing.block((c.entities.first as CadInsert).block)!;
    expect(block.entities.whereType<CadPolyline>(), hasLength(1));

    await t.tap(find.text('M20').last);
    await settle(t);
    await t.tap(find.text('M20x1.5').last);
    await settle(t);
    expect(first().numbers, containsPair('pitch', 1.5));
    await t.tap(find.text('Whole length'));
    await settle(t);
    await _enter(t, 'Length', '12');
    expect(first().threads.single.lines.single.last.z, closeTo(18, 1e-9));
    // Another thread that doesn't fit is refused.
    await _enter(t, 'Diameter', '30');
    expect(find.textContaining('does not fit a bar'), findsOne);
    expect(first().numbers, containsPair('diameter', 20));

    m.selected = [0, 0];
    m.update((s) => s.withNumber('radius', 40));
    await settle(t);
    expect(first().problem, contains('does not fit a bar'));
  });

  testWidgets('a bar no thread fits stays as it is', (t) async {
    final c = await _open(t, const [
      SolidFeature(
        kind: SolidKind.cylinder,
        sizes: {SolidSize.radius: 100, SolidSize.height: 30},
      ),
    ]);
    final m = _editing(t).model!..selected = [0];
    m.blend(SolidKind.thread, {
      m.edges.indexWhere((e) => e.curve is EllipseCurve),
    });
    await settle(t);
    expect(find.textContaining('No metric thread fits'), findsOne);
    expect(_inDrawing(c).single.kind, SolidKind.cylinder);
  });

  testWidgets('shapes are added and combined', (t) async {
    final c = await _open(t, [_box(0), _box(100)]);
    c.runCommand('CYLINDER');
    await settle(t);
    expect(_inDrawing(c), hasLength(3));
    expect(_editing(t).model!.selected, [2]);

    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await t.tap(find.text('Union').first);
    await settle(t);
    expect(find.textContaining('to combine it with'), findsWidgets);
    await _click(t, _at(t, const CadVec3(130, 20, 20)));
    expect(_inDrawing(c), hasLength(2));
    expect(_inDrawing(c).first.kind, SolidKind.union);
    // One of its parts is pointed out where it is.
    _editing(t).model!.selected = [0, 1];
    await settle(t);
    final line = _scene(t).marks.single.lines;
    final left = line.map((p) => p.x).reduce(math.min);
    expect(left - _editing(t).part!.position.x, closeTo(100, 1e-6));
  });

  testWidgets('new ones start in the view', (t) async {
    final c = await newDrawing(t);
    c.runCommand('BOX');
    await settle(t);
    await _draw(t);
    expect(find.byType(SolidsPage), findsNothing);
    expect(_inDrawing(c), hasLength(1));
    expect(_editing(t).part, isNotNull);
    c.undo();
    await settle(t);
    expect(c.entities, isEmpty);
    expect(_editing(t).isOpen, isFalse);

    // Without a shape to start with, the panel has them.
    c.runCommand('SOLIDS');
    await settle(t);
    await _draw(t);
    expect(_editing(t).isOpen, isTrue);
    expect(c.entities, isEmpty);
    await t.tap(find.text('Sphere'));
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).map((s) => s.kind), contains(SolidKind.sphere));
  });

  testWidgets('those from a file go into the drawing at once', (t) async {
    final c = await _open(t);
    final editing = _editing(t)..close();
    expect(editing.open(SolidModel.from(PartSource.solids([_box(5)]))), isTrue);
    await settle(t);
    await _draw(t);
    expect(c.entities, hasLength(2));
    expect(editing.part, same(c.entities.last));
    expect(editing.model!.dirty, isFalse);
    expect(c.selection, isEmpty);
  });

  testWidgets('sketches are drawn over the solids', (t) async {
    final c = await _open(t, [_box(0), _box(100)]);
    final editing = _editing(t), sketching = editing.sketching;
    final view = find.byType(SketchView);

    Future<void> press(String button) async {
      await t.ensureVisible(find.text(button));
      await t.pump();
      await t.tap(find.text(button));
    }

    /// A circle by its middle and a point on it.
    Future<void> circle(double x, double y, double r) async {
      final s = t.state<SketchViewState>(view), at = t.getTopLeft(view);
      sketching.sketch!.model.tool = SketchTool.circle;
      await t.pump();
      await click(t, at + s.toScreen(x, y));
      await click(t, at + s.toScreen(x + r, y));
      await settle(t);
    }

    // A hole in the top of the second one.
    await _click(t, _at(t, const CadVec3(130, 20, 20)));
    await press('Cut from face');
    await settle(t);
    await _draw(t);
    expect(find.byType(SketchPage), findsNothing);
    expect(find.byType(SketchPanel), findsOne);
    expect(find.text('Finish'), findsOne);
    expect(find.text('Editing PART1'), findsOne);
    final s = t.state<SketchViewState>(view);
    final top = editing.part!.position + const CadVec3(100, 0, 20);
    for (final (x, y) in [(0.0, 0.0), (60.0, 0.0), (0.0, 40.0)]) {
      final seen = _scene(t).project(top + CadVec3(x, y));
      expect((seen - s.toScreen(x, y)).distance, lessThan(0.01));
    }
    await circle(30, 20, 5);
    await t.tap(find.text('Finish'));
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).last.kind, SolidKind.subtraction);
    expect(editing.isOpen, isTrue);
    expect(find.byType(SolidsPanel), findsOne);
    // It is one step to undo, and can be drawn again where it is.
    final path = editing.model!.selected!;
    expect(path, [1, 1]);
    await press('Edit sketch');
    await settle(t);
    await _draw(t);
    final again = t.state<SketchViewState>(view);
    final middle = _scene(t).project(top + const CadVec3(30, 20));
    expect((middle - again.toScreen(30, 20)).distance, lessThan(0.01));
    await t.tap(find.text('Cancel'));
    await settle(t);
    c.undo();
    await settle(t);
    expect(_inDrawing(c).last.kind, SolidKind.box);

    // Nothing drawn is nothing lost: a command goes ahead.
    editing.model!.selected = null;
    await settle(t);
    await _click(t, _at(t, const CadVec3(130, 20, 20)));
    await press('Add on face');
    await settle(t);
    c.runCommand('MOVE');
    await settle(t);
    expect(sketching.sketch, isNull);
    expect(editing.isOpen, isFalse);
    expect(c.command, isNotNull);
  });

  testWidgets('a new one can start from a sketch', (t) async {
    final c = await newDrawing(t);
    c.runCommand('SOLIDS');
    await settle(t);
    await _draw(t);
    await t.tap(find.widgetWithText(OutlinedButton, 'Sketch'));
    await settle(t);
    await _draw(t);
    final view = find.byType(SketchView);
    final at = t.getCenter(view);
    await click(t, at);
    await click(t, at + const Offset(80, -60));
    await settle(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    await _draw(t);
    expect(view, findsNothing);
    expect(_inDrawing(c).single.kind, SolidKind.extrusion);
    // All of it is in view.
    final m = _editing(t).model!;
    for (final p in m.mesh.points) {
      expect(t.getRect(_view).contains(_at(t, p)), isTrue);
    }
  });

  testWidgets('keys let go of one thing after another', (t) async {
    final c = await _open(t, [_box(0), _box(100)]);
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await _click(t, _at(t, const CadVec3(30, 0, 20)));
    final m = _editing(t).model!;
    Future<void> escape() async {
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(t);
    }

    await escape();
    expect(_editing(t).edges.picked(), isEmpty);
    expect(m.selected, [0]);
    await escape();
    expect(m.selected, isNull);
    await escape();
    expect(_editing(t).isOpen, isFalse);

    c.runCommand('SOLIDS');
    await settle(t);
    await _draw(t);
    await _click(t, _at(t, const CadVec3(30, 20, 20)));
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await settle(t);
    expect(_inDrawing(c), hasLength(1));

    // With nothing left it can still be added to, and undone.
    _editing(t).model!
      ..selected = [0]
      ..deleteSelected();
    await settle(t);
    expect(_inDrawing(c), isEmpty);
    expect(_editing(t).isOpen, isTrue);
    c.undo();
    await settle(t);
    expect(_editing(t).model!.solids, hasLength(1));
  });

  testWidgets('a double-click goes on with another part', (t) async {
    final c = await _open(t);
    _editing(t).close();
    keepPart(
      c,
      PartSource.sheetMetal(
        SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
      ),
      label: 'Part',
    );
    c.clearSelection();
    await settle(t);
    c.select([c.entities.first]);
    c.runCommand('SOLIDS');
    await settle(t);
    _scene(t).fit();
    await _draw(t);
    final other = c.entities[1] as CadInsert;
    final at =
        t.getTopLeft(_view) +
        _scene(t).project(other.position + const CadVec3(50, 30, 2));
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    await _draw(t);
    expect(_editing(t).isOpen, isFalse);
    final sheet = t.widget<PartEditingBar>(find.byType(PartEditingBar)).editing;
    expect(sheet.part, same(other));
    // Only one at a time.
    c.select([c.entities.first]);
    c.runCommand('SOLIDS');
    await settle(t);
    expect(sheet.isOpen, isFalse);
    expect(_editing(t).isOpen, isTrue);
  });

  testWidgets('the menus', (t) async {
    await _open(t);
    await click(
      t,
      _at(t, const CadVec3(30, 20, 20)),
      buttons: kSecondaryButton,
    );
    await settle(t);
    expect(_editing(t).model!.selected, [0]);
    expect(find.widgetWithText(MenuItemButton, 'Delete solid'), findsOne);
    expect(find.widgetWithText(MenuItemButton, 'Finish'), findsOne);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    await t.tap(find.byIcon(Icons.more_horiz).last);
    await settle(t);
    expect(find.textContaining('STEP'), findsOne);
  });

  testWidgets('a phone has the page', (t) async {
    final c = await newDrawing(t, size: const Size(700, 1000));
    c.runCommand('BOX');
    await settle(t);
    await settle(t);
    expect(find.byType(SolidsPage), findsOne);
  });
}
