import 'dart:math' as math;

import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/filter_dropdown.dart';
import 'package:dartcad/src/history_tree.dart';
import 'package:dartcad/src/part_editing.dart';
import 'package:dartcad/src/part_editing_bar.dart';
import 'package:dartcad/src/part_widgets.dart';
import 'package:dartcad/src/parts.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sheet_metal_panel.dart';
import 'package:dartcad/src/sheet_toolbar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

final _view = find.byType(CadSceneView);

CadSceneController _scene(WidgetTester t) =>
    t.widget<CadSceneView>(_view).controller;

PartEditing _editing(WidgetTester t) =>
    t.widget<PartEditingBar>(find.byType(PartEditingBar)).editing;

/// Lets the engine finish the pictures of the 3D view.
Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

/// A plate of 100 by 60 with a flange along its far side.
SheetMetalPart _plate() => SheetMetalPart(
  outline: rectangleLoop(0, 0, 100, 60),
  thickness: 2,
  flanges: const [SheetFlange(edge: 2, length: 20, angle: math.pi / 2)],
);

/// A drawing with two such parts, the first of them being edited.
Future<CadViewController> _open(WidgetTester t) async {
  final c = await newDrawing(t);
  for (var i = 0; i < 2; i++) {
    keepPart(c, PartSource.sheetMetal(_plate()), label: 'Part');
    c.clearSelection();
  }
  await settle(t);
  c.select([c.entities.first]);
  c.runCommand('SM');
  await settle(t);
  await _draw(t);
  return c;
}

SheetMetalPart _inDrawing(CadViewController c, [int i = 0]) =>
    partIn(c.drawing, [c.entities[i]])!.sheetMetal!;

/// On the screen, a point of the part that is being edited.
Offset _at(WidgetTester t, CadVec3 p) {
  final e = _editing(t).part!;
  return t.getTopLeft(_view) + _scene(t).project(e.position + p);
}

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

