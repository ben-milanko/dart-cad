import 'dart:math' as math;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/assembly_model.dart';
import 'package:dartcad/src/assembly_panel.dart';
import 'package:dartcad/src/parts.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const props = CadEntityProps();

CadBlock block(String name, TriMesh m) => CadBlock(
  name,
  readSurfaces: () => [
    for (final face in m.faces.toSet())
      CadSurface(
        props,
        points: m.points,
        faces: [
          for (var i = 0; i < m.triangleCount; i++)
            if (m.faces[i] == face) m.triangles.sublist(i * 3, i * 3 + 3),
        ],
      ),
  ],
);

final plate = SheetMetalPart(
  outline: rectangleLoop(0, 0, 80, 60),
  thickness: 5,
  holes: [circleLoop(20, 20, 6)],
).mesh();
final pin = meshSolid(cylinderSolid(6, 30));

CadInsert at(String name, double x, double y, double z) =>
    CadInsert(props, block: name, position: CadVec3(x, y, z));

/// A drawing in 3D with a plate, a copy of it and a pin.
Future<(CadViewController, AssemblyModel)> open(WidgetTester t) async {
  final c = await newDrawing(t);
  c.session.change(
    c.entities,
    blocks: [block('Plate', plate), block('*U1', plate), block('Pin', pin)],
    add: [at('Plate', 0, 0, 0), at('*U1', 0, 100, 0), at('Pin', 150, 20, 0)],
    label: 'x',
  );
  await settle(t);
  await t.pump();
  // This window has no height for the tree of parts as well.
  c.runCommand('3DHISTORY');
  c.runCommand('3DO');
  await settle(t);
  await t.tap(find.text('Assembly'));
  await drain(t);
  final m = t.widget<AssemblyPanel>(find.byType(AssemblyPanel)).model;
  // The panel takes room from the view.
  m.scene.fit();
  await t.pump();
  return (c, m);
}

/// Where a point of the drawing is on the screen.
Offset seen(WidgetTester t, AssemblyModel m, CadVec3 p) {
  final box = t.getRect(find.byType(CadSceneView));
  final v = m.scene.camera.project(p, box.width, box.height);
  return box.topLeft + Offset(v.x, v.y);
}

Future<void> type(WidgetTester t, String label, String text) async {
  await t.enterText(
    find.descendant(
      of: find.byWidgetPredicate(
        (w) =>
            '${w.runtimeType}' == 'NumberField' &&
            (w as dynamic).label == label,
      ),
      matching: find.byType(TextField),
    ),
    text,
  );
  await t.testTextInput.receiveAction(TextInputAction.done);
  await t.pump();
}

