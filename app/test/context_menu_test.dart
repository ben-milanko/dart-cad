import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/control_click.dart';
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
  final items = find.byWidgetPredicate(
    (w) => w is MenuItemButton || w is SubmenuButton,
  );
  await t.tap(find.descendant(of: items, matching: find.text(item)).last);
  await settle(t);
}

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
    await t.tap(find.text('Layers'));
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