void main() {
  testWidgets(
    'sheet metal replaces only the sketch in place and undo restores it',
    (t) async {
      final c = await newDrawing(t);
      const hole = CadCircle(
        CadEntityProps(),
        center: CadVec3(120, 230, 5),
        radius: 3,
      );
      final sides = rectangleLoop(100, 200, 100, 60);
      CadVec3 at(int i) => CadVec3(sides[i % 4].x, sides[i % 4].y, 5);
      final outline = [
        for (var i = 0; i < 4; i++)
          CadLine(const CadEntityProps(), start: at(i), end: at(i + 1)),
      ];
      final spare = [
        line(0, 0, 20, 10),
        const CadCircle(
          CadEntityProps(),
          center: CadVec3(300, 220),
          radius: 10,
        ),
      ];
      final all = [...spare, ...outline, hole];
      c.addEntities(all, select: true);
      c.runCommand('SHEETMETAL');
      await settle(t);
      await _draw(t);
      final insert = c.entities.whereType<CadInsert>().single;
      expect(insert.position, const CadVec3(100, 200, 5));
      expect(c.entities, [...spare, insert]);
      expect(_inDrawing(c, 2).holes, hasLength(1));
      expect(_editing(t).part, same(insert));
      c.undo();
      await settle(t);
      expect(c.entities, all);
      expect(partsOf(c.drawing), isEmpty);
      c.redo();
      await settle(t);
      expect(c.entities, [...spare, insert]);
    },
  );

  testWidgets('a part is changed where it stands', (t) async {
    final c = await _open(t);
    expect(find.byType(SheetMetalPage), findsNothing);
    expect(_view, findsOne);
    expect(find.byType(SheetMetalPanel), findsOne);
    expect(find.text('Editing PART1'), findsOne);
    final model = _editing(t).model!;

    // The far flange, by a face of it.
    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    expect(model.step.shape, isA<FlangeShape>());
    expect(_scene(t).marks, isNotEmpty);
    await _enter(t, 'Length', '30');
    expect(_inDrawing(c).flanges.single.length, 30);
    // The other is a part of its own.
    expect(_inDrawing(c, 1).flanges.single.length, 20);

    // The drawing's own undo takes it back, and the panel follows.
    final edits = c.session.undoLabel;
    expect(edits, 'Sheet metal');
    c.undo();
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 20);
    expect(_editing(t).model!.part.flanges.single.length, 20);
    expect(model.step.shape, isA<FlangeShape>());
    c.redo();
    await settle(t);
    expect(model.part.flanges.single.length, 30);

    // Nothing is left to save apart from the drawing.
    expect(model.dirty, isFalse);
    expect(c.session.dirty, isTrue);
    await t.tap(find.text('Finish'));
    await settle(t);
    expect(find.byType(SheetMetalPanel), findsNothing);
    expect(_view, findsOne);
    expect(_scene(t).marks, isEmpty);
    expect(_inDrawing(c).flanges.single.length, 30);
  });

  testWidgets('the tree of parts goes along with it', (t) async {
    final c = await _open(t);
    _editing(t).close();
    await settle(t);
    Finder row(String text) => find.descendant(
      of: find.byType(HistoryTree),
      matching: find.text(text),
    );
    Future<void> toggle(String text) async {
      final y = t.getCenter(row(text)).dy;
      final arrow = find
          .byWidgetPredicate((w) => '${w.key}'.contains('open '))
          .evaluate()
          .map((e) => t.getCenter(find.byWidget(e.widget)))
          .firstWhere((at) => (at.dy - y).abs() < 3);
      await t.tapAt(arrow);
      await settle(t);
    }

    // It was opened to work on.
    await t.tapAt(t.getCenter(row('Flange 1')), buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text('Edit part'));
    await settle(t);
    await _draw(t);
    final model = _editing(t).model!;
    expect(model.step.shape, isA<FlangeShape>());
    expect(c.outlines, isEmpty);

    // Rows choose its steps without ending the work.
    await t.tap(row('Base'));
    await settle(t);
    expect(_editing(t).model, model);
    expect(model.step.on, isNull);
    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    expect(model.step.shape, isA<FlangeShape>());

    // Sizes there change the same part, as one step to undo.
    await toggle('Flange 1');
    await t.enterText(
      find.descendant(
        of: find.ancestor(of: row('Length'), matching: find.byType(Row)).first,
        matching: find.byType(TextField),
      ),
      '35',
    );
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 35);
    expect(_editing(t).model, model);
    expect(model.part.flanges.single.length, 35);
    c.undo();
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 20);

    // Formulas do as well.
    final length = find.descendant(
      of: find.ancestor(of: row('Length'), matching: find.byType(Row)).first,
      matching: find.byType(TextField),
    );
    await t.enterText(length, 'wall = 60 / 2');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 30);
    expect(model.step.formulas['length'], contains('wall'));
    await t.enterText(length, '22');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 22);
    expect(model.step.formulas, isEmpty);

    // A step that a tool adds is chosen there too.
    c.runCommand('SMHOLE');
    await settle(t);
    expect(model.step.shape, isA<HoleShape>());
    expect(row('Hole 1'), findsOne);

    // Going to another part ends it.
    await t.tap(row('PART2'));
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
  });

  testWidgets('names go into the drawing with the part', (t) async {
    final c = await _open(t);
    final m = _editing(t).model!;
    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    await _enter(t, 'Length', 'wall = 60 / 2');
    expect(_inDrawing(c).flanges.single.length, 30);
    PartSource source() => partIn(c.drawing, [c.entities.first])!;
    expect(source().sheetHistory!.parameters.names, ['wall']);

    await t.tap(find.text('Named sizes'));
    await settle(t);
    await t.enterText(find.byKey(const ValueKey('formula wall')), '35');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    await t.tap(find.text('Close'));
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 35);

    // The drawing's undo takes the name's size back too.
    c.undo();
    await settle(t);
    expect(_inDrawing(c).flanges.single.length, 30);
    expect(m.parameters.valueOf('wall'), 30);
    c.undo();
    await settle(t);
    expect(m.parameters.isEmpty, isTrue);
    expect(source().sheetHistory!.parameters.isEmpty, isTrue);
  });

  testWidgets('a hole gets a thread', (t) async {
    final c = await _open(t);
    c.runCommand('SMHOLE');
    await settle(t);
    HoleShape hole() => _editing(t).model!.step.shape as HoleShape;
    final before = HoleSize.of(hole().outline).width;
    c.runCommand('THREAD');
    await settle(t);
    final thread = hole().thread!;
    expect(thread.diameter - thread.pitch, closeTo(before, 0.8));
    expect(_inDrawing(c).taps, hasLength(1));
    expect(
      c.drawing.blocks.values.expand(
        (b) => b.entities.whereType<CadPolyline>(),
      ),
      isNotEmpty,
    );

    // Any size can be chosen, and the hole follows.
    final box = find.byKey(ValueKey('thread ${_editing(t).model!.step.id}'));
    await t.ensureVisible(box);
    await settle(t);
    await t.tap(box);
    await settle(t);
    await t.enterText(
      find.descendant(of: box, matching: find.byType(EditableText)),
      'M5',
    );
    await settle(t);
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(hole().thread, (diameter: 5.0, pitch: 0.8));
    expect(HoleSize.of(hole().outline).width, closeTo(4.2, 1e-9));
    c.undo();
    await settle(t);
    expect(hole().thread, thread);
  });

  testWidgets('tools go on the edge that is clicked', (t) async {
    final c = await _open(t);
    c.runCommand('SMFLANGE');
    await settle(t);
    expect(find.text('Click an edge of the part.'), findsOne);
    await _click(t, _at(t, const CadVec3(50, 0, 2)));
    expect(find.text('Click an edge of the part.'), findsNothing);
    expect(_inDrawing(c).flanges, hasLength(2));
    expect(_inDrawing(c).flanges.last.edge, 0);
    c.runCommand('SMHOLE');
    await settle(t);
    expect(_inDrawing(c).flanges.last.holes, hasLength(1));

    // Delete takes away what is selected, Escape lets go and then ends it.
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    await settle(t);
    expect(_inDrawing(c).flanges.last.holes, isEmpty);
    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(_editing(t).model!.step.on, isNull);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
  });

  testWidgets('one step bends several edges with the same options', (t) async {
    final c = await _open(t);
    final m = _editing(t).model!;

    // It is for a flange that is there already.
    c.runCommand('SMADDEDGE');
    await settle(t);
    expect(m.error, contains('Select the flange'));
    expect(_editing(t).tool, isNull);

    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    await t.tap(find.widgetWithText(OutlinedButton, 'Bend another edge'));
    await settle(t);
    expect(_editing(t).tool, SheetTool.addEdge);
    // One edge after another, each a step to undo.
    await _click(t, _at(t, const CadVec3(50, 0, 2)));
    await _click(t, _at(t, const CadVec3(100, 30, 2)));
    expect(_inDrawing(c).flanges.map((f) => f.edge), [2, 0, 1]);
    expect(m.wholeGroup, isTrue);
    expect(find.text('Flange 1 ×3'), findsWidgets);
    // An edge that has no room for one is refused, and nothing changes.
    await _click(t, _at(t, const CadVec3(50, 0, 2)));
    expect(_inDrawing(c).flanges, hasLength(3));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(_editing(t).tool, isNull);
    c.undo();
    await settle(t);
    expect(_inDrawing(c).flanges, hasLength(2));
    c.redo();
    await settle(t);
    await _draw(t);
    m.selectGroup(m.history.step(1));
    await settle(t);

    // Everything one flange has is there for all of them.
    List<SheetFlange> flanges() => _inDrawing(c).flanges;
    Future<void> choose(String label, String to) async {
      final row = find.ancestor(
        of: find.text(label),
        matching: find.byType(PanelRow),
      );
      await t.ensureVisible(row);
      await settle(t);
      await t.tap(
        find.descendant(
          of: row,
          matching: find.byWidgetPredicate((w) => w is FilterDropdown),
        ),
      );
      await settle(t);
      await t.tap(find.text(to).last);
      await settle(t);
    }

    await choose('Length from', 'Inside faces');
    await choose('Position', 'Material inside');
    await _enter(t, 'Offset', '3');
    await choose('End corner', 'Edges meet');
    await _enter(t, 'Gap', '0.5');
    await _enter(t, 'Corner radius', '2');
    expect(m.error, isNull);
    for (final f in flanges()) {
      expect(f.measure, FlangeLength.inside);
      expect(f.position, FlangePosition.materialInside);
      expect(f.offset, 3);
      expect(f.cornerRadius, 2);
    }
    expect(
      [for (final x in _inDrawing(c).corners) (x.joint.style, x.joint.gap)],
      [(CornerStyle.meet, 0.5), (CornerStyle.meet, 0.5)],
    );

    // Where they differ no value shows, and a new one is for all.
    m.step = m.history.steps[2];
    m.updateSelected((f) => f.copyWith(length: 25, down: false));
    m.selectGroup(m.history.step(1));
    await settle(t);
    final length = find.descendant(
      of: find.ancestor(
        of: find.text('Length'),
        matching: find.byType(PanelRow),
      ),
      matching: find.byType(TextField),
    );
    expect(t.widget<TextField>(length).controller!.text, isEmpty);
    expect(t.widget<TextField>(length).decoration!.hintText, '*VARIES*');
    expect({for (final f in flanges()) f.length}, {20, 25});
    await _enter(t, 'Length', '22');
    expect({for (final f in flanges()) f.length}, {22});
  });

  testWidgets('unfolding is only for looking', (t) async {
    final c = await _open(t);
    final edits = c.session.undoLabel, before = _inDrawing(c).toJson();
    final height = _scene(t).scene.box((_) => true)!;
    final scene = _scene(t).scene, tints = _scene(t).tints;
    final panel = t.widget(find.byType(SheetMetalPanel));
    _editing(t).model!.fold = 0;
    await _draw(t);
    final (:place, scene: shown) = _scene(t).standIn!;
    expect(place.insert, c.entities[0]);
    final flat = shown.box((_) => true)!;
    expect(height.$2.z - height.$1.z, greaterThan(15));
    expect(flat.$2.z - flat.$1.z, closeTo(2, 1e-6));
    expect(flat.$2.y - flat.$1.y, greaterThan(75));
    // The rest stays as it was, so that dragging is smooth.
    expect(_scene(t).scene, same(scene));
    expect(_scene(t).tints, same(tints));
    expect(t.widget(find.byType(SheetMetalPanel)), same(panel));

    // What is seen is what is clicked: past where the part ends when folded.
    final beyond =
        t.getTopLeft(_view) +
        _scene(t).project(
          (c.entities[0] as CadInsert).position + const CadVec3(50, 75, 2),
        );
    final hit = _scene(t).pick(beyond - t.getTopLeft(_view), reach: 0)!;
    expect(hit.place, place);
    expect(hit.point.z, closeTo(2, 0.1));

    // An edge is picked where it is shown.
    final edge = _editing(t).model!
        .edges()
        .firstWhere((e) => e.path.isNotEmpty && e.start.y > 75 && e.end.y > 75);
    await _click(t, _at(t, (edge.start + edge.end) * 0.5));
    expect(_editing(t).edge, isNotNull);
    // And changed there, still unfolded.
    _editing(t).model!.updateSelected((f) => f.copyWith(length: 40));
    await _draw(t);
    final longer = _scene(t).standIn!.scene.box((_) => true)!;
    expect(longer.$2.y - longer.$1.y, greaterThan(flat.$2.y - flat.$1.y + 15));
    c.undo();
    await _draw(t);

    // Hiding something else makes a new scene.
    c.hideObjects([c.entities[1]]);
    await _draw(t);
    expect(_scene(t).scene, isNot(same(scene)));
    expect(_scene(t).standIn, isNotNull);
    c.showObjects([c.entities[1]]);
    await _draw(t);
    expect(_inDrawing(c).toJson(), before);
    expect(c.session.undoLabel, edits);
    await t.tap(find.text('Finish'));
    await _draw(t);
    final after = _scene(t).scene.box((_) => true)!;
    expect(after.$2.z - after.$1.z, height.$2.z - height.$1.z);
  });

  testWidgets('another part takes over, and commands end it', (t) async {
    final c = await _open(t);
    final other = c.entities[1] as CadInsert;
    _scene(t).fit();
    await _draw(t);
    final at =
        t.getTopLeft(_view) +
        _scene(t).project(other.position + const CadVec3(50, 30, 2));
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    await _draw(t);
    expect(_editing(t).part, same(other));

    c.runCommand('LINE');
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
    c.cancel();

    // Undoing the part itself away ends it too.
    c.select([other]);
    c.runCommand('SM');
    await settle(t);
    expect(_editing(t).isOpen, isTrue);
    c.undo();
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
  });

  testWidgets('a double-click may take long to handle', (t) async {
    final c = await _open(t);
    final other = c.entities[1] as CadInsert;
    _scene(t).fit();
    await _draw(t);
    final at =
        t.getTopLeft(_view) +
        _scene(t).project(other.position + const CadVec3(50, 30, 2));
    // By the clock of the mouse, not of the app.
    Future<void> clicks(int apart, {required int taking}) async {
      for (var i = 0; i < 2; i++) {
        final g = await t.createGesture(kind: PointerDeviceKind.mouse);
        await g.down(at, timeStamp: Duration(milliseconds: 5000 + i * apart));
        await g.up();
        await t.runAsync(
          () => Future<void>.delayed(Duration(milliseconds: taking)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
      await _draw(t);
    }

    await clicks(900, taking: 1);
    expect(_editing(t).part, isNot(same(other)));
    await clicks(150, taking: 400);
    expect(_editing(t).part, same(other));
  });

  testWidgets('a step picked in a closed group shows its sizes', (t) async {
    final c = await newDrawing(t);
    final angle = find.widgetWithText(PanelNumber, 'Angle');
    final history = SheetHistory([
      SheetStep(
        id: 0,
        shape: BaseShape(
          SheetMetalPart(outline: rectangleLoop(0, 0, 100, 60), thickness: 2),
        ),
      ),
      for (final edge in [0, 2])
        SheetStep(
          id: edge + 1,
          on: 0,
          group: 1,
          shape: FlangeShape(
            SheetFlange(edge: edge, length: 20, angle: math.pi / 2),
          ),
        ),
    ]);
    keepPart(c, PartSource.sheetHistory(history), label: 'Part');
    await settle(t);
    c.runCommand('SM');
    await settle(t);
    await _draw(t);
    expect(angle, findsNothing);
    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    expect(_editing(t).model!.step.id, 3);
    expect(angle, findsOne);
    await _enter(t, 'Length', '30');
    expect(_inDrawing(c).flanges.map((f) => f.length), [20, 30]);

    // It can still be closed.
    await t.tap(find.byIcon(Icons.expand_less).first);
    await settle(t);
    expect(angle, findsNothing);
  });

  testWidgets('a workshop drawing of it, and the way back', (t) async {
    final c = await _open(t);
    c.runCommand('SMDRAWING');
    await settle(t);
    await t.enterText(inRow<TextField>('Title'), 'Bracket');
    await t.tap(find.text('OK'));
    await settle(t);
    await settle(t);
    expect(c.layout!.name, 'Bracket');
    expect(_view, findsNothing);
    expect(find.byType(SheetMetalPanel), findsNothing);

    // From the sheet, the part last worked on.
    c.clearSelection();
    c.runCommand('SM');
    await settle(t);
    await _draw(t);
    expect(c.layout, isNull);
    expect(_editing(t).isOpen, isTrue);
    _editing(t).model!.addFlange(const [], 0);
    await settle(t);
    final id = _editing(t).model!.source.id;
    expect(partWithId(c.drawing, id)!.sheetMetal!.flanges, hasLength(2));
  });

  testWidgets('of several copies the one picked', (t) async {
    final c = await _open(t);
    _editing(t).close();
    final first = c.entities.first as CadInsert;
    final copy = CadInsert(
      first.props,
      block: first.block,
      position: const CadVec3(0, 200, 0),
    );
    c.session.change(c.entities, add: [copy]);
    c.select([copy]);
    c.runCommand('SM');
    await settle(t);
    expect(_editing(t).part, same(copy));
    // What is changed is all of them.
    _editing(t).model!.addFlange(const [], 0);
    await settle(t);
    expect(_editing(t).part!.position.y, 200);
    expect(_inDrawing(c).flanges, hasLength(2));
    expect(_inDrawing(c, 1).flanges, hasLength(1));
  });

  testWidgets('one that the view does not show has a page', (t) async {
    final c = await newDrawing(t);
    keepPart(c, PartSource.sheetMetal(_plate()), label: 'Part');
    c.runCommand('SM');
    await settle(t);
    await t.tap(find.text('Finish'));
    await settle(t);
    c.setLayerVisible('0', false);
    await settle(t);
    // The one last worked on.
    c.runCommand('SM');
    await settle(t);
    await settle(t);
    expect(find.byType(SheetMetalPage), findsOne);
  });

  testWidgets('each tab has its own', (t) async {
    await _open(t);
    final first = _editing(t)..use(SheetTool.flange);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('New drawing').last);
    await settle(t);
    expect(_editing(t), isNot(same(first)));
    expect(_editing(t).isOpen, isFalse);
    expect(first.isOpen, isTrue);
    await t.tap(tab('Untitled').first);
    await settle(t);
    await _draw(t);
    expect(_editing(t), same(first));
    expect(first.tool, SheetTool.flange);
    expect(find.byType(SheetMetalPanel), findsOne);
  });

  testWidgets('a right-click is about what it is on', (t) async {
    final c = await _open(t);
    Future<void> menu(CadVec3 p) async {
      final g = await t.startGesture(
        _at(t, p),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryButton,
      );
      await g.up();
      await settle(t);
    }

    await menu(const CadVec3(50, 64, 12));
    expect(_editing(t).model!.step.shape, isA<FlangeShape>());
    await t.tap(find.widgetWithText(CadMenuItem, 'Round hole'));
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).flanges.single.holes, hasLength(1));

    await menu(const CadVec3(50, 0, 2));
    expect(_editing(t).edge!.edge, 0);
    await t.tap(find.widgetWithText(CadMenuItem, 'Add hem'));
    await settle(t);
    await _draw(t);
    expect(_inDrawing(c).flanges, hasLength(2));

    await menu(const CadVec3(50, 30, 2));
    await t.tap(find.widgetWithText(CadMenuItem, 'Finish'));
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
  });

  testWidgets('selecting objects ends it', (t) async {
    final c = await _open(t);
    c.select(c.entities);
    await settle(t);
    expect(_editing(t).isOpen, isFalse);
    expect(c.selection, hasLength(2));
  });

  testWidgets('it is followed when it is moved', (t) async {
    final c = await _open(t);
    final first = c.entities.first as CadInsert;
    CadInsert at(double y) =>
        CadInsert(first.props, block: first.block, position: CadVec3(0, y, 0));
    c.session.change(c.entities, add: [at(500)]);
    c.session.change(c.entities, replace: {first: at(50)});
    await settle(t);
    await _draw(t);
    expect(_editing(t).isOpen, isTrue);
    expect(_editing(t).part!.position.y, 50);
    // From under the bars of the view.
    _scene(t).fit();
    await _draw(t);
    await _click(t, _at(t, const CadVec3(50, 64, 12)));
    expect(_editing(t).model!.step.shape, isA<FlangeShape>());
    expect(_scene(t).marks, isNotEmpty);
  });
}