void main() {
  testWidgets('parts are found, moved, turned and copied', (t) async {
    final (c, m) = await open(t);
    expect(find.text('3 parts'), findsOne);
    expect([for (final p in m.parts) p.design], [1, 1, 3]);
    expect(m.parts[1].name, isNull);

    c.select([m.parts[2].insert]);
    await settle(t);
    expect(find.text('1 part selected'), findsOne);
    await type(t, 'Move X', '-10');
    await type(t, 'Move Z', '4.5');
    await t.tap(find.widgetWithText(FilledButton, 'Move'));
    await settle(t);
    expect(m.parts[2].place.origin, const CadVec3(140, 20, 4.5));
    expect(c.undoLabel, 'Move');
    expect(m.selected.single.number, 3);

    await t.scrollUntilVisible(
      find.text('Turn about X'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(AssemblyPanel),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(t);
    await t.tap(find.text('Turn about X'));
    await settle(t);
    expect(m.parts[2].place.z.y.abs(), closeTo(1, 1e-9));
    // About its middle.
    expect(m.parts[2].place.movePoint(const CadVec3(0, 0, 15)).z, 19.5);
    c.undo();
    await settle(t);
    expect(m.parts[2].place.z.z, 1);

    c.select([m.parts[2].insert]);
    m.copy(3, const CadVec3(0, 20));
    await settle(t);
    expect(m.parts, hasLength(6));
    expect(m.parts.last.place.origin.y, 80);
    expect(m.partsCounted.map((r) => r.$2), [2, 4]);
    // Nothing to do.
    final before = c.session.revision;
    m
      ..move(CadVec3.zero)
      ..turn(CadVec3.unitZ, 0)
      ..copy(0, CadVec3.unitZ);
    expect(c.session.revision, before);
  });

  testWidgets('a pin is fitted into a hole by clicking', (t) async {
    final (c, m) = await open(t);
    await t.tap(find.text('Fit'));
    await drain(t);
    expect(find.textContaining('on the part to move'), findsOne);

    // The side of the pin, then the rim of the hole.
    final side = seen(
      t,
      m,
      m.parts[2].place.movePoint(
        CadVec3(-6 * math.sqrt1_2, -6 * math.sqrt1_2, 15),
      ),
    );
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: side + const Offset(0, 9));
    await mouse.moveTo(side);
    await drain(t);
    expect(m.scene.marks, hasLength(1));
    await t.tapAt(side);
    await drain(t);
    expect(find.textContaining('Pin will move'), findsOne);
    await t.tapAt(
      seen(
        t,
        m,
        const CadVec3(20 + 6 * math.sqrt1_2, 20 + 6 * math.sqrt1_2, 5),
      ),
    );
    await drain(t);
    var p = m.parts[2].place;
    expect(p.origin.x, closeTo(20, 1e-6));
    expect(p.origin.y, closeTo(20, 1e-6));
    expect(c.undoLabel, 'Fit');

    // Its top against the plate's, which turns it over in the hole.
    await t.tapAt(seen(t, m, p.movePoint(const CadVec3(0, 0, 30))));
    await drain(t);
    await t.tapAt(seen(t, m, const CadVec3(60, 40, 5)));
    await drain(t);
    p = m.parts[2].place;
    expect(p.z.z, closeTo(-1, 1e-9));
    expect(p.movePoint(const CadVec3(0, 0, 30)).z, closeTo(5, 1e-6));
    expect(p.origin.x, closeTo(20, 1e-6));

    await t.tap(find.text('Flip'));
    await drain(t);
    p = m.parts[2].place;
    expect(p.z.z, closeTo(1, 1e-9));
    expect(p.origin.z, closeTo(-25, 1e-6));
    await type(t, 'Distance between', '3');
    await drain(t);
    p = m.parts[2].place;
    expect(p.movePoint(const CadVec3(0, 0, 30)).z, closeTo(8, 1e-6));

    expect(find.text('Fits'), findsOne);
    expect(m.fits, hasLength(2));
    c.undo();
    await drain(t);
    expect(m.refused, isFalse);
    expect(m.distance, 0);
    c.redo();
    await drain(t);
    expect(m.distance, 3);

    // The same face can't be on two others at once if those stay.
    p = m.parts[2].place;
    c.select([m.parts[0].insert, m.parts[1].insert]);
    m.fixed = true;
    await drain(t);
    await t.tapAt(seen(t, m, p.movePoint(const CadVec3(0, 0, 30))));
    await drain(t);
    await t.tapAt(seen(t, m, const CadVec3(60, 140, 5)));
    await drain(t);
    expect(m.fitting, isNull);
    expect(m.refused, isTrue);
    expect(m.parts[2].place.origin, p.origin);
    m.fixed = false;
    await drain(t);

    // The plate takes the pin along; the pin can't leave its hole.
    c.select([m.parts[0].insert]);
    m.move(const CadVec3(0, 0, 50));
    await drain(t);
    expect(
      m.parts[2].place.movePoint(const CadVec3(0, 0, 30)).z,
      closeTo(58, 1e-6),
    );
    m
      ..fixed = true
      ..move(CadVec3.zero);
    await drain(t);
    expect(m.fixed, isTrue);
    expect(c.undoLabel, 'Fixed in place');
    c.select([m.parts[2].insert]);
    expect(m.fixed, isFalse);
    m.move(const CadVec3(10, 0, 0));
    await drain(t);
    expect(m.parts[2].place.origin.x, closeTo(20, 1e-6));
    expect(m.parts[0].place.origin.z, 50);

    // It all comes back from a file.
    final again = readDxf(encodeDxf(c.drawing));
    final kept = DrawingAssembly.of(again).assembly;
    expect(kept.mates, hasLength(2));
    expect(kept.parts.where((p) => p.held), hasLength(1));

    m.current = m.fits.first;
    await drain(t);
    expect(m.selected.map((p) => p.number), unorderedEquals([1, 3]));
    await t.ensureVisible(find.byTooltip('Remove fit').first);
    await t.tap(find.byTooltip('Remove fit').first);
    await drain(t);
    expect(m.fits, hasLength(1));
    expect(m.current, isNull);
    expect(c.undoLabel, 'Remove fit');
    m.removeFit(m.fits.single);
    // Without a current fit these do nothing.
    m
      ..flip()
      ..distance = 9;
    await drain(t);
    expect(m.fits, isEmpty);
    m.mode = AssemblyMode.select;
    await drain(t);
    expect(m.scene.tool, isNull);
  });

  testWidgets('what is fitted to a part follows it when it changes', (t) async {
    final (c, m) = await open(t);
    // What another program's plate becomes once it is edited.
    final d = c.drawing;
    final (one, moving) = DrawingAssembly.of(d).having(d, m.parts[2].insert);
    final (both, to) = one.having(d, m.parts[0].insert);
    final fitted = both.withAssembly(
      both.assembly
          .addMate(
            MateKind.touch,
            MateEnd(
              moving,
              const MateAnchor.axis(CadVec3.zero, CadVec3.unitZ, radius: 6),
            ),
            MateEnd(
              to,
              const MateAnchor.axis(CadVec3(20, 20), CadVec3.unitZ, radius: 6),
            ),
          )
          .solveMoving({moving})
          .assembly,
    );
    final pinned = moveInsert(
      d,
      m.parts[2].insert,
      m.parts[2].place,
      fitted.assembly.part(moving)!.place,
    );
    c.session.change(
      c.entities,
      replace: {m.parts[2].insert: pinned},
      blocks: [fitted.block(d)!],
    );
    await drain(t);
    expect(m.fits, hasLength(1));
    c.select([m.parts[0].insert]);
    final found = recognizePart(d, c.selection)!;
    // Looking again takes no time.
    expect(recognizePart(d, c.selection), same(found));
    final part = found.part.sheetMetal!;
    PartSource withHole(double x) => found.part.copyWith(
      data: SheetMetalPart(
        outline: part.outline,
        thickness: part.thickness,
        holes: [circleLoop(x, 20, 6)],
      ).toJson(),
    );
    final frame = found.part.frame;
    keepPart(c, withHole(20), label: 'Part', recognized: found);
    await drain(t);
    final first = m.parts[2].place.origin;
    keepPart(c, withHole(30), label: 'Part');
    await drain(t);
    expect(
      (m.parts[2].place.origin - first - frame.moveVector(const CadVec3(10, 0)))
          .length,
      closeTo(0, 1e-6),
    );
    expect(m.fits, hasLength(1));
  });

  testWidgets('a part slides along the face it is taken by', (t) async {
    final (c, m) = await open(t);
    m.mode = AssemblyMode.drag;
    await drain(t);
    final from = seen(t, m, const CadVec3(60, 40, 5));
    final to = seen(t, m, const CadVec3(60, 10, 5));
    await t.dragFrom(from, to - from, kind: PointerDeviceKind.mouse);
    await drain(t);
    final o = m.parts[0].place.origin;
    expect(o.z, closeTo(0, 1e-6));
    expect(o.y, closeTo(-30, 12));
    expect(m.selected.single.number, 1);
    expect(c.undoLabel, 'Move');
    // The view has the keyboard, and leaves shortcuts alone.
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await drain(t);
    expect(m.parts[0].place.origin.y, 0);
    c.redo();
    await drain(t);
    c.select([m.parts[0].insert]);

    // Beside the parts, dragging turns the view.
    final yaw = m.scene.camera.yaw;
    await t.dragFrom(
      t.getRect(find.byType(CadSceneView)).bottomLeft + const Offset(9, -9),
      const Offset(60, 0),
      kind: PointerDeviceKind.mouse,
    );
    await drain(t);
    expect(m.scene.camera.yaw, isNot(yaw));
    await t.tapAt(
      seen(t, m, m.parts[1].place.movePoint(const CadVec3(60, 40, 5))),
    );
    await drain(t);
    expect(m.selected.single.number, 2);
  });

  testWidgets('clashes and the parts list', (t) async {
    final (c, m) = await open(t);
    c.runCommand('INTERFERE');
    await drain(t);
    expect(find.text('No parts overlap.'), findsOne);
    c.select([m.parts[2].insert]);
    m.move(const CadVec3(-90, 10, -10));
    await drain(t);
    expect(m.clashes, isNull);
    await t.runAsync(m.checkClashes);
    await drain(t);
    expect(find.text('1 pair of parts overlaps'), findsOne);
    expect(m.scene.tints, hasLength(2));
    await t.ensureVisible(find.text('Plate + Pin'));
    await drain(t);
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(find.text('Plate + Pin')));
    addTearDown(mouse.removePointer);
    await t.pump(CadHighlightRegion.delay * 2);
    expect(c.highlight.value!.objects, [m.parts[0].insert, m.parts[2].insert]);
    await t.tap(find.text('Plate + Pin'));
    await drain(t);
    expect(m.scene.camera.target.x, closeTo(60, 7));

    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    // Scrolled past, and so not built.
    await t.scrollUntilVisible(
      find.text('Parts list'),
      -100,
      scrollable: find
          .descendant(
            of: find.byType(AssemblyPanel),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(t);
    await t.tap(find.text('Parts list'));
    await settle(t);
    await t.tap(find.text('Copy as text'));
    await settle(t);
    expect(copied!.split('\n'), [
      'Item\tName\tQuantity\tLength\tWidth\tHeight',
      '1\tPlate\t2\t80.0\t60.0\t5.0',
      '2\tPin\t1\t30.0\t12.0\t12.0',
    ]);
    await t.tap(find.text('Plate').last);
    await settle(t);
    expect(m.selected, hasLength(2));

    await t.tap(find.text('Assembly').first);
    await settle(t);
    expect(find.text('Parts list'), findsNothing);
    expect(m.scene.tints, isEmpty);
  });

  testWidgets('a drawing without parts says so', (t) async {
    final c = await newDrawing(t, size: const Size(500, 900));
    c.runCommand('ASSEMBLY');
    await settle(t);
    expect(find.text('There are no 3D parts in this drawing.'), findsOne);
    c.runCommand('PLAN');
    await settle(t);
    expect(find.byType(CadView), findsOne);
  });
}
