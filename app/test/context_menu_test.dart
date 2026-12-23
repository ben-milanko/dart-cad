import 'package:cad_model/cad_model.dart';
import 'package:cad_solid/cad_solid.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/l10n/app_l10n.dart';
import 'package:dartcad/main.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:dartcad/src/control_click.dart';
import 'package:dartcad/src/recent_files.dart';
import 'package:dartcad/src/sheet_metal_model.dart';
import 'package:dartcad/src/sheet_metal_page.dart';
import 'package:dartcad/src/sketch_model.dart';
import 'package:dartcad/src/sketch_page.dart';
import 'package:dartcad/src/sketch_view.dart';
import 'package:dartcad/src/solid_model.dart';
import 'package:dartcad/src/solids_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const _face = CadFace(
  CadEntityProps(),
  corners: [
    CadVec3(0, 0, 10),
    CadVec3(100, 0, 10),
    CadVec3(100, 50, 10),
    CadVec3(0, 50, 10),
  ],
);

final _turned = find.byType(CadSceneView);

/// Lets the engine finish the pictures of the turned view.
Future<void> _draw(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _menu(WidgetTester t, Offset at) async {
  await click(t, at, buttons: kSecondaryButton);
  await settle(t);
}

Future<void> _pick(WidgetTester t, String item) async {
  await t.tap(find.descendant(of: _items, matching: find.text(item)).last);
  await settle(t);
}

/// A right-click with the button held for [hold].
Future<void> _hold(
  WidgetTester t,
  Offset at, [
  Duration hold = const Duration(milliseconds: 400),
]) async {
  final g = await t.createGesture(
    kind: PointerDeviceKind.mouse,
    buttons: kSecondaryButton,
  );
  await g.down(at, timeStamp: const Duration(seconds: 1));
  await g.up(timeStamp: const Duration(seconds: 1) + hold);
  await settle(t);
}

final _items = find.byWidgetPredicate(
  (w) => w is MenuItemButton || w is SubmenuButton,
);

void main() {
  testWidgets('a right-click selects what it is on', (t) async {
    final c = await newDrawing(t);
    final a = line(0, 0, 100, 0), b = line(0, 0, 0, 50);
    c.addEntities([a, b]);
    c.clearSelection();
    await settle(t);

    await _menu(t, onCanvas(t, c, const Offset(50, 0)));
    expect(c.selection, [a]);
    expect(find.text('Erase'), findsOne);
    await _pick(t, 'Deselect all');

    // Another object takes over; one of several keeps them all.
    c.select([a]);
    await _menu(t, onCanvas(t, c, const Offset(0, 25)));
    expect(c.selection, [b]);
    await _pick(t, 'Select similar');
    expect(c.selection, hasLength(2));
    await _menu(t, onCanvas(t, c, const Offset(0, 25)));
    expect(c.selection, hasLength(2));
    await _pick(t, 'Erase');
    expect(c.entities, isEmpty);
  });

  testWidgets('copy and paste from the menu', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0)]);
    await settle(t);
    await _menu(t, onCanvas(t, c, const Offset(50, 0)));
    await _pick(t, 'Copy');
    c.clearSelection();
    await _menu(t, onCanvas(t, c, const Offset(20, 30)));
    await _pick(t, 'Paste');
    // It shows where the menu was opened, until the pointer moves.
    expect(c.command?.name, 'PASTECLIP');
    expect(c.pointer.value!.world.dy, closeTo(30, 1));
    expect(c.entities, hasLength(1));
    await click(t, onCanvas(t, c, const Offset(20, 30)));
    await settle(t);
    expect(c.entities, hasLength(2));
    expect((c.selection.single as CadLine).start.y, closeTo(30, 1));
  });

  testWidgets('copy by a base point, and paste where it was', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0)]);
    await settle(t);
    await _menu(t, onCanvas(t, c, const Offset(30, 0)));
    expect(find.text('Paste to original coordinates'), findsNothing);
    await _pick(t, 'Copy with base point');
    c.commandInput('100,0');
    await _menu(t, onCanvas(t, c, const Offset(30, 0)));
    await _pick(t, 'Paste to original coordinates');
    expect(c.entities, hasLength(2));
    expect((c.selection.single as CadLine).start.x, 0);
    await _menu(t, onCanvas(t, c, const Offset(30, 0)));
    await _pick(t, 'Paste');
    c.commandInput('0,50');
    expect((c.selection.single as CadLine).start.x, -100);
  });

  testWidgets('modify, draw and layer submenus', (t) async {
    final c = await newDrawing(t);
    c.addLayer('Walls');
    c.addEntities([line(0, 0, 100, 0, 'Walls')]);
    await settle(t);
    final on = onCanvas(t, c, const Offset(50, 0));

    await _menu(t, on);
    await _pick(t, 'Modify');
    await _pick(t, 'Offset');
    expect(c.command?.name, 'OFFSET');
    c.cancel();
    c.clearSelection();

    await _menu(t, on);
    await _pick(t, 'Layer: Walls');
    await _pick(t, 'Make current');
    expect(c.currentLayer, 'Walls');

    await _menu(t, on);
    await _pick(t, 'Layer: Walls');
    await _pick(t, 'Turn off');
    expect(c.isLayerVisible('Walls'), isFalse);
    c.clearSelection();

    await _menu(t, onCanvas(t, c, const Offset(50, 25)));
    await _pick(t, 'Draw');
    await _pick(t, 'Circle');
    expect(c.command?.name, 'CIRCLE');
  });

  testWidgets('what one object has of its own', (t) async {
    final c = await newDrawing(t);
    c.addEntities([
      const CadText(
        CadEntityProps(),
        text: 'Note',
        position: CadVec3(0, 0),
        height: 10,
      ),
    ]);
    c.selectAll();
    c.zoomExtents();
    await settle(t);
    await _menu(t, t.getCenter(find.byType(CadView)));
    await _pick(t, 'Edit text');
    expect(find.byType(AlertDialog), findsOne);
  });

  testWidgets('properties open from the menu', (t) async {
    final c = await newDrawing(t);
    await t.tap(find.text('Layers').last);
    await settle(t);
    expect(find.text('Filter layers'), findsNothing);
    expect(find.byType(CadLayerList), findsOne);
    await _menu(t, onCanvas(t, c, const Offset(50, 25)));
    await _pick(t, 'Properties');
    expect(find.byType(CadLayerList), findsNothing);
  });

  testWidgets('the turned view has the menu too, and stays turned', (t) async {
    final c = await newDrawing(t);
    c.session.change(c.entities, add: [_face], label: 'x');
    await settle(t);
    c.runCommand('3DO');
    await _draw(t);
    final middle = t.getCenter(_turned);
    await _menu(t, middle);
    expect(c.selection, hasLength(1));
    await _pick(t, 'Hide objects');
    await _draw(t);
    expect(c.hiddenCount, 1);
    expect(_turned, findsOne);

    await _menu(t, middle);
    await _pick(t, 'Show hidden objects');
    await _draw(t);
    expect(_turned, findsOne);

    c.clearSelection();
    await _menu(t, t.getTopLeft(_turned) + const Offset(20, 300));
    expect(c.selection, isEmpty);
    await _pick(t, 'View from');
    await _pick(t, 'Front');
    await _draw(t);
    final scene = t.widget<CadSceneView>(_turned).controller;
    expect(scene.camera.pitch, 0);

    await _menu(t, t.getTopLeft(_turned) + const Offset(20, 300));
    await _pick(t, 'Back to plan');
    expect(_turned, findsNothing);
  });

  testWidgets('holding the right button in a command opens its menu', (
    t,
  ) async {
    final c = await newDrawing(t);
    final at = onCanvas(t, c, const Offset(20, 20));
    c.runCommand('PLINE');
    c.commandInput('0,0');
    c.commandInput('10,0');
    c.commandInput('10,10');
    await _hold(t, at);
    await _pick(t, 'Close');
    expect((c.entities.single as CadPolyline).closed, isTrue);
    expect(c.command, isNull);

    c.runCommand('LINE');
    await _hold(t, at);
    await _pick(t, 'Snap for next point');
    await _pick(t, 'Midpoint');
    await click(t, onCanvas(t, c, const Offset(5.5, 0)));
    expect(c.command?.base, const Offset(5, 0));

    await _hold(t, at);
    await _pick(t, 'Pan');
    expect(c.tool, CadTool.pan);
    expect(c.command?.name, 'LINE');
    await _hold(t, at);
    await _pick(t, 'Cancel');
    expect(c.command, isNull);
    expect(c.tool, CadTool.select);

    // A quick one is Enter, with no menu.
    c.runCommand('LINE');
    await _hold(t, at, const Duration(milliseconds: 80));
    expect(c.command, isNull);
    expect(_items, findsNothing);
  });

  testWidgets('a grip has a menu at once', (t) async {
    final c = await newDrawing(t);
    final e = line(0, 0, 100, 0);
    c.addEntities([e]);
    c.select([e]);
    await settle(t);
    final end = onCanvas(t, c, const Offset(100, 0));
    await click(t, end);
    expect(c.command, isA<GripCommand>());
    await _menu(t, onCanvas(t, c, const Offset(80, 30)));
    await _pick(t, 'Copy');
    expect(c.command, isA<GripCommand>());
    await _menu(t, onCanvas(t, c, const Offset(80, 30)));
    await _pick(t, 'Rotate');
    expect(c.command?.name, 'ROTATE');
    expect(c.selection, [e]);
  });

  testWidgets('layers and the space below them', (t) async {
    final c = await newDrawing(t);
    c.addLayer('Walls');
    await t.tap(find.text('Layers').last);
    await settle(t);
    await _menu(t, t.getCenter(find.text('Walls')));
    await _pick(t, 'Make current');
    expect(c.currentLayer, 'Walls');
    final below =
        t.getBottomLeft(find.byType(CadLayerList)) + const Offset(40, -40);
    await _menu(t, below);
    await _pick(t, 'Hide all layers');
    expect(c.visibleLayerCount, 0);
    await _menu(t, below);
    await _pick(t, 'New layer');
    expect(find.byType(AlertDialog), findsOne);
  });

  testWidgets('the command history is copied', (t) async {
    final c = await newDrawing(t);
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
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    c.runCommand('LINE');
    c.cancel();
    await settle(t);
    final history = find.descendant(
      of: find.byType(CommandLine),
      matching: find.text(c.history.last),
    );
    await _menu(t, t.getCenter(history));
    await _pick(t, 'Copy history');
    expect(copied, c.history.join('\n'));
    await _menu(t, t.getCenter(history));
    await _pick(t, 'Repeat LINE');
    expect(c.command?.name, 'LINE');
  });

  testWidgets('recent files', (t) async {
    setWindow(t, const Size(1400, 900));
    final recents = RecentFiles.memory(['/a/one.dxf', '/a/two.dxf']);
    await t.pumpWidget(DartCadApp(recents: recents));
    await settle(t);
    await _menu(t, t.getCenter(find.text('one.dxf')));
    await _pick(t, 'Remove from list');
    expect(recents.paths, ['/a/two.dxf']);
  });

  testWidgets('solids, in the view and in the list', (t) async {
    setWindow(t, const Size(1200, 900));
    final m = SolidModel();
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: SolidsPage(
          model: m,
          name: 'x',
          onOpen: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    final view = find.byType(CadPartView);
    await _menu(t, t.getCenter(view));
    await _pick(t, 'Box');
    expect(m.solids, hasLength(1));
    m.selected = null;
    await settle(t);
    await _menu(t, t.getCenter(view));
    expect(m.selected, [0]);
    await _pick(t, 'Top');
    expect(
      t.widget<CadPartView>(view).controller.camera.pitch,
      OrbitCamera.top.pitch,
    );
    m.add(SolidKind.sphere);
    await settle(t);
    await _menu(t, t.getCenter(find.text('Box 1')));
    await _pick(t, 'Union');
    expect(m.pending, SolidKind.union);
    // Its numbers push the other out of the list.
    m.selected = null;
    await settle(t);
    await _menu(t, t.getCenter(find.text('Sphere 2')));
    await _pick(t, 'Delete solid');
    expect(m.solids.single.kind, SolidKind.box);
  });

  testWidgets('sheet metal, in the view and in the history', (t) async {
    setWindow(t, const Size(1200, 900));
    final m = SheetMetalModel.fromEntities([
      CadPolyline(
        const CadEntityProps(),
        closed: true,
        vertices: rectangleLoop(0, 0, 100, 60),
      ),
    ], CadUnits.millimeters)!;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: SheetMetalPage(
          model: m,
          name: 'x',
          onOpen: (_) {},
          onPlace: (_) {},
          onDraw: (_, _) {},
        ),
      ),
    );
    await settle(t);
    final view = find.byType(CadPartView);
    final c = t.widget<CadPartView>(view).controller;
    // Somewhere on an edge, and somewhere on none.
    final size = t.getSize(view);
    Offset? on;
    for (var x = 20.0; x < size.width && on == null; x += 4) {
      final p = Offset(x, size.height / 2);
      if (c.edgeAt(p) != null) on = p;
    }
    final corner = t.getTopLeft(view);

    // A tool that waits for an edge doesn't take the right-click.
    await t.tap(find.text('Add hem'));
    await settle(t);
    await _menu(t, corner + on!);
    expect(m.part.flanges, isEmpty);
    await _pick(t, 'Add flange');
    expect(m.part.flanges, hasLength(1));

    await _menu(t, t.getCenter(find.text('Flange 1')));
    await _pick(t, 'Suppress');
    expect(m.part.flanges, isEmpty);
    await _menu(t, t.getCenter(find.text('Flange 1')));
    await _pick(t, 'Unsuppress');
    expect(m.part.flanges, hasLength(1));

    await _menu(t, t.getCenter(find.text('Base')));
    expect(m.step.shape, isA<BaseShape>());
    await t.tapAt(corner + const Offset(5, 200));
    await settle(t);
    await _menu(t, corner + const Offset(5, 200));
    await _pick(t, 'Louvre');
    expect(m.step.shape, isA<FormShape>());
    await _menu(t, corner + const Offset(5, 200));
    await _pick(t, 'Delete');
    expect(m.part.forms, isEmpty);
  });

  testWidgets('a sketch', (t) async {
    setWindow(t, const Size(1200, 900));
    final m = SketchModel(Sketch.empty)..tool = SketchTool.line;
    m
      ..tap(0, 0, 1)
      ..tap(60, 8, 1)
      ..tool = SketchTool.select;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: SketchPage(model: m, onFinish: (_) => null),
      ),
    );
    await settle(t);
    final view = find.byType(SketchView);
    Offset at(double x, double y) =>
        t.getTopLeft(view) + t.state<SketchViewState>(view).toScreen(x, y);
    await _menu(t, at(30, 4));
    expect(m.selected, hasLength(1));
    await _pick(t, 'Horizontal');
    expect(m.sketch.constraints, hasLength(1));
    m.select(null);
    await settle(t);
    await _menu(t, at(30, 20));
    await _pick(t, 'Circle');
    expect(m.tool, SketchTool.circle);
  });

  testWidgets(
    'Control and click is a right-click on a Mac',
    (t) async {
      final clicks = ControlClicks();
      const down = PointerDownEvent(
        pointer: 7,
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryButton,
      );
      const move = PointerMoveEvent(
        pointer: 7,
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryButton,
      );
      const up = PointerUpEvent(pointer: 7, kind: PointerDeviceKind.mouse);
      expect(clicks.translate(down).buttons, kPrimaryButton);
      clicks.translate(up);
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      expect(
        clicks.translate(down).buttons,
        defaultTargetPlatform == TargetPlatform.macOS
            ? kSecondaryButton
            : kPrimaryButton,
      );
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      // Until the button goes up, whatever the key does.
      expect(
        clicks.translate(move).buttons,
        defaultTargetPlatform == TargetPlatform.macOS
            ? kSecondaryButton
            : kPrimaryButton,
      );
      clicks.translate(up);
      expect(clicks.translate(down).buttons, kPrimaryButton);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );
}
