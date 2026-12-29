import 'dart:ui' show AppExitResponse;

import 'package:cad_dxf/cad_dxf.dart';
import 'package:cad_edit/cad_edit.dart';
import 'package:cad_model/cad_model.dart';
import 'package:dart_cad_viewer/dart_cad_viewer.dart';
import 'package:dartcad/src/command_line.dart';
import 'package:dartcad/src/preferences.dart';
import 'package:dartcad/src/properties_panel.dart';
import 'package:dartcad/src/ribbon.dart';
import 'package:dartcad/src/tools.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('new drawing shows palette, command line and side panel', (
    t,
  ) async {
    final c = await newDrawing(t);
    expect(find.byType(Ribbon), findsOneWidget);
    expect(find.byType(CommandLine), findsOneWidget);
    expect(find.byType(PropertiesPanel), findsOneWidget);
    expect(tab('Untitled'), findsOneWidget);
    expect(find.text('Model'), findsOneWidget);
    expect(c.drawing.units, CadUnits.millimeters);

    // Layers tab and back.
    await t.tap(find.text('Layers').last);
    await settle(t);
    expect(find.byType(CadLayerList), findsOneWidget);
    await t.tap(find.text('Properties'));
    await settle(t);
    expect(find.byType(PropertiesPanel), findsOneWidget);

    // Hide and show a panel, and both with the keyboard.
    for (final there in [false, true]) {
      await t.tap(find.byTooltip('Panels'));
      await settle(t);
      await t.tap(find.widgetWithText(CadMenuItem, 'Properties'));
      await settle(t);
      expect(
        find.byType(PropertiesPanel),
        there ? findsOneWidget : findsNothing,
      );
    }
    for (final there in [false, true]) {
      await t.sendKeyDownEvent(LogicalKeyboardKey.control);
      await t.sendKeyEvent(LogicalKeyboardKey.keyL);
      await t.sendKeyUpEvent(LogicalKeyboardKey.control);
      await settle(t);
      expect(
        find.byType(PropertiesPanel),
        there ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('typing opens the command line when it is closed', (t) async {
    final c = await newDrawing(t);
    await t.tap(find.byTooltip('Panels'));
    await settle(t);
    await t.tap(find.widgetWithText(CadMenuItem, 'Command line'));
    await settle(t);
    expect(find.byType(CommandLine), findsNothing);
    for (final k in [LogicalKeyboardKey.keyL, LogicalKeyboardKey.space]) {
      await t.sendKeyEvent(
        k,
        character: k == LogicalKeyboardKey.space ? ' ' : 'l',
      );
      await settle(t);
    }
    expect(find.byType(CommandLine), findsOneWidget);
    expect(c.command?.name, 'LINE');
  });

  testWidgets('panels and aids are as they were left', (t) async {
    final p = Preferences.memory();
    var c = await newDrawing(t, preferences: p);
    c.toggleOrtho();
    c.darkBackground = false;
    await t.drag(find.text('Layers').last, const Offset(-600, 100));
    await settle(t);
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Theme'));
    await settle(t);
    await t.tap(find.text('Dark'));
    await settle(t);
    await t.pumpWidget(const SizedBox());

    c = await newDrawing(t, preferences: p);
    expect(c.orthoOn, isTrue);
    expect(c.darkBackground, isFalse);
    // Both show now that they aren't stacked.
    expect(find.byType(CadLayerList), findsOneWidget);
    expect(find.byType(PropertiesPanel), findsOneWidget);
    expect(
      Theme.of(t.element(find.byType(CadView))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('zoom buttons, tool selector and tool hints', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 50)]);
    await settle(t);
    final s0 = c.scale;
    await ribbonTab(t, 'View');
    await t.tap(find.byTooltip('Zoom in (+)'));
    await t.pump();
    expect(c.scale, greaterThan(s0));
    await t.tap(find.byTooltip('Zoom out (−)'));
    await t.pump();
    await t.tap(find.byTooltip('Zoom extents (Home)'));
    await t.pump();

    await t.tap(find.byTooltip('Pan'));
    await t.pump();
    expect(c.tool, CadTool.pan);
    await t.tap(find.byTooltip('Zoom to box (Z)'));
    await t.pump();
    expect(c.tool, CadTool.zoomWindow);
    expect(find.text('Drag a box to zoom to it'), findsOneWidget);
    await t.tap(find.byTooltip('Done (Esc)'));
    await t.pump();
    expect(c.tool, CadTool.select);

    await t.tap(find.byTooltip('Measure (DI)'));
    await t.pump();
    expect(c.tool, CadTool.measure);
    expect(find.textContaining('the first point'), findsOneWidget);
    await click(t, onCanvas(t, c, Offset.zero));
    expect(find.textContaining('the second point'), findsOneWidget);
    await click(t, onCanvas(t, c, const Offset(100, 50)));
    expect(find.textContaining('Δx'), findsOneWidget);
    await t.tap(find.byTooltip('Select'));
    await t.pump();
    expect(c.tool, CadTool.select);
  });

  testWidgets('status bar toggles and pointer readout', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 50)]);
    await settle(t);
    final grid = c.gridOn, snap = c.gridSnapOn, polar = c.polarOn;
    final osnap = c.osnapOn, ortho = c.orthoOn;
    await t.tap(find.text('GRID'));
    await t.tap(find.text('SNAP'));
    await t.tap(find.text('POLAR'));
    await t.tap(find.text('OSNAP'));
    await t.tap(find.text('ORTHO'));
    await t.pump();
    expect(c.gridOn, !grid);
    expect(c.gridSnapOn, !snap);
    expect(c.polarOn, !polar);
    expect(c.osnapOn, !osnap);
    expect(c.orthoOn, !ortho);

    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: onCanvas(t, c, const Offset(10, 10)));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(onCanvas(t, c, const Offset(20, 20)));
    await t.pump();
    expect(find.textContaining('X '), findsWidgets);

    c.selectAll();
    await t.pump();
    expect(find.textContaining('1 selected'), findsOneWidget);
  });

  testWidgets('the View tab toggles dark background', (t) async {
    final c = await newDrawing(t);
    final dark = c.darkBackground;
    await ribbonTab(t, 'View');
    expect(find.byTooltip('Show lineweights'), findsOneWidget);
    await t.tap(find.byTooltip('Dark background'));
    await settle(t);
    expect(c.darkBackground, !dark);
  });

  testWidgets('drawing info dialog', (t) async {
    await newDrawing(t);
    await t.tap(find.byTooltip('Drawing info'));
    await settle(t);
    expect(find.text('Read without problems.'), findsOneWidget);
    await t.tap(find.text('Close'));
    await settle(t);
    // Keyboard shortcut.
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyI);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    expect(find.text('Read without problems.'), findsOneWidget);
    await t.tap(find.text('Close'));
    await settle(t);
  });

  testWidgets('undo and redo buttons and shortcuts', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 10, 10)], label: 'Line');
    await settle(t);
    expect(find.byTooltip('Undo Line'), findsOneWidget);
    expect(isUnsaved(t, 'Untitled'), isTrue);
    await t.tap(find.byTooltip('Undo Line'));
    await t.pump();
    expect(c.entities, isEmpty);
    await t.tap(find.byTooltip('Redo Line'));
    await t.pump();
    expect(c.entities, hasLength(1));

    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pump();
    expect(c.entities, isEmpty);
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyY);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pump();
    expect(c.entities, hasLength(1));
    await t.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await t.pump();
    expect(c.entities, isEmpty);
    await t.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await t.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await t.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await t.pump();
    expect(c.entities, hasLength(1));
  });

  testWidgets('select all, copy and paste at the cursor', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0), line(0, 0, 0, 50)]);
    await settle(t);

    // Paste with nothing copied does nothing.
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyV);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    // Copy with nothing selected does nothing.
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyC);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pump();
    expect(c.entities, hasLength(2));

    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyA);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pump();
    expect(c.selection, hasLength(2));
    c.clearSelection();
    await t.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await t.sendKeyEvent(LogicalKeyboardKey.keyA);
    await t.sendKeyEvent(LogicalKeyboardKey.keyC);
    await t.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await t.pump();

    // Nothing is pasted before it has been placed.
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyC);
    await t.sendKeyEvent(LogicalKeyboardKey.keyV);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await t.pump();
    expect(c.entities, hasLength(2));
    expect(c.command?.name, 'PASTECLIP');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(c.command, isNull);

    // Paste at the cursor.
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: onCanvas(t, c, const Offset(50, 25)));
    addTearDown(mouse.removePointer);
    await mouse.moveTo(onCanvas(t, c, const Offset(60, 30)));
    await t.pump();
    await t.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await t.sendKeyEvent(LogicalKeyboardKey.keyV);
    await t.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await t.pump();
    await click(t, onCanvas(t, c, const Offset(60, 30)));
    expect(c.entities, hasLength(4));
    final pasted = c.selection;
    expect(pasted, hasLength(2));
    final xs = [for (final e in pasted) (e as CadLine).start.x];
    expect(xs.every((x) => x > 0), isTrue);
  });

  testWidgets('cut from the keyboard and the menu, paste from the menu', (
    t,
  ) async {
    Future<void> ctrl(LogicalKeyboardKey key) async {
      await t.sendKeyDownEvent(LogicalKeyboardKey.control);
      await t.sendKeyEvent(key);
      await t.sendKeyUpEvent(LogicalKeyboardKey.control);
      await settle(t);
    }

    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0), line(0, 0, 0, 50)]);
    await settle(t);
    await ctrl(LogicalKeyboardKey.keyX); // Nothing selected.
    expect(c.entities, hasLength(2));

    c.select([c.entities.first]);
    await ctrl(LogicalKeyboardKey.keyX);
    expect(c.entities, hasLength(1));
    expect(c.session.undoLabel, 'Cut');
    await ctrl(LogicalKeyboardKey.keyV);
    c.commandInput('o');
    await settle(t);
    expect(c.entities, hasLength(2));

    final at = onCanvas(t, c, const Offset(50, 25));
    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text('Cut'));
    await settle(t);
    expect(c.entities, hasLength(1));
    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text('Paste').last);
    await settle(t);
    await click(t, at);
    await settle(t);
    final pasted = c.selection.single as CadLine;
    expect(pasted.start.x, closeTo(50, 1));
    expect(pasted.start.y, closeTo(25, 1));
  });

  testWidgets('a text field keeps its own cut, select all and undo', (t) async {
    final c = await newDrawing(t);
    c.addEntities([
      const CadText(
        CadEntityProps(layer: '0'),
        text: 'Label',
        position: CadVec3.zero,
        height: 5,
      ),
    ]);
    c.selectAll();
    await settle(t);
    await t.tap(find.widgetWithText(TextField, 'Label'));
    await t.pump();
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    for (final k in [
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyX,
      LogicalKeyboardKey.keyZ,
    ]) {
      await t.sendKeyEvent(k);
      await t.pump();
    }
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    expect(c.entities, hasLength(1));
    expect(c.session.canRedo, isFalse);
  });

  for (final (name, size) in [
    ('desktop', const Size(1400, 900)),
    ('phone', const Size(360, 700)),
  ]) {
    testWidgets('find text and measure an area on a $name', (t) async {
      final c = await newDrawing(t, size: size);
      c.addEntities([
        const CadText(
          CadEntityProps(layer: '0'),
          text: 'Pump 7',
          position: CadVec3(500, 0),
          height: 5,
        ),
      ]);
      await settle(t);
      await t.tap(find.byTooltip('File'));
      await settle(t);
      await t.tap(find.widgetWithText(MenuItemButton, 'Find text'));
      await settle(t);
      final field = find.descendant(
        of: find.byType(CadFindBar),
        matching: find.byType(TextField),
      );
      await t.enterText(field, 'pump');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await settle(t);
      expect(find.text('1/1'), findsOneWidget);
      expect((c.center - const Offset(500, 0)).distance, lessThan(30));
      await t.tap(find.byTooltip('Close (Esc)'));
      await settle(t);
      expect(find.byType(CadFindBar), findsNothing);

      await t.tap(find.byTooltip('Measure (DI)'));
      await t.pump();
      await t.tap(find.widgetWithText(CommandOption, 'Area'));
      await t.pump();
      expect(c.command?.name, 'AREA');
      for (final p in ['0,0', '10,0', '10,10', '']) {
        c.commandInput(p);
      }
      await t.pump();
      expect(find.textContaining('Area 50.00 mm²'), findsOneWidget);
    });
  }

  testWidgets('Ctrl+F and FIND open the find bar with focus', (t) async {
    final c = await newDrawing(t);
    bool focused() => t
        .widget<EditableText>(
          find.descendant(
            of: find.byType(CadFindBar),
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;
    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyF);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    expect(focused(), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(t);
    expect(c.finding, isFalse);

    await t.enterText(
      find.descendant(
        of: find.byType(CommandLine),
        matching: find.byType(TextField),
      ),
      'find',
    );
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(focused(), isTrue);
  });

  testWidgets('snaps and the polar step are chosen from the status bar', (
    t,
  ) async {
    final c = await newDrawing(t);
    Future<void> choose(String toggle, String item) async {
      await t.ensureVisible(find.text(toggle));
      await t.tap(find.text(toggle), buttons: kSecondaryButton);
      await settle(t);
      await t.ensureVisible(find.text(item));
      await settle(t);
      await t.tap(find.text(item));
      await settle(t);
    }

    await choose('OSNAP', 'Tangent');
    expect(c.osnapModes, contains(CadOsnapMode.tangent));
    await choose('OSNAP', 'Tangent');
    expect(c.osnapModes, isNot(contains(CadOsnapMode.tangent)));
    await choose('POLAR', '22.5°');
    expect(c.polarStep, closeTo(22.5, 1e-9));
    await t.longPress(find.text('POLAR'));
    await settle(t);
    await t.tap(find.text('30°'));
    await settle(t);
    expect(c.polarStep, closeTo(30, 1e-9));
    await t.tap(find.text('TRACK'));
    expect(c.trackOn, isFalse);
  });

  testWidgets('Shift and right-click choose a snap for one point', (t) async {
    final c = await newDrawing(t);
    c.runCommand('LINE');
    await settle(t);
    await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await click(
      t,
      onCanvas(t, c, const Offset(50, 25)),
      buttons: kSecondaryButton,
    );
    await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await settle(t);
    await t.tap(find.text('Midpoint'));
    await settle(t);
    expect(c.commandPrompt, endsWith('(Midpoint)'));
    expect(find.textContaining('(Midpoint)'), findsOneWidget);
  });

  testWidgets('hiding from the context menu', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0), line(0, 0, 0, 50)], label: 'Two');
    c.select([c.entities.first]);
    await settle(t);
    final at = onCanvas(t, c, const Offset(50, 25));

    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    expect(find.text('Select similar'), findsOneWidget);
    expect(find.text('Show hidden objects'), findsNothing);
    await t.tap(find.text('Isolate objects'));
    await settle(t);
    expect(c.hiddenCount, 1);

    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    expect(find.text('Undo Hide objects'), findsOneWidget);
    await t.tap(find.text('Show hidden objects'));
    await settle(t);
    expect(c.hiddenCount, 0);

    c.hideObjects([c.entities.first]);
    await settle(t);
    await t.tap(find.text('1 hidden'));
    await settle(t);
    expect(c.hiddenCount, 0);
    expect(find.text('1 hidden'), findsNothing);
  });

  testWidgets('context menu without and with a selection', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0), line(0, 0, 0, 50)], label: 'Two');
    await settle(t);
    final at = onCanvas(t, c, const Offset(50, 25));

    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    expect(find.text('Select all'), findsOneWidget);
    expect(find.text('Undo Two'), findsOneWidget);
    await t.tap(find.text('Select all'));
    await settle(t);
    expect(c.selection, hasLength(2));

    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    expect(find.text('Deselect all'), findsOneWidget);
    expect(find.text('Move'), findsOneWidget);
    await t.tap(find.text('Deselect all'));
    await settle(t);
    expect(c.selection, isEmpty);

    // Dismiss without picking.
    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    await t.tapAt(const Offset(5, 5));
    await settle(t);

    // A modify command from the menu, then Repeat it.
    c.selectAll();
    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text('Erase'));
    await settle(t);
    expect(c.entities, isEmpty);
    await click(t, at, buttons: kSecondaryButton);
    await settle(t);
    expect(find.text('Repeat ERASE'), findsOneWidget);
    await t.tap(find.text('Repeat ERASE'));
    await settle(t);
    expect(c.command?.name, 'ERASE');
    c.cancel();
    await settle(t);
  });

  testWidgets('close asks about unsaved changes', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 10, 0)]);
    await settle(t);

    await t.tap(find.byTooltip('Close tab'));
    await settle(t);
    expect(find.text('Save changes?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.byType(CadView), findsOneWidget);

    await t.tap(find.byTooltip('Close tab'));
    await settle(t);
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(find.byType(CadView), findsNothing);
    expect(find.text('Open drawing'), findsOneWidget);

    // Closing a clean drawing doesn't ask.
    await t.tap(find.text('New drawing'));
    await settle(t);
    await t.tap(find.byTooltip('Close tab'));
    await settle(t);
    expect(find.byType(CadView), findsNothing);
  });

  testWidgets('quitting asks about unsaved changes', (t) async {
    final c = await newDrawing(t);
    Future<AppExitResponse> quit() => t.binding.handleRequestAppExit();
    expect(await quit(), AppExitResponse.exit);

    c.addEntities([line(0, 0, 10, 0)]);
    await settle(t);
    var answer = quit();
    await settle(t);
    expect(find.text('Save changes?'), findsOneWidget);
    // Closing the window again keeps the one dialog.
    expect(await quit(), AppExitResponse.cancel);
    await settle(t);
    expect(find.text('Save changes?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(await answer, AppExitResponse.cancel);
    expect(controllerOf(t).entities, hasLength(1));

    answer = quit();
    await settle(t);
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(await answer, AppExitResponse.exit);

    c.undo();
    await settle(t);
    expect(await quit(), AppExitResponse.exit);
  });

  testWidgets('the Android back button asks about unsaved changes', (t) async {
    var exits = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    Future<void> back() async {
      await t.binding.handlePopRoute();
      await settle(t);
    }

    final c = await newDrawing(t, size: const Size(400, 800));
    await back();
    expect(exits, 1);
    expect(find.text('Save changes?'), findsNothing);

    c.addEntities([line(0, 0, 10, 0)]);
    await settle(t);
    // An open drawer closes first.
    t.state<ScaffoldState>(find.byType(Scaffold)).openEndDrawer();
    await settle(t);
    expect(find.byType(Drawer), findsOneWidget);
    await back();
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Save changes?'), findsNothing);

    await back();
    expect(find.text('Save changes?'), findsOneWidget);
    await back(); // Back dismisses the question.
    expect(find.text('Save changes?'), findsNothing);
    expect(exits, 1);

    await back();
    await t.tap(find.text("Don't save"));
    await settle(t);
    expect(exits, 2);
  });

  testWidgets('dropped files open beside the drawing', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 10, 0)]);
    await settle(t);
    DropItemFile file(String name, int lines) => DropItemFile.fromData(
      encodeDxf(
        CadDrawing(
          layers: {'0': const CadLayer('0')},
          modelSpace: [for (var i = 0; i < lines; i++) line(0, 0, 1, i + 1)],
        ),
      ),
      name: name,
      path: name,
    );
    t.widget<DropTarget>(find.byType(DropTarget)).onDragDone!(
      DropDoneDetails(
        files: [file('two.dxf', 2), file('three.dxf', 3)],
        localPosition: Offset.zero,
        globalPosition: Offset.zero,
      ),
    );
    await waitFor(t, find.byType(CadView));
    expect(find.text('Save changes?'), findsNothing);
    // The last is shown.
    expect(controllerOf(t).entities, hasLength(3));
    await t.tap(tab('two.dxf'));
    await waitFor(t, find.byType(CadView));
    expect(controllerOf(t).entities, hasLength(2));
    await t.tap(tab('Untitled'));
    await settle(t);
    expect(controllerOf(t), same(c));
    expect(c.entities, hasLength(1));
  });

  testWidgets(
    'a narrow window takes dropped files on a desktop only',
    (t) async {
      await newDrawing(t, size: const Size(500, 700));
      expect(
        find.byType(DropTarget),
        defaultTargetPlatform == TargetPlatform.android
            ? findsNothing
            : findsOneWidget,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.windows,
    }),
  );

  testWidgets('file menu: new beside a dirty drawing, save errors', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 10, 0)]);
    await settle(t);

    await t.tap(find.byTooltip('File'));
    await settle(t);
    expect(find.text('Save as DXF…'), findsOneWidget);
    await t.tap(find.text('New drawing').last);
    await settle(t);
    expect(find.text('Save changes?'), findsNothing);
    expect(controllerOf(t), isNot(c));
    expect(controllerOf(t).entities, isEmpty);

    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyN);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);

    // Save (no path, phone platform in tests: the share sheet, which has
    // no plugin here) reports the failure.
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save'));
    await settle(t);
    await waitFor(t, find.textContaining('Could not save Untitled 3.dxf'));
    await t.tap(find.byTooltip('Dismiss'));
    await settle(t);
    expect(find.textContaining('Could not save'), findsNothing);

    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Save as DXF…'));
    await settle(t);
    await waitFor(t, find.textContaining('Could not save'));

    // Open: the picker has no plugin either.
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.text('Open…'));
    await settle(t);
    await waitFor(t, find.textContaining('Could not open the file picker'));

    // Toggle the file menu open and closed.
    await t.tap(find.byTooltip('File'));
    await settle(t);
    await t.tap(find.byTooltip('File'));
    await settle(t);
  });

  testWidgets('keyboard shortcuts for save, open and layers', (t) async {
    await newDrawing(t);
    for (final shift in [false, true]) {
      await t.sendKeyDownEvent(LogicalKeyboardKey.control);
      if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await t.sendKeyEvent(LogicalKeyboardKey.keyS);
      if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await t.sendKeyUpEvent(LogicalKeyboardKey.control);
      await waitFor(t, find.textContaining('Could not save'));
      await t.tap(find.byTooltip('Dismiss'));
      await settle(t);
    }

    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    expect(find.byType(PropertiesPanel), findsNothing);
    await t.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await settle(t);
    expect(find.byType(PropertiesPanel), findsOneWidget);

    await t.sendKeyDownEvent(LogicalKeyboardKey.control);
    await t.sendKeyEvent(LogicalKeyboardKey.keyO);
    await t.sendKeyUpEvent(LogicalKeyboardKey.control);
    await settle(t);
    await waitFor(t, find.textContaining('file picker'));
  });

  testWidgets('the ribbon starts each command', (t) async {
    final c = await newDrawing(t);
    for (final it in [...drawItems, ...modifyItems]) {
      // In the menu beside Text.
      if (it.command == 'MTEXT') continue;
      final name = it.labelIn(t.element(find.byType(Ribbon)));
      final b = find.byTooltip(
        RegExp('^${RegExp.escape('$name (${it.alias})')}'),
      );
      await t.tap(b);
      await t.pump();
      expect(c.command?.name, it.command, reason: name);
      c.cancel();
      await t.pump();
    }

    // Viewports are only for layouts.
    expect(find.byTooltip(RegExp('Viewport')), findsNothing);
    c.drawing.blocks['S'] = CadBlock('S', entities: [line(0, 0, 9, 9)]);
    const sheet = CadLayout('S', block: 'S');
    c.drawing.layouts.add(sheet);
    c.space = const CadLayoutSpace(sheet);
    await t.pump();
    await ribbonTab(t, 'Layout');
    await t.tap(find.byTooltip(RegExp(r'^Viewport \(MV\)')));
    expect(c.command?.name, 'MVIEW');
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('the tab of the open layout stays in view', (t) async {
    final c = await newDrawing(t, size: const Size(1600, 700));
    c.hover(const Offset(20, 20));
    for (var i = 1; i <= 12; i++) {
      c.newLayout();
      await settle(t);
    }
    Rect tab(String name) => t.getRect(find.text(name));
    final tabs = t.getRect(
      find
          .ancestor(
            of: find.text('Model'),
            matching: find.byType(SingleChildScrollView),
          )
          .first,
    );
    final last = c.space.toString();
    expect(tab(last).right, lessThanOrEqualTo(tabs.right));
    expect(tab('Model').left, lessThan(tabs.left));
    c.space = const CadModelSpace();
    await settle(t);
    expect(tab('Model').left, greaterThanOrEqualTo(tabs.left));
  });

  testWidgets('typing goes to the command line after using a panel', (t) async {
    final c = await newDrawing(t, size: const Size(1600, 900));
    await t.tap(find.text('Automatic'));
    await settle(t);
    await t.tap(find.text('Automatic').last);
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.keyL);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pump();
    expect(c.command?.name, 'LINE');
  });

  testWidgets('the ribbon fits a medium width', (t) async {
    await newDrawing(t, size: const Size(1600, 700));
    t.view.physicalSize = const Size(990, 700);
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.byType(PropertiesPanel), findsOneWidget);
  });

  testWidgets('panels are ticked and shown from the ribbon', (t) async {
    await newDrawing(t);
    await ribbonTab(t, 'View');
    final button = find.byTooltip('Properties and layers');
    Future<void> choose(String panel) async {
      await t.tapAt(t.getTopRight(button) + const Offset(6, 8));
      await settle(t);
      await t.tap(find.widgetWithText(ToolMenuItem, panel));
      await settle(t);
    }

    await choose('Command line');
    expect(find.byType(CommandLine), findsNothing);
    await choose('Command line');
    expect(find.byType(CommandLine), findsOneWidget);
    await t.tap(button);
    await settle(t);
    expect(find.byType(PropertiesPanel), findsNothing);
    await choose('Reset panel layout');
    expect(find.byType(PropertiesPanel), findsOneWidget);
  });

  testWidgets('double-click on text edits it in a dialog', (t) async {
    final c = await newDrawing(t);
    c.addEntities([
      const CadText(
        CadEntityProps(layer: '0'),
        text: 'Hello',
        position: CadVec3(0, 0),
        height: 10,
      ),
      line(-50, -50, 100, 100),
    ]);
    await settle(t);
    c.zoomExtents();
    await t.pump();
    final at = onCanvas(t, c, const Offset(3, 5));
    // Make sure the text is what's under the cursor.
    final hit = c.entityAt(c.toWorld(at - t.getTopLeft(find.byType(CadView))));
    expect(hit, isA<CadText>());
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    await settle(t);
    expect(find.text('Edit text'), findsOneWidget);
    await t.enterText(find.byType(TextField).last, 'World');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(c.entities.whereType<CadText>().single.text, 'World');
  });

  testWidgets('DDEDIT edits the selected text', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 0)], select: true);
    c.runCommand('DDEDIT');
    await settle(t);
    expect(find.text('Select a text first.'), findsOneWidget);

    c.addEntities([
      const CadText(
        CadEntityProps(),
        text: 'Kitchen',
        position: CadVec3(10, 10),
        height: 10,
      ),
    ], select: true);
    c.runCommand('ED');
    await settle(t);
    await t.enterText(find.widgetWithText(TextField, 'Kitchen').last, 'Bath');
    await t.tap(find.text('OK'));
    await settle(t);
    expect((c.entities.last as CadText).text, 'Bath');
  });

  testWidgets('ATTEDIT and a double-click edit block attributes', (t) async {
    final c = await newDrawing(t);
    Future<void> run(String command) async {
      c.runCommand(command);
      await settle(t);
    }

    await run('ATTEDIT');
    expect(find.textContaining('Select a block'), findsOneWidget);

    c.drawing.blocks['DOOR'] = CadBlock(
      'DOOR',
      entities: [line(0, 0, 100, 0), line(100, 0, 100, 80)],
    );
    c.addEntities([
      const CadInsert(
        CadEntityProps(),
        block: 'DOOR',
        position: CadVec3.zero,
        attributes: [
          CadAttribute(
            CadEntityProps(),
            tag: 'NO',
            text: '12',
            position: CadVec3(20, 20),
            height: 10,
          ),
        ],
      ),
    ], select: true);
    c.zoomExtents();
    await settle(t);
    String value() => (c.entities.single as CadInsert).attributes.single.text;

    await run('ATE');
    await t.enterText(find.widgetWithText(TextField, 'NO').last, '14');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(value(), '14');

    final at = onCanvas(t, c, const Offset(50, 0));
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    await settle(t);
    expect(find.text('Edit attributes: DOOR'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextField, 'NO').last, '15');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(value(), '15');
  });

  testWidgets('a block opens for editing and closes again', (t) async {
    final c = await newDrawing(t);
    c.drawing.blocks['DOOR'] = CadBlock(
      'DOOR',
      entities: [line(0, 0, 100, 0), line(100, 0, 100, 80)],
    );
    c.addEntities([
      const CadInsert(CadEntityProps(), block: 'DOOR', position: CadVec3.zero),
    ]);
    c.zoomExtents();
    await settle(t);
    final at = onCanvas(t, c, const Offset(50, 0));
    for (var i = 0; i < 2; i++) {
      final g = await t.startGesture(at, kind: PointerDeviceKind.mouse);
      await g.up();
      await t.pump(const Duration(milliseconds: 50));
    }
    await settle(t);
    expect(c.editedBlock?.name, 'DOOR');
    expect(find.textContaining('Editing block DOOR'), findsOneWidget);
    expect(find.text('Block: DOOR'), findsOneWidget);
    expect(find.text('Update attributes'), findsNothing);

    // With an attribute added, placed blocks can be given it.
    c.runCommand('ATTDEF');
    ['NO', '', '7', '20,20', '10', '0'].forEach(c.commandInput);
    await settle(t);
    await t.tap(find.text('Update attributes'));
    await settle(t);
    await t.tap(find.text('Close block'));
    await settle(t);
    expect(c.editedBlock, isNull);
    expect(find.text('Block: DOOR'), findsNothing);
    expect((c.entities.single as CadInsert).attributes.single.text, '7');

    await click(t, onCanvas(t, c, const Offset(50, 0)));
    await click(
      t,
      onCanvas(t, c, const Offset(50, 0)),
      buttons: kSecondaryButton,
    );
    await settle(t);
    await t.tap(
      find.descendant(
        of: find.byType(MenuItemButton),
        matching: find.text('Edit block'),
      ),
    );
    await settle(t);
    expect(c.editedBlock?.name, 'DOOR');
  });

  testWidgets('status bar fits a 760 px window with the side panel open', (
    t,
  ) async {
    await newDrawing(t, size: const Size(760, 700));
    expect(t.takeException(), isNull);
  });

  testWidgets('the status bar shows the viewport being worked in', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 100, 50)]);
    const sheet = CadLayout('S', block: 'S', unitsPerMm: 1);
    c.drawing.blocks['S'] = CadBlock('S', entities: []);
    c.drawing.layouts.add(sheet);
    c.drawing.invalidateIndexes();
    c.space = const CadLayoutSpace(sheet);
    c
      ..runCommand('MV')
      ..commandInput('0,0')
      ..commandInput('200,100');
    await settle(t);
    expect(find.byTooltip('Back to the sheet'), findsNothing);
    c.runCommand('MS');
    c.activeViewportScale = 1;
    await settle(t);

    final bar = find.byTooltip('View locked');
    await t.tap(find.text('1:1'));
    await settle(t);
    await t.tap(find.text('1:2').last);
    await settle(t);
    expect(c.activeViewportScale, closeTo(0.5, 1e-12));
    await t.tap(bar);
    await settle(t);
    expect(c.activeViewportLocked, isTrue);

    await t.tap(find.text('Layers').last);
    await settle(t);
    Future<void> menu(String item) async {
      await t.tap(
        find.descendant(
          of: find.byType(CadLayerList),
          matching: find.byIcon(Icons.more_vert),
        ),
      );
      await settle(t);
      await t.tap(find.text(item));
      await settle(t);
    }

    await menu('Freeze in this viewport');
    expect(c.isFrozenInViewport('0'), isTrue);
    await menu('Thaw in this viewport');
    expect(c.isFrozenInViewport('0'), isFalse);

    await t.tap(find.byTooltip('Back to the sheet'));
    await settle(t);
    expect(c.activeViewport, isNull);
  });

  testWidgets('layouts are added, set up, renamed and deleted', (t) async {
    final c = await newDrawing(t);
    c.addEntities([line(0, 0, 9000, 5000)]);
    await settle(t);
    await t.tap(find.byTooltip('New layout'));
    await settle(t);
    expect(c.layout!.name, 'Layout1');

    Future<void> menu(String item) async {
      await t.tap(find.byTooltip('Layout options'));
      await settle(t);
      await t.tap(find.text(item));
      await settle(t);
    }

    await menu('Page setup');
    expect(find.text('A3'), findsOneWidget);
    await t.tap(find.text('A3'));
    await settle(t);
    await t.tap(find.text('A4').last);
    await settle(t);
    await t.tap(find.text('Portrait'));
    await settle(t);
    await t.tap(find.text('OK'));
    await settle(t);
    expect((c.layout!.page!.width, c.layout!.page!.height), (210.0, 297.0));

    // Paper of no standard size is offered as it is.
    c.setPaper(c.layout!, 500, 200.5);
    await settle(t);
    await menu('Page setup');
    expect(find.text('500 × 200.5 mm'), findsOneWidget);
    await t.tap(find.text('OK'));
    await settle(t);
    expect((c.layout!.page!.width, c.layout!.page!.height), (500.0, 200.5));

    await menu('Rename layout');
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    for (final (name, error) in [
      ('', 'Enter a name'),
      ('a:b', "can't be longer"),
      ('Model', 'A layout with that name'),
    ]) {
      await t.enterText(field, name);
      await t.tap(find.text('OK'));
      await settle(t);
      expect(find.textContaining(error), findsOneWidget);
    }
    await t.enterText(field, 'Ground');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.text('Ground'), findsOneWidget);

    await menu('Copy layout');
    expect(c.layout!.name, 'Ground (2)');

    // Right-click works on the tabs of others.
    await t.tap(find.text('Ground'), buttons: kSecondaryButton);
    await settle(t);
    await t.tap(find.text('Delete layout'));
    await settle(t);
    expect(find.text('Ground'), findsNothing);
    expect(c.layout!.name, 'Ground (2)');
  });

  testWidgets('a phone has the layouts in a menu', (t) async {
    final c = await newDrawing(t, size: const Size(400, 800));
    for (final name in ['Layout1', 'Layout2']) {
      await t.tap(find.byTooltip(c.layout?.name ?? 'Model'));
      await settle(t);
      await t.tap(find.text('New layout'));
      await settle(t);
      expect(c.layout!.name, name);
    }
    await t.tap(find.byTooltip('Layout2'));
    await settle(t);
    await t.tap(find.text('Delete layout'));
    await settle(t);
    expect(c.space, const CadModelSpace());
    expect(c.drawing.layouts, hasLength(1));
  });
}
